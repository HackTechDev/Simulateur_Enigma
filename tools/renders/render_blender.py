# Rendu Blender d'une vue des fiches d'information, à partir d'un .glb produit par fcstd2glb.py.
# Appelé par build_renders.py :
#   blender -b --factory-startup -P render_blender.py -- SORTIE.png RECETTE.json MODELE.glb [MODELE2.glb…]
#
# Repère : l'import glTF de Blender redonne le repère FreeCAD (Z en haut, mètres) ;
# l'avant de la machine (clavier, tableau de connexions) est du côté -Y.
#
# Clés de la recette (toutes facultatives sauf « view ») :
#   view    [azimut, élévation] en degrés ; azimut 0 = caméra devant (-Y), positif vers +X
#   only    préfixes de noms à garder (les autres objets sont supprimés)
#   hide    préfixes de noms à supprimer
#   focus   préfixes des objets à cadrer (par défaut : tout)
#   zoom    >1 resserre le cadrage (détail), <1 l'élargit
#   explode {"axis": [x, y, z] ou "auto", "factor": f, "names": [préfixes], "leaves": bool} :
#           écarte les objets le long de l'axe (f = 1 : rien ; 2 : écarts doublés). Par défaut les
#           objets de premier niveau ; « leaves » : chaque pièce ; « auto » : plus grande dimension.
#   shift   {préfixe: [dx, dy, dz] en mm} : déplace des objets (vue éclatée à la main)
#   xray    préfixes d'objets rendus translucides
#   tint    {préfixe: [r, g, b]} : couleur imposée (sRGB 0–1), ex. la forme de cintrage
#   lens    focale en mm (50 par défaut)
#   aim     [fx, fy, fz] : point visé, en fractions de la boîte du cadrage (0,5 = centre) ;
#           avec « zoom », cadre un détail autour de ce point
#   sources {indice du modèle: {"shift": [mm], "tint": [r, g, b], "xray": bool}} : options
#           propres à un des modèles importés (0 = le premier)
#   xray_alpha  opacité des objets translucides (0,22 par défaut)
#   edges   trace les arêtes des faces CAO, comme FreeCAD (Freestyle) : true pour tout, ou
#           {"names": [préfixes], "hidden": bool (arêtes cachées, en plus clair), "thickness": px,
#            "color": [r, g, b]}
import bpy, bmesh, json, math, sys
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:]
out, recipe_path, glbs = argv[0], argv[1], argv[2:]
R = json.load(open(recipe_path))
W, H = R.get("size", [1350, 820])

bpy.ops.wm.read_factory_settings(use_empty=True)
for i, glb in enumerate(glbs):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=glb)
    for o in set(bpy.data.objects) - before:
        o["source"] = i
scene = bpy.context.scene


def name_of(o):
    return o.name


def match(o, prefixes):
    return any(o.name.startswith(p) for p in prefixes)


def subtree(o):
    yield o
    for c in o.children:
        yield from subtree(c)


def meshes_under(objs):
    for o in objs:
        for d in subtree(o):
            if d.type == "MESH":
                yield d


roots = [o for o in scene.objects if o.parent is None]

# --- Sélection des objets ------------------------------------------------------
def delete_tree(o):
    for d in list(subtree(o)):
        bpy.data.objects.remove(d, do_unlink=True)

if "only" in R:
    keep = set()
    for o in scene.objects:
        if match(o, R["only"]):
            keep.update(subtree(o))
            p = o.parent
            while p:
                keep.add(p)
                p = p.parent
    for o in list(scene.objects):
        if o not in keep:
            bpy.data.objects.remove(o, do_unlink=True)
for o in list(scene.objects):
    if o.name in bpy.data.objects and match(o, R.get("hide", [])):
        delete_tree(o)
roots = [o for o in scene.objects if o.parent is None]


def world_bbox(objs):
    lo = Vector((1e9, 1e9, 1e9))
    hi = Vector((-1e9, -1e9, -1e9))
    for m in meshes_under(objs):
        for c in m.bound_box:
            w = m.matrix_world @ Vector(c)
            lo = Vector(map(min, lo, w))
            hi = Vector(map(max, hi, w))
    return lo, hi


# --- Vue éclatée ---------------------------------------------------------------
def movable(prefixes):
    """Objets à déplacer : ceux qui portent le préfixe, sinon les objets de premier niveau."""
    if prefixes:
        return [o for o in scene.objects if match(o, prefixes)
                and not any(match(p, prefixes) for p in _parents(o))]
    return roots


def _parents(o):
    p = o.parent
    while p:
        yield p
        p = p.parent

bpy.context.view_layer.update()
if "explode" in R:
    ex = R["explode"]
    if ex.get("leaves"):
        objs = [o for o in scene.objects if o.type == "MESH"]
    else:
        objs = movable(ex.get("names"))
    if ex.get("axis", "auto") == "auto":
        lo_, hi_ = world_bbox(objs)
        ext = hi_ - lo_
        axis = Vector([1.0 if i == max(range(3), key=lambda k: ext[k]) else 0.0 for i in range(3)])
    else:
        axis = Vector(ex["axis"]).normalized()
    centers = {o: sum(world_bbox([o]), Vector()) / 2 for o in objs}
    if "gap" in ex:
        # Couches : les pièces dont les centres sont à moins de 1 mm forment une couche ;
        # les couches sont espacées régulièrement de « gap » mm en plus de leur écart d'origine.
        order = sorted(objs, key=lambda o: centers[o].dot(axis))
        layer, last, shift = -1, None, {}
        for o in order:
            p = centers[o].dot(axis)
            if last is None or p - last > 0.001:
                layer += 1
            last = p
            shift[o] = layer
        mid = layer / 2
        for o in objs:
            d = (shift[o] - mid) * ex["gap"] * 0.001
            o.matrix_world = Matrix.Translation(axis * d) @ o.matrix_world
            bpy.context.view_layer.update()
    else:
        mean = sum((c.dot(axis) for c in centers.values()), 0.0) / len(objs)
        for o in objs:
            d = (centers[o].dot(axis) - mean) * (ex["factor"] - 1.0)
            o.matrix_world = Matrix.Translation(axis * d) @ o.matrix_world
            bpy.context.view_layer.update()
for prefix, mm in R.get("shift", {}).items():
    for o in movable([prefix]):
        o.matrix_world = Matrix.Translation(Vector(mm) * 0.001) @ o.matrix_world
def from_source(i):
    return [o for o in scene.objects if o.get("source") == i and (o.parent is None or o.parent.get("source") != i)]

for i, opt in R.get("sources", {}).items():
    if "shift" in opt:
        for o in from_source(int(i)):
            o.matrix_world = Matrix.Translation(Vector(opt["shift"]) * 0.001) @ o.matrix_world
bpy.context.view_layer.update()

# --- Matériaux -------------------------------------------------------------------
def to_srgb(c):
    return c * 12.92 if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055


def hexcol(rgb):
    return "".join("%02x" % round(to_srgb(max(0.0, min(1.0, v))) * 255) for v in rgb[:3])


def principled(mat):
    mat.use_nodes = True
    return next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")


def add_bump(mat, scale, strength):
    nt = mat.node_tree
    bsdf = principled(mat)
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = scale
    noise.inputs["Detail"].default_value = 6.0
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = strength
    bump.inputs["Distance"].default_value = 0.0002
    nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])


def make_wood(mat):
    nt = mat.node_tree
    bsdf = principled(mat)
    coord = nt.nodes.new("ShaderNodeTexCoord")
    mapping = nt.nodes.new("ShaderNodeMapping")
    mapping.inputs["Scale"].default_value = (1.0, 1.0, 14.0)   # veines allongées
    wave = nt.nodes.new("ShaderNodeTexWave")
    wave.wave_type = "BANDS"
    wave.inputs["Scale"].default_value = 60.0
    wave.inputs["Distortion"].default_value = 6.0
    wave.inputs["Detail"].default_value = 3.0
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (0.30, 0.13, 0.05, 1)
    ramp.color_ramp.elements[1].color = (0.12, 0.05, 0.018, 1)
    nt.links.new(coord.outputs["Object"], mapping.inputs["Vector"])
    nt.links.new(mapping.outputs["Vector"], wave.inputs["Vector"])
    nt.links.new(wave.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.5


def make_xray(mat):
    bsdf = principled(mat)
    bsdf.inputs["Alpha"].default_value = R.get("xray_alpha", 0.22)
    bsdf.inputs["Roughness"].default_value = 0.15
    if hasattr(mat, "surface_render_method"):
        mat.surface_render_method = "BLENDED"
    else:
        mat.blend_method = "BLEND"
    mat.use_backface_culling = False


# L'import glTF de Blender convertit une seconde fois les couleurs du .glb (déjà linéaires) :
# on annule cette conversion avant de classer les couleurs comme dans le simulateur.
for mat in bpy.data.materials:
    if not mat.use_nodes:
        continue
    bsdf = principled(mat)
    col = [to_srgb(v) for v in bsdf.inputs["Base Color"].default_value[:3]]
    bsdf.inputs["Base Color"].default_value = (*col, 1)
    metal = bsdf.inputs["Metallic"].default_value
    h = hexcol(col)
    if R.get("debug"):
        print("MATERIAU", mat.name, h, round(metal, 2))
    if metal > 0.5:   # laiton, cuivre
        bsdf.inputs["Roughness"].default_value = 0.28
        bsdf.inputs["Metallic"].default_value = 1.0
    elif h in ("838383", "818181", "646464", "4d4d4d", "3a3a3a", "383838"):
        bsdf.inputs["Base Color"].default_value = (0.012, 0.012, 0.013, 1)
        bsdf.inputs["Roughness"].default_value = 0.6
        bsdf.inputs["Specular IOR Level"].default_value = 0.08   # au-delà, les grandes lampes grisent le noir
        add_bump(mat, 900.0, 0.25)   # peinture givrée
    elif h in ("e7e7e7", "f6f6f6", "a8a8a8", "d3d3d3", "cccccc", "cbcbcb", "959595"):
        bsdf.inputs["Base Color"].default_value = (0.55, 0.56, 0.57, 1)
        bsdf.inputs["Metallic"].default_value = 1.0
        bsdf.inputs["Roughness"].default_value = 0.3
    elif h in ("e7dbc6", "ccb590"):
        make_wood(mat)
    elif h in ("ffffff", "ebebeb", "eaeaea"):
        bsdf.inputs["Base Color"].default_value = (0.75, 0.74, 0.70, 1)
        bsdf.inputs["Roughness"].default_value = 0.6
    else:
        bsdf.inputs["Roughness"].default_value = 0.45

# Translucides et couleurs imposées : matériaux propres à ces objets.
def override(objs, fn):
    for m in meshes_under(objs):
        for slot in m.material_slots:
            if slot.material:
                new = slot.material.copy()
                fn(new)
                slot.link = "OBJECT"
                slot.material = new

for prefix, rgb in R.get("tint", {}).items():
    lin = [((c + 0.055) / 1.055) ** 2.4 if c > 0.04045 else c / 12.92 for c in rgb]
    def tint(m, lin=lin):
        for n in list(m.node_tree.nodes):
            if n.type not in ("BSDF_PRINCIPLED", "OUTPUT_MATERIAL"):
                m.node_tree.nodes.remove(n)
        b = principled(m)
        b.inputs["Base Color"].default_value = (*lin, 1)
        b.inputs["Metallic"].default_value = 0.0
        b.inputs["Roughness"].default_value = 0.5
    override(movable([prefix]), tint)
if R.get("xray"):
    override(movable(R["xray"]), make_xray)
for i, opt in R.get("sources", {}).items():
    if "tint" in opt:
        lin = [((c + 0.055) / 1.055) ** 2.4 if c > 0.04045 else c / 12.92 for c in opt["tint"]]
        def tint_src(m, lin=lin):
            for n in list(m.node_tree.nodes):
                if n.type not in ("BSDF_PRINCIPLED", "OUTPUT_MATERIAL"):
                    m.node_tree.nodes.remove(n)
            b = principled(m)
            b.inputs["Base Color"].default_value = (*lin, 1)
            b.inputs["Metallic"].default_value = 0.0
            b.inputs["Roughness"].default_value = 0.5
        override(from_source(int(i)), tint_src)
    if opt.get("xray"):
        override(from_source(int(i)), make_xray)

# --- Caméra ---------------------------------------------------------------------
focus = movable(R["focus"]) if R.get("focus") else [o for o in scene.objects if o.parent is None]
lo, hi = world_bbox(focus)
zoom = R.get("zoom", 1.0)
if "aim" in R:
    # Détail : une boîte réduite d'un facteur « zoom » autour du point visé.
    target = Vector([lo[k] + (hi[k] - lo[k]) * R["aim"][k] for k in range(3)])
    half = (hi - lo) / (2 * zoom)
    lo, hi = target - half, target + half
    zoom = 1.0
center = (lo + hi) / 2
size = (hi - lo).length
az, el = (math.radians(v) for v in R["view"])
direction = Vector((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)))

cam_data = bpy.data.cameras.new("Camera")
cam_data.lens = R.get("lens", 50.0)
cam_data.sensor_fit = "HORIZONTAL"
cam = bpy.data.objects.new("Camera", cam_data)
scene.collection.objects.link(cam)
scene.camera = cam
scene.render.resolution_x, scene.render.resolution_y = W, H
rot = direction.to_track_quat("Z", "Y")   # l'axe -Z de la caméra regarde vers le centre
cam.rotation_euler = rot.to_euler()

# Distance : tous les coins de la boîte du cadrage dans le champ, avec une marge.
tan_h = (cam_data.sensor_width / 2) / cam_data.lens
tan_v = tan_h * H / W
margin = 1.12 / zoom
inv = rot.to_matrix().inverted()
corners = [Vector((x, y, z)) for x in (lo.x, hi.x) for y in (lo.y, hi.y) for z in (lo.z, hi.z)]
dist = 0.0
for c in corners:
    p = inv @ (c - center)          # repère caméra, centré
    need = max(abs(p.x) * margin / tan_h, abs(p.y) * margin / tan_v) + p.z
    dist = max(dist, need)
cam.location = center + direction * dist
cam_data.clip_start = max(0.0005, dist / 200)
cam_data.clip_end = dist * 20 + size * 10

# --- Lumière et fond ----------------------------------------------------------------
world = bpy.data.worlds.new("World")
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes["Background"]
bg.inputs["Color"].default_value = (0.035, 0.038, 0.045, 1)
bg.inputs["Strength"].default_value = 1.0


def area(name, energy, azim, elev, spread, color=(1, 1, 1)):
    d = bpy.data.lights.new(name, "AREA")
    d.energy = energy * size * size * 8
    d.size = size * spread
    d.color = color
    o = bpy.data.objects.new(name, d)
    scene.collection.objects.link(o)
    a, e = math.radians(azim), math.radians(elev)
    v = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    o.location = center + v * size * 2.0
    o.rotation_euler = v.to_track_quat("Z", "Y").to_euler()

base_az = math.degrees(az)
# Grandes lampes douces : une lampe petite et intense laisse sur la peinture noire mate un
# reflet qui la fait paraître grise.
area("Cle", 60, base_az - 40, 50, 4.0, (1.0, 0.96, 0.9))
area("Remplissage", 18, base_az + 60, 20, 5.0, (0.85, 0.9, 1.0))
area("Contre", 35, base_az + 170, 35, 3.0)

# --- Arêtes (Freestyle) -------------------------------------------------------------
# Chaque face CAO est un maillage à part dans le .glb : ses bords (« border ») sont les arêtes
# du modèle FreeCAD, et les silhouettes complètent le contour des surfaces courbes.
def setup_edges(opt):
    if opt is True:
        opt = {}
    coll = bpy.data.collections.new("Aretes")
    names = opt.get("names")
    for m in meshes_under(movable(names) if names else [o for o in scene.objects if o.parent is None]):
        coll.objects.link(m)
    scene.render.use_freestyle = True
    scene.render.line_thickness_mode = "ABSOLUTE"
    scene.render.line_thickness = opt.get("thickness", 1.4)
    vl = bpy.context.view_layer
    vl.use_freestyle = True
    fs = vl.freestyle_settings
    fs.crease_angle = math.radians(140)
    for ls in list(fs.linesets):
        fs.linesets.remove(ls)
    rgb = opt.get("color", [0.08, 0.09, 0.1])

    def lineset(name, hidden):
        ls = fs.linesets.new(name)
        # Arêtes cachées : toutes les arêtes, plus claires, sous les visibles (le mode
        # « HIDDEN » de Freestyle n'en trace presque aucune derrière les faces translucides).
        ls.select_by_visibility = not hidden
        ls.select_by_edge_types = True
        ls.select_by_collection = True
        ls.collection = coll
        ls.visibility = "VISIBLE"
        for t in ("silhouette", "border", "crease", "contour", "external_contour"):
            setattr(ls, "select_" + t, t in ("silhouette", "border", "crease"))
        st = ls.linestyle
        st.color = rgb
        st.alpha = 0.5 if hidden else 1.0
        st.thickness = 0.75 if hidden else 1.0
        st.caps = "ROUND"

    if opt.get("hidden"):
        lineset("Cachees", True)
    lineset("Visibles", False)

# --- Rendu ------------------------------------------------------------------------
engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
scene.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in engines else "BLENDER_EEVEE_NEXT"
ee = scene.eevee
for attr, val in (("taa_render_samples", 64), ("use_raytracing", True), ("use_shadows", True)):
    if hasattr(ee, attr):
        setattr(ee, attr, val)
scene.view_settings.view_transform = "AgX" if "AgX" in [i.identifier for i in
    scene.view_settings.bl_rna.properties["view_transform"].enum_items] else "Filmic"
scene.view_settings.look = "None"
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
scene.render.film_transparent = True
scene.render.filepath = out
bpy.ops.render.render(write_still=True)

# Arêtes : seconde passe où les pièces sont en « holdout » (invisibles), avec Freestyle seul.
# Tracées dans la même passe, elles disparaîtraient sous les surfaces translucides d'Eevee.
lines_png = None
if R.get("edges"):
    setup_edges(R["edges"])
    hold = bpy.data.materials.new("Holdout")
    nt = hold.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    nt.links.new(nt.nodes.new("ShaderNodeHoldout").outputs[0], nt.nodes.new("ShaderNodeOutputMaterial").inputs["Surface"])
    for o in scene.objects:
        if o.type == "MESH":
            for slot in o.material_slots:
                slot.link = "OBJECT"
                slot.material = hold
    ee.taa_render_samples = 16
    lines_png = out[:-4] + ".aretes.png"
    scene.render.filepath = lines_png
    bpy.ops.render.render(write_still=True)

# Fond : dégradé gris clair vertical sous l'image rendue (le noir des pièces s'en détache).
import numpy as np
img = bpy.data.images.load(out)
px = np.array(img.pixels[:], dtype=np.float32).reshape(H, W, 4)   # ligne 0 = bas de l'image
top = np.array([0.80, 0.82, 0.85], dtype=np.float32)
bottom = np.array([0.50, 0.53, 0.58], dtype=np.float32)
t = np.linspace(0.0, 1.0, H, dtype=np.float32)[:, None, None]
bg = bottom + (top - bottom) * t
a = px[:, :, 3:4]
rgb = px[:, :, :3] * a + bg * (1.0 - a)    # pixels non prémultipliés dans le PNG
if lines_png:
    li = bpy.data.images.load(lines_png)
    lp = np.array(li.pixels[:], dtype=np.float32).reshape(H, W, 4)
    la = lp[:, :, 3:4]
    rgb = lp[:, :, :3] * la + rgb * (1.0 - la)
    import os
    os.remove(lines_png)
img.pixels[:] = np.concatenate([rgb, np.ones_like(a)], axis=2).ravel()
img.filepath_raw = out
img.file_format = "PNG"
img.save()
print("RENDU", out)
