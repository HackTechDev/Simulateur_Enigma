# Réglages et ruban conservés d'un lancement à l'autre, dans user://session.cfg
# (sous Linux : ~/.local/share/godot/app_userdata/<projet>/ ; dans le navigateur, IndexedDB).
#
# Contenu : la ligne de réglages de SettingsCode (positions courantes comprises), le ruban
# tapé et chiffré, la position de la manette d'alimentation, l'état du son et la progression
# dans le didacticiel. main.gd
# enregistre après chaque changement (au plus une fois par seconde) et à la fermeture.
class_name SessionStore
extends RefCounted

## Fichier de session ; les tests en choisissent un autre.
static var path := "user://session.cfg"
const TAPE_MAX := 5000   # lettres gardées au plus


static func save_to(file: String, data: Dictionary) -> Error:
	var cfg := ConfigFile.new()
	for key in data:
		var value = data[key]
		if value is String and key.begins_with("tape_"):
			value = value.right(TAPE_MAX)
		cfg.set_value("session", key, value)
	return cfg.save(file)


## Dictionnaire vide si rien n'a été enregistré ou si le fichier est illisible.
static func load_from(file: String) -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(file) != OK or not cfg.has_section("session"):
		return {}
	var data := {}
	for key in cfg.get_section_keys("session"):
		data[key] = cfg.get_value("session", key)
	return data
