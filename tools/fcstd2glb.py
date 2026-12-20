"""Convertit un assemblage A2plus (.FCStd) en glTF binaire (.glb), sans FreeCAD.

Lit directement dans l'archive .FCStd :
  - Document.xml    : objets, libellés, fichier de forme de chaque objet
  - PartShape*.brp  : formes OpenCascade, déjà positionnées par A2plus
  - GuiDocument.xml + DiffuseColor* : couleur de chaque face

Produit un nœud glTF par objet (sous-ensemble), avec une primitive par couleur.
Repère : FreeCAD (Z haut, mm) -> glTF (Y haut, m).

Usage : python fcstd2glb.py assemblage.FCStd sortie.glb [--deflection 0.1] [--angle 0.5]
                            [--exclude "Box Assembly" ...]
                            [--explode "Keyboard Key Stop-Guide Assembly" "Lamp Board Assembly/Lamp Board Socket Plate Assembly"]

--explode remplace un sous-ensemble (fusionné en un seul solide par A2plus) par les pièces
de son propre fichier .FCStd (chemin relatif `sourceFile`), replacées dans le repère parent.
Un chemin "A/B" descend de plusieurs niveaux. Les pièces deviennent des nœuds enfants.
"""
import argparse
import json
import os
import struct
import tempfile
import time
import xml.etree.ElementTree as ET
import zipfile

import numpy as np
from OCP.BRep import BRep_Builder, BRep_Tool
from OCP.BRepLib import BRepLib_ToolTriangulatedShape
from OCP.BRepMesh import BRepMesh_IncrementalMesh
from OCP.BRepTools import BRepTools
from OCP.collections import IndexedMap_TopoDS_Shape_TopTools_ShapeMapHasher as IndexedMap
from OCP.TopAbs import TopAbs_FACE, TopAbs_REVERSED
from OCP.TopExp import TopExp
from OCP.TopLoc import TopLoc_Location
from OCP.TopoDS import TopoDS, TopoDS_Shape

DEFAULT_COLOR = 0xCCCCCC00  # gris FreeCAD par défaut, opaque


def read_objects(z):
    """Renvoie [(nom interne, libellé, fichier .brp, sourceFile A2plus ou None)] pour chaque objet ayant une forme."""
    doc = ET.fromstring(z.read("Document.xml"))
    out = []
    for o in doc.find("ObjectData").iter("Object"):
        props = {p.get("name"): p for p in o.iter("Property")}
        if "Shape" not in props:
            continue
        label = props["Label"].find("String").get("value")
        src = props["sourceFile"].find("String").get("value") if "sourceFile" in props else None
        out.append((o.get("name"), label, props["Shape"].find("Part").get("file"), src))
    return out


def body_members(z, visible):
    """Étapes des corps PartDesign visibles : le corps contient déjà leur forme, il ne faut pas la doubler."""
    doc = ET.fromstring(z.read("Document.xml"))
    members = set()
    for o in doc.find("ObjectData").iter("Object"):
        if not visible.get(o.get("name"), False):
            continue
        for p in o.iter("Property"):
            if p.get("name") == "Group" and p.find("LinkList") is not None:
                members.update(l.get("value") for l in p.find("LinkList").iter("Link"))
    types = {o.get("name"): o.get("type") for o in doc.find("Objects").iter("Object")}
    return {m for m in members if types.get(m, "").startswith("PartDesign::") and types[m] != "PartDesign::Body"}


def read_visibility(z):
    """Renvoie {nom interne: visible} depuis GuiDocument.xml (objets masqués dans FreeCAD)."""
    gui = ET.fromstring(z.read("GuiDocument.xml"))
    vis = {}
    for vp in gui.iter("ViewProvider"):
        for p in vp.iter("Property"):
            if p.get("name") == "Visibility":
                b = p.find("Bool")
                if b is not None:
                    vis[vp.get("name")] = b.get("value") == "true"
    return vis


def read_face_colors(z):
    """Renvoie {nom interne: [couleur packée RGBT par face]} depuis GuiDocument.xml."""
    gui = ET.fromstring(z.read("GuiDocument.xml"))
    colors = {}
    for vp in gui.iter("ViewProvider"):
        for p in vp.iter("Property"):
            if p.get("name") == "DiffuseColor":
                raw = z.read(p.find("ColorList").get("file"))
                n = struct.unpack("<I", raw[:4])[0]
                colors[vp.get("name")] = struct.unpack(f"<{n}I", raw[4:4 + 4 * n])
    return colors


def to_gltf(points):
    """FreeCAD (x, y, z) mm Z-haut -> glTF (x, z, -y) m Y-haut."""
    return np.stack([points[:, 0], points[:, 2], -points[:, 1]], axis=1) * 0.001


def box_uv(pos, nrm, lo, hi):
    """Coordonnées de texture d'une face, en mètres, par projection sur un plan du repère.

    La face est projetée perpendiculairement à l'axe dominant de sa normale moyenne. Le
    second axe de texture (V) suit le plus long des deux axes restants de la pièce entière,
    pour que le fil du bois (texture veinée en V) suive la longueur de chaque planche.
    L'origine dépend de la position de la pièce : deux planches n'ont pas le même motif."""
    n = np.abs(nrm.sum(axis=0))
    a = int(np.argmax(n))
    rest = [k for k in range(3) if k != a]
    size = hi - lo
    u_ax, v_ax = (rest[0], rest[1]) if size[rest[1]] >= size[rest[0]] else (rest[1], rest[0])
    seed = (lo * 7.31 + hi * 3.17).sum()
    off = np.array([np.sin(seed * 12.9898) * 43.7, np.cos(seed * 78.233) * 17.3]) % 1.0
    return np.stack([(pos[:, u_ax] - lo[u_ax]) * 0.001 + off[0],
                     (pos[:, v_ax] - lo[v_ax]) * 0.001 + off[1]], axis=1)


def mesh_object(shape, face_colors, deflection, angle):
    """Maille la forme et regroupe les triangles par couleur : {couleur: (pos, nrm, uv, idx)}."""
    BRepMesh_IncrementalMesh(shape, deflection, False, angle, True)
    faces = IndexedMap()
    TopExp.MapShapes_s(shape, TopAbs_FACE, faces)
    groups = {}
    for i in range(1, faces.Extent() + 1):
        face = TopoDS.Face(faces.FindKey(i))
        loc = TopLoc_Location()
        tri = BRep_Tool.Triangulation_s(face, loc)
        if tri is None:
            continue
        if not tri.HasNormals():
            BRepLib_ToolTriangulatedShape.ComputeNormals_s(face, tri)
        trsf = loc.Transformation()
        nn, nt = tri.NbNodes(), tri.NbTriangles()
        pos = np.empty((nn, 3))
        nrm = np.empty((nn, 3))
        for k in range(nn):
            p = tri.Node(k + 1).Transformed(trsf)
            d = tri.Normal(k + 1).Transformed(trsf)
            pos[k] = (p.X(), p.Y(), p.Z())
            nrm[k] = (d.X(), d.Y(), d.Z())
        idx = np.empty((nt, 3), dtype=np.int64)
        for k in range(nt):
            idx[k] = tri.Triangle(k + 1).Get()
        idx -= 1
        if face.Orientation() == TopAbs_REVERSED:
            idx = idx[:, ::-1]
            nrm = -nrm
        color = face_colors[i - 1] if i - 1 < len(face_colors) else (face_colors[0] if face_colors else DEFAULT_COLOR)
        g = groups.setdefault(color, [[], [], [], 0])
        g[0].append(pos)
        g[1].append(nrm)
        g[2].append(idx + g[3])
        g[3] += nn
    if not groups:
        return {}
    allpos = np.concatenate([p for g in groups.values() for p in g[0]])
    lo, hi = allpos.min(axis=0), allpos.max(axis=0)
    return {c: (to_gltf(np.concatenate(g[0])), to_gltf(np.concatenate(g[1])) * 1000.0,
                np.concatenate([box_uv(p, n, lo, hi) for p, n in zip(g[0], g[1])]), np.concatenate(g[2]))
            for c, g in groups.items()}


def srgb_to_linear(c8):
    c = c8 / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def is_brass(r, g, b):
    """Teinte laiton/or (ex. c7911d) : rouge > vert > bleu nettement."""
    return r > 120 and r > g > b and (r - b) > 80


class GlbWriter:
    def __init__(self):
        self.bin = bytearray()
        self.j = {"asset": {"version": "2.0", "generator": "fcstd2glb"}, "scenes": [{"nodes": []}], "scene": 0,
                  "nodes": [], "meshes": [], "materials": [], "accessors": [], "bufferViews": []}
        self.materials = {}

    def _view(self, data, target):
        while len(self.bin) % 4:
            self.bin.append(0)
        self.j["bufferViews"].append({"buffer": 0, "byteOffset": len(self.bin), "byteLength": len(data), "target": target})
        self.bin += data
        return len(self.j["bufferViews"]) - 1

    def _accessor(self, arr, ctype, typ, target, minmax=False):
        acc = {"bufferView": self._view(arr.tobytes(), target), "componentType": ctype, "count": len(arr), "type": typ}
        if minmax:
            acc["min"] = arr.min(axis=0).tolist()
            acc["max"] = arr.max(axis=0).tolist()
        self.j["accessors"].append(acc)
        return len(self.j["accessors"]) - 1

    def material(self, packed):
        if packed not in self.materials:
            r, g, b, t = (packed >> 24) & 255, (packed >> 16) & 255, (packed >> 8) & 255, packed & 255
            alpha = 1.0 - t / 255.0
            m = {"name": f"c_{r:02x}{g:02x}{b:02x}" + (f"_t{t}" if t else ""),
                 # glTF attend des couleurs linéaires, FreeCAD stocke du sRGB.
                 "pbrMetallicRoughness": {"baseColorFactor": [srgb_to_linear(r), srgb_to_linear(g),
                                                              srgb_to_linear(b), alpha],
                                          "metallicFactor": 0.9 if is_brass(r, g, b) else 0.0,
                                          "roughnessFactor": 0.35 if is_brass(r, g, b) else 0.6},
                 "doubleSided": False}
            if alpha < 1.0:
                m["alphaMode"] = "BLEND"
            self.j["materials"].append(m)
            self.materials[packed] = len(self.j["materials"]) - 1
        return self.materials[packed]

    def _attach(self, parent):
        idx = len(self.j["nodes"]) - 1
        if parent is None:
            self.j["scenes"][0]["nodes"].append(idx)
        else:
            self.j["nodes"][parent].setdefault("children", []).append(idx)
        return idx

    def add_group(self, name, parent=None):
        self.j["nodes"].append({"name": name})
        return self._attach(parent)

    def add_node(self, name, groups, parent=None):
        prims = []
        for color, (pos, nrm, uv, idx) in groups.items():
            prims.append({"attributes": {"POSITION": self._accessor(pos.astype(np.float32), 5126, "VEC3", 34962, True),
                                         "NORMAL": self._accessor(nrm.astype(np.float32), 5126, "VEC3", 34962),
                                         "TEXCOORD_0": self._accessor(uv.astype(np.float32), 5126, "VEC2", 34962)},
                          "indices": self._accessor(idx.astype(np.uint32).reshape(-1), 5125, "SCALAR", 34963),
                          "material": self.material(color)})
        self.j["meshes"].append({"name": name, "primitives": prims})
        self.j["nodes"].append({"name": name, "mesh": len(self.j["meshes"]) - 1})
        return self._attach(parent)

    def save(self, path):
        while len(self.bin) % 4:
            self.bin.append(0)
        self.j["buffers"] = [{"byteLength": len(self.bin)}]
        js = json.dumps(self.j, separators=(",", ":")).encode()
        js += b" " * (-len(js) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(self.bin)))
            f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
            f.write(struct.pack("<II", len(self.bin), 0x004E4942) + bytes(self.bin))


def clean_label(label):
    """Retire le suffixe _001 ajouté par A2plus à l'import."""
    return label.removesuffix("_001")


def read_shape(z, brp):
    shape = TopoDS_Shape()
    tmp = _extract(z, brp)
    BRepTools.Read_s(shape, tmp, BRep_Builder())
    os.remove(tmp)
    return shape


def convert_doc(path, w, args, trsf=None, explode=(), parent=None, depth=0):
    """Convertit un document ; renvoie le nombre de triangles écrits."""
    z = zipfile.ZipFile(path)
    colors = read_face_colors(z)
    visible = read_visibility(z) if args.visible_only else {}
    skip = body_members(z, visible) if args.visible_only else set()
    total = 0
    for name, label, brp, src in read_objects(z):
        clean = clean_label(label)
        if args.visible_only and not visible.get(name, True):
            continue
        if name in skip:
            continue   # étape d'un corps PartDesign : le corps la contient déjà
        if depth == 0 and any(clean.startswith(e) for e in args.exclude):
            continue
        t0 = time.time()
        shape = read_shape(z, brp)
        sub = [e.split("/", 1)[1] if "/" in e else "" for e in explode if e.split("/", 1)[0] == clean]
        if sub and src:
            # Sous-ensemble à détailler : ses pièces, dans le repère du parent (placement de l'objet).
            child_trsf = shape.Location().Transformation()
            if trsf is not None:
                child_trsf = trsf.Multiplied(child_trsf)
            src_path = os.path.normpath(os.path.join(os.path.dirname(path), src.replace("\\", "/")))
            print(f"{'  ' * depth}{clean} -> détaillé depuis {os.path.relpath(src_path)}", flush=True)
            group = w.add_group(clean, parent)
            total += convert_doc(src_path, w, args, child_trsf, [e for e in sub if e], group, depth + 1)
            continue
        if trsf is not None:
            shape = shape.Moved(TopLoc_Location(trsf))
        groups = mesh_object(shape, colors.get(name, ()), args.deflection, args.angle)
        n = sum(len(g[2]) for g in groups.values())
        total += n
        w.add_node(clean, groups, parent)
        if depth == 0 or args.verbose:
            print(f"{'  ' * depth}{clean:55s} {n:8d} triangles  {len(groups):2d} couleurs  {time.time() - t0:5.1f}s", flush=True)
    return total


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("dst")
    ap.add_argument("--deflection", type=float, default=0.1, help="écart de corde max en mm")
    ap.add_argument("--angle", type=float, default=0.5, help="écart angulaire max en radians")
    ap.add_argument("--exclude", nargs="*", default=[], help="libellés de premier niveau à ignorer (préfixe)")
    ap.add_argument("--explode", nargs="*", default=[], help="sous-ensembles à détailler, ex. \"A/B\"")
    ap.add_argument("--visible-only", action="store_true",
                    help="ignore les objets masqués dans FreeCAD (utile pour un fichier de pièce, dont chaque étape a une forme)")
    ap.add_argument("--verbose", action="store_true", help="affiche aussi les pièces des sous-ensembles détaillés")
    a = ap.parse_args()

    w = GlbWriter()
    total = convert_doc(a.src, w, a, explode=a.explode)
    w.save(a.dst)
    print(f"Total : {total} triangles -> {a.dst}")


def _extract(z, member):
    """BRepTools.Read_s veut un chemin : extrait le .brp dans un fichier temporaire."""
    fd, path = tempfile.mkstemp(suffix=".brp")
    with os.fdopen(fd, "wb") as f:
        f.write(z.read(member))
    return path


if __name__ == "__main__":
    main()
