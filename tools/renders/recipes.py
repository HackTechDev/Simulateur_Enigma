# Les 33 vues des fiches d'information, rendues avec Blender depuis les fichiers FreeCAD.
# Les noms de fichiers reprennent l'ordre et les sujets de l'article de wooddragon48, pour que
# godot/scripts/info_sheets.gd n'ait pas à changer.
#
# « src » : liste de modèles à importer ensemble. Chacun est un fichier FreeCAD (relatif à
# « FreeCad Files/ ») avec ses options de conversion, ou "full" pour la machine complète.
# Les autres clés sont décrites en tête de render_blender.py.

FULL = "full"
# Machine complète : sous-ensembles détaillés en pièces pour pouvoir isoler ou cadrer un détail.
FULL_EXPLODE = [
    "Keyboard Key Stop-Guide Assembly",
    "Lamp Board Assembly/Lamp Board Socket Plate Assembly",
    "Patch Panel Assembly",
    "Box Assembly/Box Lid Assembly_002/Box Lid Top Assembly",   # libellé A2plus avec suffixe
    "Box Assembly/Box Front Door Assembly",
    "Box Assembly/Box Bottom Assembly",
]


def part(path, explode=(), visible_only=False):
    return {"file": path, "explode": list(explode), "visible_only": visible_only}


ROTOR1 = "Parts/Rotors/Assembly/Rotor 1 Assembly.FCStd"
ROTOR_PARTS = ["Ratchet Base Assembly", "Output Plate Assembly", "Thumb Wheel Number 1 Assembly"]
PLUG = "Parts/Patch Panel/Assembly/Patch Panel Plug Assembly.FCStd"
HOLD_DOWN = "Parts/Lid/Assembly/Lid Hold Down Assembly.FCStd"

RECIPES = {
    "01-switch-board-micro-switches": {
        "src": [FULL], "only": ["Switch Board Micro Switch Mount Plate Assembly"], "view": [30, 32], "zoom": 1.15},
    "02-keyboard-hex-keys": {
        "src": [FULL], "only": ["Keyboard Key Stop-Guide Assembly"], "view": [25, 28]},
    "03-keyboard-hex-switch-lever-detail": {
        "src": [FULL], "only": ["Keyboard Key Stop-Guide Assembly", "Switch Board Micro Switch Mount Plate Assembly"],
        "aim": [0.12, 0.5, 0.35], "zoom": 3.0, "view": [-50, 18]},
    "04-keyboard-hex-key-stop-guide-detail": {
        "src": [FULL], "only": ["Keyboard Key Stop-Guide Assembly"],
        "aim": [0.1, 0.2, 0.6], "zoom": 2.6, "view": [-35, 14]},
    "05-lamp-board-e10-sockets": {
        "src": [FULL], "only": ["Lamp Board Assembly", "E10 LED Bulb"], "view": [20, 32]},
    "06-patch-panel": {
        "src": [FULL], "only": ["Patch Panel Assembly"], "view": [25, 30]},
    "07-patch-panel-plug-exploded": {
        "src": [part(PLUG)], "explode": {"axis": "auto", "factor": 2.6, "leaves": True}, "view": [35, 25]},
    "08-patch-panel-plug": {
        "src": [part(PLUG)], "view": [40, 25]},
    "09-patch-panel-jack-shorting-bar": {
        "src": [part("Parts/Patch Panel/Assembly/Banana Jack Socket Inserted Assembly.FCStd", ["Shorting Bar"])],
        "view": [35, 20]},
    "10-rotors-assembled": {
        "src": [FULL], "only": ["Rotor 1 Assembly", "Rotor 2 Assembly", "Rotor 3 Assembly"],
        "explode": {"axis": [1, 0, 0], "factor": 1.6}, "view": [55, 12]},
    "11-rotors-letter-ring": {
        "src": [part(ROTOR1)], "view": [10, 8], "zoom": 1.25},
    "12-rotors-exploded": {
        "src": [part(ROTOR1, ROTOR_PARTS)], "explode": {"axis": [0, 0, 1], "gap": 9, "leaves": True},
        "view": [35, 12]},
    "13-rotors-input-pcb-pogo-pins": {
        "src": [part("Parts/Rotors/Assembly/Ratchet Base Assembly.FCStd")], "view": [30, 40]},
    "14-rotors-pcb-pair-contacts": {
        "src": [part(ROTOR1, ROTOR_PARTS)],
        "only": ["Input Circuit Board", "Board to Board Pogo Pin", "High Current Pogo Pin",
                 "Output Circuit Board", "Output Contact"],
        "hide": ["Output Contact Plate"],
        "explode": {"axis": [0, 0, 1], "factor": 2.2, "leaves": True}, "view": [30, 25]},
    "15-reflector-d-housing": {
        "src": [FULL], "only": ["Reflector Assembly"], "view": [-60, 18]},
    "16-reflector-d-exploded": {
        "src": [part("Parts/Reflector/Assembly/Reflector Assembly.FCStd")],
        "explode": {"axis": [0, 0, 1], "gap": 18}, "view": [35, 15]},
    "17-frame-base-rotor-supports": {
        "src": [FULL], "only": ["Base Plate Assembly", "Frame"], "view": [30, 32]},
    "18-frame-axle-brass-tubes": {
        "src": [part("Parts/Frame/Tools/Axle Soldering Support.FCStd", visible_only=True),
                part("Parts/Rotors/Assembly/Axle Assembly.FCStd")],
        "xray": ["Body"], "view": [35, 22]},
    "19-frame-rotor-bearing-plate": {
        "src": [FULL], "only": ["Frame Left Rotor Bearing Plate Assembly"], "view": [-65, 15]},
    "20-rocker": {
        "src": [FULL], "only": ["Rocker Assembly"], "view": [30, 32]},
    "21-power-switch-panel": {
        "src": [FULL], "only": ["Power Switch Panel Assembly"], "view": [25, 45]},
    "22-case-wrapper": {
        "src": [FULL], "only": ["Case Assembly"], "view": [30, 25]},
    "23-lid-forming-buck": {
        "src": [part("Parts/Lid/Parts/Lid Buck.FCStd", visible_only=True),
                part("Parts/Lid/Parts/Lid Shell.FCStd", visible_only=True)],
        "sources": {"0": {"tint": [0.78, 0.62, 0.42]},
                    "1": {"shift": [0, 0, 120], "tint": [0.35, 0.85, 0.35], "xray": True}},
        "view": [25, 30]},
    "24-lid-assembly": {
        "src": [part("Parts/Lid/Assembly/Lid Assembly.FCStd")], "view": [20, 40]},
    "25-lid-power-selector-switch": {
        "src": [part("Parts/Lid/Assembly/Lid Power Switch And External Power Assembly.FCStd")], "view": [20, 40]},
    "26-lid-hold-down-catch": {
        "src": [part(HOLD_DOWN)], "view": [30, 25]},
    "27-lid-hold-down-catch-exploded": {
        "src": [part(HOLD_DOWN)], "explode": {"axis": [0, 0, 1], "gap": 10, "leaves": True}, "view": [30, 15]},
    "28-lid-lamp-baffle": {
        "src": [part("Parts/Lid/Assembly/Lid Lamp Baffle Assembly.FCStd")], "view": [15, 50]},
    "29-battery-box": {
        "src": [part("Parts/Battery Box/Assembly/Battery Box Assembly.FCStd")],
        "xray": ["Battery Box Case", "Battery Box Lid"], "view": [35, 25]},
    "30-box-wooden-lid-stay": {
        "src": [FULL], "only": ["Box Assembly"], "view": [45, 22]},
    "31-box-lid-latch": {
        "src": [FULL], "only": ["Box Assembly"], "focus": ["Box Latch Plate"], "zoom": 0.4,
        # porte avant ouverte à plat : la plaque regarde vers le bas
        "view": [0, -35]},
    "32-box-lid-instruction-sheet-badge": {
        "src": [FULL], "only": ["Box Assembly"], "focus": ["Box Lid Top Assembly"], "zoom": 0.9, "view": [0, 35]},
    "33-box-finger-joints": {
        # Coin arrière gauche vu de l'extérieur : queues aveugles visibles par transparence.
        "src": [part("Parts/Box/Assembly/Box Bottom Assembly.FCStd")],
        "only": ["Box Bottom Left Side Assembly", "Box Bottom Rear Side Assembly"],
        "tint": {"Box Bottom Left Side Assembly": [0.45, 0.78, 0.80],
                 "Box Bottom Rear Side Assembly": [0.86, 0.70, 0.45]},
        "xray": ["Box Bottom Left Side Assembly", "Box Bottom Rear Side Assembly"], "xray_alpha": 0.35,
        "edges": {"hidden": True},
        "aim": [0.0, 1.0, 0.6], "zoom": 4.0, "view": [-135, 22]},
}

# Arêtes tracées partout, comme dans FreeCAD, sauf si la recette en décide autrement.
for _r in RECIPES.values():
    _r.setdefault("edges", True)
