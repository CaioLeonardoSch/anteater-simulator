extends RefCounted
## Teste de peso (--peso): as contas dos montes (as malhas e o chão de cada
## formigueiro, uns 8 s com 132 deles) ficam guardadas prontas de uma abertura
## para a outra, como a seção 8.3 do docs/modo-cupinzeiro.md prevê ("guardar
## partes já prontas"). Só a primeira abertura faz as contas; as outras leem o
## arquivo, e sai o mesmo de antes. O arquivo fica numa pasta escondida do
## projeto (.godot, que o git ignora), nunca na pasta de dados do jogo, e
## qualquer mudança nos scripts, no chão ou nos formigueiros pede um novo. O
## jogo de sempre (sem --peso) não usa nada disso.

const DIR := "res://.godot/teste_de_peso"


## Deixa pronto o que prepare_build faria em cada formigueiro: do arquivo, se
## ele servir; senão, fazendo as contas e gravando o arquivo para a próxima vez.
static func prepare(nests: Array) -> void:
	var key := _key(nests)
	var path := DIR.path_join("montes_%s.bin" % key.left(16))
	var data = _read(path, key)
	if data is Array and data.size() == nests.size():
		for k in nests.size():
			nests[k].set_prepared(data[k])
		print("[peso] montes prontos lidos de %s" % path)
		return
	var out: Array = []
	for nest in nests:
		nest.prepare_build()
		out.append(nest.get_prepared())
	if _write(path, key, out):
		print("[peso] montes prontos gravados em %s" % path)


## Uma impressão digital de tudo o que entra nas contas: a versão do Godot,
## os scripts e, de cada formigueiro, o tamanho, as câmaras e o chão em volta.
static func _key(nests: Array) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(Engine.get_version_info().string.to_utf8_buffer())
	for f in _scripts("res://scripts"):
		ctx.update(f.to_utf8_buffer())
		var bytes := FileAccess.get_file_as_bytes(f)
		if not bytes.is_empty():
			ctx.update(bytes)
	for nest in nests:
		ctx.update(var_to_bytes(nest.prepare_inputs()))
	return ctx.finish().hex_encode()


static func _scripts(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	var files := DirAccess.get_files_at(dir)
	files.sort()
	for f in files:
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	var dirs := DirAccess.get_directories_at(dir)
	dirs.sort()
	for d in dirs:
		out.append_array(_scripts(dir.path_join(d)))
	return out


static func _read(path: String, key: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_pascal_string() != key:
		return null
	return f.get_var()


## Grava num arquivo à parte e só no fim troca o nome (um arquivo pela metade
## nunca é lido). Fica um arquivo só: o de outro mapa ou de outros scripts sai.
static func _write(path: String, key: String, data: Array) -> bool:
	DirAccess.make_dir_recursive_absolute(DIR)
	for old in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(old))
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_pascal_string(key)
	f.store_var(data)
	f.close()
	return DirAccess.rename_absolute(tmp, path) == OK
