# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

This folder holds the CAD sources for a 3D-printable "Simplified Enigma Replica" (by wooddragon48, first released on GrabCAD and Hackaday.io), plus a 3D Enigma simulator built on them with Godot: `godot/` for the game, `tools/` for the conversion pipeline. The plan and status of each step are in `ETAPES.md`. The design goal is a replica that looks right but is built from cheap, simple parts: 3D printing, limited CNC work, PCBs, and off-the-shelf hardware such as pogo pins, E10 LED bulbs, banana jacks, micro switches and nesting brass tubes.

- `FreeCad Files/`: the native FreeCAD source. This is the real design data.
- `STEPs/`: neutral STEP exports of the main assemblies, for other CAD tools.
- `3d-printable-enigma-machine-1.snapshot.4.zip` (~1.7 GB): the original download. It holds the same tree that is already unpacked here. Don't unzip it over the working files.
- `Simplified Enigma Replica _ Details _ Hackaday.io.html`: a saved copy of the designer's write-up. It explains *why* each subsystem is designed the way it is (rotors, reflector, patch panel, keyboard, power switch, case), so read it before you change a mechanism. Its 33 CAD render images in the `_files/` folder are named `NN-<subsystem>-<description>.png`: `NN` is their order in the article, and `<subsystem>` matches the `FreeCad Files/Parts/` folder names. The HTML references were updated to match, so if you rename an image, also update the HTML.

## Git

The repository is on branch `main`. Its remote `origin` is the public GitHub repository https://github.com/HackTechDev/Simulateur_Enigma: push only when the user asks. `.gitignore` deliberately excludes the CAD sources (`FreeCad Files/`, `STEPs/`, the zip, the `iso*.png` renders) because they are too heavy for git. It also excludes the saved Hackaday page and its `_files/` folder: that is third-party content kept locally only. It also excludes everything that can be regenerated: `tools/.venv/` (recreate it with `python3 -m venv tools/.venv && tools/.venv/bin/pip install -r tools/requirements.txt`), Godot's `.godot/` cache, `godot/models/*.glb` (rebuild with `tools/build_models.sh`), and `godot/info/images/` (Blender renders, rebuilt with `tools/build_renders.sh`). A fresh clone needs the CAD sources copied back in before the models can be rebuilt.

## Tooling constraints

- FreeCAD is **not installed** in this environment. The files were saved with FreeCAD **0.19**, and the assemblies use the **A2plus** workbench (`a2p_importedPart_class`).
- An `.FCStd` file is a zip archive, so you can inspect it without FreeCAD:
  - `unzip -l file.FCStd`: lists `Document.xml`, `GuiDocument.xml` and the `PartShape*.brp` BREP files.
  - `unzip -p file.FCStd Document.xml`: prints the object tree, the properties and the A2plus links.
  - Linked-part paths are in the `sourceFile` properties: `unzip -p X.FCStd Document.xml | grep -A2 'name="sourceFile"'`.
- `.step` files are plain-text ISO-10303-21, so you can grep them.

## Godot simulator: CAD to glTF pipeline (`tools/`)

The 3D Enigma simulator in `godot/` is built step by step. The user validates each step before work moves on to the next.

- `tools/.venv` holds `cadquery-ocp` (OpenCascade for Python 3.14). FreeCAD itself is not needed.
- `tools/build_models.sh` rebuilds `godot/models/enigma_full.glb` from `FreeCad Files/Assembly/Enigma Assembly.FCStd` in about 1 minute.
- It calls `tools/fcstd2glb.py`, which reads the `.FCStd` archive directly. It uses the A2plus shapes stored in `PartShape*.brp`, which are already placed in world coordinates, and the per-face colours in `DiffuseColor*`, which are sRGB and get converted to linear for glTF. It converts FreeCAD's Z-up millimetres to glTF's Y-up metres and writes one glTF node per subassembly.
- A2plus fuses each subassembly into a single solid. `--explode "A/B"` replaces a fused subassembly with the separate parts from its own `.FCStd` file. The build uses it for the patch panel, the rotor cover (`Lid Assembly/Lid Rotor Cover Assembly_002`, which also splits the lid into its parts), the 26 key shafts, named `Keyboard <Back|Middle|Front> Key Shaft <letter> Assembly`, and the 28 `E10 LED Bulb` nodes. A bulb's letter is the one on the nearest key in the same row; the 2 extra bulbs are test lamps. The top assembly holds only 6 of the 26 keys, because A2plus skipped a FreeCAD group.
- `tools/step2glb.py` converts STEP files. It works but is very slow on the large STEPs (over 10 minutes for the lamp board), so prefer `fcstd2glb.py`.
- The Godot project is in `godot/`. Run it with `/home/util01/JEUX/GODOT/Godot_v4.7.2-stable_linux.x86_64 --path godot`. After rebuilding the `.glb`, reimport it with `--headless --path godot --import`. In the editor, game embedding must be off (Game tab, top-right menu, uncheck "Embed Game on Next Play"). Otherwise the editor takes the function keys the simulator uses (F5 run, F9 pause…), and F5 or F9 seem to work only on the second press.
- Command-line options for screenshots and demos, handled in `scripts/main.gd`: `-- [--hide-box] [--hide "Lid Assembly,..."] [--settings "rotors=II IV V;rings=BUL;positions=BLA;reflector=B;ukw_d=...;plugboard=AV BS"] [--lid-closed] [--cover-closed] [--show-settings] [--exploded] [--info SHEET] [--mute] [--target x,y,z] [--view yaw,pitch,dist] [--type TEXT] [--screenshot out.png] [--quit-when-done]`. `--type` holds the last letter down, so its lamp stays lit in the capture. For video, add Godot's `--write-movie out.avi --fixed-fps 25` before `--`. ffmpeg is installed to convert the result.
- The letters A–Z are reserved for typing. The other controls are F1 (settings panel), F2 (wooden box), F3 (recentre the view), F4 (reset the rotors to AAA), F5 (lid), F6 (exploded view), F7 (info sheets), F8 (sound) and F9 (rotor cover). Closing the window asks for confirmation (`main.gd`, `auto_accept_quit = false`). The dialog opens on the next frame: the close request is propagated to every node, the dialog included, and it would cancel itself.
- Performance is set for the machine's GPU, an Intel HD 630 (about 40 FPS). The project uses the **Mobile** renderer, which was twice as fast as Forward+ here, with 2048 shadows, FXAA, no MSAA, single-sided materials, and 0.25 mm tessellation. Measure FPS with `--print-fps` before you add heavy effects.
- The cipher logic is in `godot/scripts/enigma/enigma_machine.gd` (`class_name EnigmaMachine`; it has no 3D dependency). Run its tests with `Godot --headless --path godot --script res://tests/test_enigma.gd`, which exits with 0 when they all pass. A newly added `class_name` is only recognised after `--headless --path godot --import`.
- `scripts/machine_controller.gd` connects `EnigmaMachine` to the 3D model:
  - It finds the key shafts and bulbs by node name and adds clickable `StaticBody3D` boxes to the keys.
  - It reparents each `Rotor N Assembly` under a pivot on the rotor axis (glTF y = 0.076, z = -0.0695).
  - Rotor calibration: at angle 0 the top letters are A, A, N (rotor 3 is mounted flipped in the CAD), but the lid windows sit one notch forward of the top and show the previous letter, so `ROTOR_ZERO_LETTER` is [-1, -1, 12]. Check calibration with `--lid-closed`. A positive rotation about X takes the window from A to B.
  - Rotor cover (the flap over the thumbwheels, on the lid): `Lid Rotor Cover` and its three `Lid Rotor Cover Lens Frame` nodes are reparented under a pivot, child of `Lid Assembly`, at glTF (0, 0.1317, -0.1409) on an axis parallel to the lid hinge. The CAD model is open; +32° about X closes it, its front edge under the two hold-down catches. Because the pivot is a child of the lid, the cover follows F5.
  - Clickable bodies carry a `kind` meta (`key`, `rotor`, `socket`), resolved by `_pick()`. A mouse wheel over a rotor turns it, and the event is consumed so the camera doesn't zoom.
  - `apply_settings(dict)` validates everything before changing anything and emits `settings_changed`. `typing_enabled` is false while the settings panel is open.
  - Lid: `Lid Assembly` is reparented under a pivot at the hinge, glTF (0, 0.1049, -0.1423). The CAD model is open; +45° about X closes it. When it is closed, an additive quad at y = 0.1212 shows the lit lamp through the letter window.
- `scripts/plugboard_3d.gd` handles the patch panel, which is exploded in the build. It maps the 26 `Banana Jack Socket*` nodes to letters by row height, then by x (QWERTZUIO / ASDFGHJK / PYXCVBNML). Each cable is two copies of the `Patch Panel Plug Assembly` mesh, offset from the `Inserted` socket (Q), plus a procedural tube. Cables are rebuilt from `enigma.get_plugboard()` on `settings_changed`.
- `scripts/settings_panel.gd` is built by `hud.gd` and toggled with F1.
- `scripts/materials.gd` (`class_name EnigmaMaterials`) replaces the CAD colours at startup. It classifies each surface by its sRGB FreeCAD colour (838383 → black wrinkle paint, e7e7e7/f6f6f6 → steel, e7dbc6 under `Box Assembly` → wood, metallic → brass), plus the `BY_NAME` exceptions. The meshes have no UVs, so textures use triplanar mapping.
- `scripts/sound_fx.gd` synthesizes 7 sounds as `AudioStreamWAV` at startup; there are no audio files. The controller and plugboard call `sfx.play(name)`.
- `scripts/exploded_view.gd`: the `PARTS` table gives each group a label, an info sheet id, node names and an offset. Nodes are resolved to their top-level ancestor under the machine, so rotor and lid pivots move too. Picking tests the rays against cached AABBs and keeps the smallest box that is hit. While the view is exploded, `controller.locked` blocks typing and clicks. Cables are parented to `Patch Panel Assembly`, so they follow it.
- `scripts/info_sheets.gd` (`class_name InfoSheets`) holds 13 French sheets that paraphrase the Hackaday article, with image captions. `info_panel.gd` displays them (F7). The images are Blender renders of the CAD model, one per article view, made by `tools/build_renders.sh`; they are regenerated, not versioned.
- `scripts/hud.gd` draws the on-screen display.
- `tests/test_interaction.gd` pushes real input events into the scene. It needs a display, so do not run it with `--headless`. Wait on animations with `_seconds()`, not with a frame count: the frame rate varies.
- Export: `tools/export_linux.sh [--run] [--sans-images]` and `tools/export_web.sh [--serve [port]] [--sans-images]` write to `build/`, which git ignores. They use the presets in `godot/export_presets.cfg` and the shared `tools/export_common.sh` (`GODOT` env var overrides the Godot path). The web build is the no-threads variant, so it needs no COOP/COEP headers, and it uses the Compatibility renderer; `main.gd` `_tune_for_compatibility()` adjusts the shadow bias and lighting for it. Preview that renderer locally with `--rendering-method gl_compatibility --rendering-driver opengl3`. The web font has no symbols such as ◀ ▶, so keep UI strings to Latin text and common punctuation. `--sans-images` moves `godot/info/images/` aside during the export, then restores it, for a lighter build without the sheet images.
- Sheet images: `tools/build_renders.sh [prefix…]` runs `tools/renders/build_renders.py`. For each recipe in `tools/renders/recipes.py`, it converts the source `.FCStd` files to `.glb` (cached in `build/renders/cache/`, keyed by the source and its options), then runs `blender -b -P tools/renders/render_blender.py` (Blender path from the `BLENDER` env var). The output is a 1350×820 PNG in `godot/info/images/`, named like the article images so `info_sheets.gd` needs no change. Recipe keys are documented at the top of `render_blender.py`: `only`, `hide`, `focus`, `aim`/`zoom`, `explode` (`factor` or `gap` layers, `leaves`), `xray` (`xray_alpha`), `tint`, `sources`, `edges`, and `view` [azimuth, elevation], where azimuth 0 is the front (-Y, FreeCAD frame).
  - Blender's glTF importer converts the base colours to linear a second time, so the script undoes it before it classifies the CAD colours, the same way as `materials.gd`.
  - Black paint uses a low `Specular IOR Level` (0.08), and renders go on a light gradient background (transparent film, composited with numpy). Otherwise the soft area lights' reflection turns black parts grey.
  - `fcstd2glb.py --visible-only` reads plain part files: it skips hidden objects and the steps of visible PartDesign bodies.
  - `edges` draws the CAD face edges with Freestyle, like FreeCAD. They come from a second render where every part is a holdout, composited over the first: in the same pass, Eevee's blended translucent surfaces hide the lines.
  - A2plus labels can keep a suffix (`Box Lid Assembly_002` in the top assembly), and `--explode` paths must use it.
- `website/` is a static presentation page in French (`index.html`, `style.css`, no library). `enigma.js` is a JavaScript Enigma I (rotors I–V, reflectors B and C, plugboard, double stepping) for the in-page demo: test it with Node, `require("./website/enigma.js")`, against the Barbarossa strings of `test_enigma.gd`. `website/build.sh [--serve]` copies the README captures, 8 Blender renders (as JPEG) and `build/web` into `website/`. Those copies are git-ignored.
- `tools/preview/` is a small Godot project that renders a `.glb` to a PNG: `Godot --path tools/preview -- in.glb out.png`.

## Assembly architecture

The design is a hierarchy of A2plus assemblies:

1. `FreeCad Files/Assembly/Enigma Assembly.FCStd` is the top-level machine. `Enigma Assembly Flat.FCStd` is a variant of it.
2. It imports about 23 subassemblies from `FreeCad Files/Parts/<Subsystem>/Assembly/*.FCStd`.
3. Those import individual parts from `Parts/<Subsystem>/Parts/` and shared hardware from `Parts/Common Parts/` (screws, nuts, threaded inserts, spacers, bearings, pogo/contact pins, springs).

Subsystem folders: Base, Battery Box, Box, Case, Frame (rotor shaft, bearing plates, detent), Input Box, Keyboard Hex (hex-shaft keys plus key stop/guide), Lamp Board, Lid, Patch Panel, Power Switch, Reflector (programmable "D" style), Rocker, Rotors, Switch Board.

A2plus stores the links as **relative, Windows-style paths**, for example `.\..\Parts\Rotors\Assembly\Rotor 1 Assembly.FCStd`. As a result:
- Renaming or moving any file or folder breaks the parent assemblies. That includes existing typos that are part of the link paths: the folder `Parts/Base/Assemby` and the file `Frame Rolor Shaft.FCStd`. If you must rename something, also update the `sourceFile` of every assembly that links to it.
- Each imported part also keeps a cached copy of its shape (`PartShape*.brp`) inside the parent file. A parent shows stale geometry until someone updates its imports in FreeCAD.

## Duplicate rotor folders

`Parts/Rotors`, `Parts/Rotors - Copy` and `Parts/Rotors - Copy2` are near-duplicates. The top-level assembly links to **`Parts/Rotors`**. `Rotors - Copy2` is a superset that adds one screw part and a `Tool/` folder (jigs for sanding the output contact plate and cutting contacts). Before you edit rotor geometry, check which copy the assemblies you care about actually reference.

## Fabrication notes from the design write-up

- Rotors use two PCBs. The input board holds high-current pogo pins, wired to match the historical rotor wiring. Board-to-board pogo pins join it to the output board. The output contacts are 2.5 mm brass standoffs, sanded flush with the contact plate.
- Axles and the main rotor shaft are nesting brass tubes, soldered together with printed jigs (`Frame/Tools/Axle Soldering Support.FCStd`).
- The lamp board is a PCB with E10 sockets for E10 LED bulbs. Keyboard switches are micro switches with custom lever arms, driven by hex-stock key shafts. Key tops are printed in black resin, with the letters filled with Milliput.
- The case wrapper and lid are 2 mm (0.080") aluminium. The lid is formed around a buck.
- Lid hold-down catches are spring-loaded: two printed parts plus standard hardware, including an M2 shoulder screw with brass rod pressed in. The lid also has a printed light baffle plate. The detent for the power selector switch positions is the part the designer was least sure of.
- The battery box is meant for 18650 Li-ion cells, with charging and regulation circuits.
- The wooden box uses blind finger joints designed to be milled or routed from one side. The lid stay (two positions; the lower one probably shaded the lamps in bright light) and the front door guides are aluminium. The lid latch is a replica bought on eBay.
- Accessories: instruction sheet printed on water-slide decal paper and transferred to a styrene sheet; Enigma badge 3D-printed and filled with blue enamel; spare lamp holder 3D-printed.
