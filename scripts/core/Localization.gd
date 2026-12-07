class_name Localization
extends RefCounted
## Idiomas del juego.
##
## El texto fuente esta en espanol (el que se escribe en escenas y
## scripts). Cada idioma extra es un JSON en data/i18n/<codigo>.json con
## pares "texto en espanol": "traduccion". install() los registra en el
## TranslationServer: los Label y Button se traducen solos y el codigo
## usa tr() para los textos con formato.
##
## Lo que aun no este en el JSON se ve en espanol: anadir una cadena es
## anadir una linea al JSON, sin tocar codigo.

const I18N_DIR: String = "res://data/i18n/"
const SOURCE_LOCALE: String = "es"

static var _installed: bool = false


static func install() -> void:
	if _installed:
		return
	_installed = true
	TranslationServer.set_locale(SOURCE_LOCALE)
	for file: String in ResourceLoader.list_directory(I18N_DIR):
		if not file.ends_with(".json"):
			continue
		var locale := file.get_basename()
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(I18N_DIR + file))
		if not parsed is Dictionary:
			push_warning("Localization: %s no es un diccionario JSON." % file)
			continue
		var translation := Translation.new()
		translation.locale = locale
		var entries: Dictionary = parsed
		for source: String in entries:
			translation.add_message(source, str(entries[source]))
		TranslationServer.add_translation(translation)
