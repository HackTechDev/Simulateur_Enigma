# Préférences de l'application (Ctrl+P), à distinguer des réglages de la machine (F1) : son,
# affichage, qualité graphique, animations. Conservées dans user://preferences.cfg, à part de
# la session, pour que --fresh ne les efface pas.
#
# Les lancements de test, de capture ou de démonstration ne les lisent ni ne les écrivent.
class_name Preferences
extends RefCounted

signal changed()

## Fichier des préférences ; les tests en choisissent un autre.
static var path := "user://preferences.cfg"

const DEFAULTS := {
	"volume": 100,               # %
	"key_sounds": true,
	"rotor_sounds": true,
	"text_scale": 100,           # %
	"tape_contrast": false,
	"quality": "normale",
	"wire_time": "normal",
	"intro": "complete",
}
## Valeurs admises, dans l'ordre du menu : [valeur, libellé].
const CHOICES := {
	"text_scale": [[100, "Normale"], [115, "Grande"], [130, "Très grande"]],
	"quality": [["legere", "Légère (sans ombres, image allégée)"], ["normale", "Normale"],
		["elevee", "Élevée (ombres fines, contours lissés)"]],
	"wire_time": [["immediat", "Immédiate"], ["normal", "Normale (1,6 s)"], ["lent", "Lente (5 s)"]],
	"intro": [["complete", "Complète, câbles un par un"], ["rapide", "Rapide, câbles déjà branchés"],
		["aucune", "Aucune, coffret déjà ouvert"]],
}
const WIRE_TIMES := {"immediat": 0.0, "normal": 1.6, "lent": 5.0}

var values := DEFAULTS.duplicate()
var persist := false
var _main: Node


func _init(main: Node) -> void:
	_main = main


func set_value(key: String, value) -> void:
	if values[key] == value:
		return
	values[key] = value
	apply()
	save()
	changed.emit()


func reset() -> void:
	values = DEFAULTS.duplicate()
	apply()
	save()
	changed.emit()


func save() -> void:
	if not persist:
		return
	var cfg := ConfigFile.new()
	for key in values:
		cfg.set_value("preferences", key, values[key])
	cfg.save(path)


## Une valeur absente, d'un autre type ou hors des choix proposés garde son défaut.
func load_file() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	for key in DEFAULTS:
		var v = cfg.get_value("preferences", key, DEFAULTS[key])
		if typeof(v) != typeof(DEFAULTS[key]):
			continue
		if CHOICES.has(key) and not CHOICES[key].any(func(c): return c[0] == v):
			continue
		values[key] = clampi(v, 0, 100) if key == "volume" else v
	apply()
	changed.emit()


func apply() -> void:
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(values.volume / 100.0, 0.0001)))
	AudioServer.set_bus_mute(bus, values.volume == 0)
	_main.sfx.muted = _muted_sounds()
	_main.get_window().content_scale_factor = values.text_scale / 100.0
	_main.hud.set_tape_contrast(values.tape_contrast)
	_main.current_path.grow_time = WIRE_TIMES[values.wire_time]
	_apply_quality()


func _muted_sounds() -> Array[String]:
	var out: Array[String] = []
	if not values.key_sounds:
		out.append_array(["key_down", "key_up"])
	if not values.rotor_sounds:
		out.append_array(["rotor_step", "detent"])
	return out


func _apply_quality() -> void:
	var view: Viewport = _main.get_viewport()
	var light: bool = values.quality == "legere"
	var fine: bool = values.quality == "elevee"
	(_main.get_node("Sun") as DirectionalLight3D).shadow_enabled = not light
	view.scaling_3d_scale = 0.7 if light else 1.0
	view.msaa_3d = Viewport.MSAA_4X if fine else Viewport.MSAA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size(4096 if fine else 2048, true)
