extends RefCounted
## Grava arquivos sem arriscar o que já estava salvo. O texto novo vai para um
## arquivo ao lado (.tmp); só depois de conferido ele toma o lugar do principal,
## e o que estava lá vira a cópia (.bak). Se o jogo ou o PC cair no meio, o
## principal ou a cópia continua inteiro.
## `valid` recebe o texto e diz se ele serve (Callable -> bool).

const TMP := ".tmp"
const BAK := ".bak"
## Um arquivo estragado, sem cópia que sirva, é guardado com este nome antes de
## ser substituído (nunca é apagado sem o jogador pedir).
const BAD := ".estragado"


## Grava e devolve se deu certo. Se não deu, o que estava salvo continua lá.
static func write(path: String, text: String, valid: Callable) -> bool:
	var f := FileAccess.open(path + TMP, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	var err := f.get_error()
	f.close()
	if err != OK or FileAccess.get_file_as_string(path + TMP) != text:
		_remove(path + TMP)
		return false
	if FileAccess.file_exists(path):
		# Só um arquivo bom vira a cópia: um estragado apagaria a cópia boa.
		var old_ok: bool = valid.call(FileAccess.get_file_as_string(path))
		if _rename(path, path + (BAK if old_ok else BAD)) != OK:
			_remove(path + TMP)
			return false
	if _rename(path + TMP, path) != OK:
		return false
	return true


## O texto do arquivo ou, se ele falta ou está estragado, o da cópia. Vazio se
## nenhum dos dois serve.
static func read(path: String, valid: Callable) -> String:
	for p: String in [path, path + BAK]:
		if FileAccess.file_exists(p):
			var text := FileAccess.get_file_as_string(p)
			if valid.call(text):
				return text
	return ""


static func exists(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + BAK)


static func remove(path: String) -> void:
	for p: String in [path, path + BAK, path + TMP, path + BAD]:
		_remove(p)


static func _remove(p: String) -> void:
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


## No Windows não dá para renomear por cima de outro arquivo: tira ele antes.
static func _rename(from: String, to: String) -> Error:
	_remove(to)
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to))
