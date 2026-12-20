#!/usr/bin/env python3
"""Rend les 33 vues des fiches d'information avec Blender, depuis les fichiers FreeCAD.

  tools/build_renders.sh              toutes les vues
  tools/build_renders.sh 12 27        seulement les vues dont le nom commence par 12 ou 27

Les modèles intermédiaires (.glb) sont gardés dans build/renders/cache/ : seul le premier
rendu d'un modèle paie la conversion. Les images vont dans godot/info/images/.
"""
import hashlib, json, os, subprocess, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
from recipes import RECIPES, FULL, FULL_EXPLODE  # noqa: E402

CAD = os.path.join(ROOT, "FreeCad Files")
CACHE = os.path.join(ROOT, "build", "renders", "cache")
OUT = os.path.join(ROOT, "godot", "info", "images")
PY = os.path.join(ROOT, "tools", ".venv", "bin", "python")
CONVERT = os.path.join(ROOT, "tools", "fcstd2glb.py")
BLENDER = os.environ.get("BLENDER", "/home/util01/GRAPH3D/blender-5.2.1-linux-x64/blender")
DEFLECTION = "0.1"   # plus fin que le simulateur (0,25 mm) : les vues sont rapprochées


def model(src):
    """Chemin du .glb d'une source de recette, converti au besoin."""
    if src == FULL:
        src = {"file": "Assembly/Enigma Assembly.FCStd", "explode": FULL_EXPLODE, "visible_only": False}
    key = hashlib.sha1(json.dumps([src, DEFLECTION], sort_keys=True).encode()).hexdigest()[:12]
    glb = os.path.join(CACHE, key + ".glb")
    if not os.path.exists(glb):
        cmd = [PY, CONVERT, os.path.join(CAD, src["file"]), glb, "--deflection", DEFLECTION, "--angle", "0.4"]
        if src["explode"]:
            cmd += ["--explode", *src["explode"]]
        if src["visible_only"]:
            cmd.append("--visible-only")
        print(f"  conversion de {src['file']}…", flush=True)
        subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL)
    return glb


def main():
    if not os.path.exists(CAD):
        sys.exit(f"Sources CAO introuvables : {CAD}")
    if not os.access(BLENDER, os.X_OK):
        sys.exit(f"Blender introuvable : {BLENDER} (variable BLENDER)")
    os.makedirs(CACHE, exist_ok=True)
    os.makedirs(OUT, exist_ok=True)
    wanted = sys.argv[1:]
    names = [n for n in RECIPES if not wanted or any(n.startswith(w) for w in wanted)]
    failed = []
    for n in names:
        t0 = time.time()
        r = RECIPES[n]
        print(n, flush=True)
        glbs = [model(s) for s in r["src"]]
        rec = os.path.join(CACHE, n + ".json")
        json.dump({k: v for k, v in r.items() if k != "src"}, open(rec, "w"))
        png = os.path.join(OUT, n + ".png")
        p = subprocess.run([BLENDER, "-b", "--factory-startup", "-P", os.path.join(HERE, "render_blender.py"),
                            "--", png, rec, *glbs], capture_output=True, text=True)
        if p.returncode != 0 or not os.path.exists(png) or "Traceback" in p.stdout + p.stderr:
            failed.append(n)
            print((p.stdout + p.stderr)[-2500:])
        print(f"  {time.time() - t0:.0f} s", flush=True)
    print(f"{len(names) - len(failed)} vue(s) rendue(s) dans {os.path.relpath(OUT, ROOT)}")
    if failed:
        sys.exit("Échecs : " + ", ".join(failed))


if __name__ == "__main__":
    main()
