class_name Backup
extends RefCounted
## Backup and restore of everything saved on the device: progress, settings, language and music
## volumes. The backup is one encrypted .srpbk file (see build). Export asks the system where to save it; import asks
## which file to read.

const APP_ID := "superrazer-backup"
const VERSION := 1
const FILE_NAME := "superrazer-backup.srpbk"
const FILES: Array[String] = ["user://save.cfg", "user://reader.cfg", "user://lang.cfg", "user://music.cfg"]


const EXTENSION := "srpbk"
const MAGIC := "SRPBK1"
const SALT_SIZE := 16
const IV_SIZE := 16
const TAG_SIZE := 32
const ITERATIONS := 20000
## Built into the app. The game is open source, so this is not a secret: it stops casual edits and
## detects any change or damage, but it cannot stop someone who rebuilds the tool from the source.
const APP_KEY := "superrazer.angelonmx.backup.v1/7f3a9c51e2"


## The backup as an encrypted file: MAGIC, salt, IV, AES-256-CBC ciphertext, then an HMAC-SHA256 tag
## over everything before it (encrypt-then-MAC, so any change is detected before decrypting).
static func build() -> PackedByteArray:
	GameState.save_game()
	var files := {}
	for path in FILES:
		if FileAccess.file_exists(path):
			files[path.get_file()] = FileAccess.get_file_as_string(path)
	var plain := JSON.stringify({"app": APP_ID, "version": VERSION, "files": files}).to_utf8_buffer()
	return seal(plain)


static func seal(plain: PackedByteArray) -> PackedByteArray:
	var crypto := Crypto.new()
	var salt := crypto.generate_random_bytes(SALT_SIZE)
	var iv := crypto.generate_random_bytes(IV_SIZE)
	var keys := derive_keys(salt)
	var padded := plain.duplicate()
	var pad := 16 - padded.size() % 16
	for i in pad:
		padded.append(pad)
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT, keys["enc"], iv)
	var cipher := aes.update(padded)
	aes.finish()
	var out := MAGIC.to_utf8_buffer()
	out.append_array(salt)
	out.append_array(iv)
	out.append_array(cipher)
	out.append_array(crypto.hmac_digest(HashingContext.HASH_SHA256, keys["mac"], out))
	return out


## Returns the plain bytes, or an empty array when the file is damaged, edited or not a backup.
static func open(data: PackedByteArray) -> PackedByteArray:
	var head := MAGIC.length() + SALT_SIZE + IV_SIZE
	if data.size() < head + 16 + TAG_SIZE or (data.size() - head - TAG_SIZE) % 16 != 0:
		return PackedByteArray()
	if data.slice(0, MAGIC.length()).get_string_from_utf8() != MAGIC:
		return PackedByteArray()
	var body := data.slice(0, data.size() - TAG_SIZE)
	var tag := data.slice(data.size() - TAG_SIZE)
	var salt := data.slice(MAGIC.length(), MAGIC.length() + SALT_SIZE)
	var iv := data.slice(MAGIC.length() + SALT_SIZE, head)
	var keys := derive_keys(salt)
	var expected := Crypto.new().hmac_digest(HashingContext.HASH_SHA256, keys["mac"], body)
	var diff := 0
	for i in TAG_SIZE:
		diff |= int(expected[i]) ^ int(tag[i])
	if diff != 0:
		return PackedByteArray()
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_DECRYPT, keys["enc"], iv)
	var plain := aes.update(data.slice(head, data.size() - TAG_SIZE))
	aes.finish()
	var pad := int(plain[plain.size() - 1]) if plain.size() > 0 else 0
	if pad < 1 or pad > 16 or pad > plain.size():
		return PackedByteArray()
	return plain.slice(0, plain.size() - pad)


## PBKDF2-HMAC-SHA256 (one block) from the app key and the file's salt, split into an encryption
## key and a separate MAC key.
static func derive_keys(salt: PackedByteArray) -> Dictionary:
	var crypto := Crypto.new()
	var password := APP_KEY.to_utf8_buffer()
	var first := salt.duplicate()
	first.append_array(PackedByteArray([0, 0, 0, 1]))
	var u := crypto.hmac_digest(HashingContext.HASH_SHA256, password, first)
	var t := u.duplicate()
	for n in ITERATIONS - 1:
		u = crypto.hmac_digest(HashingContext.HASH_SHA256, password, u)
		for k in 32:
			t[k] = int(t[k]) ^ int(u[k])
	return {
		"enc": crypto.hmac_digest(HashingContext.HASH_SHA256, t, "enc".to_utf8_buffer()),
		"mac": crypto.hmac_digest(HashingContext.HASH_SHA256, t, "mac".to_utf8_buffer()),
	}


## Checks a backup file and returns its files {name: text}, or an empty dictionary if it is not a
## valid, untouched backup of this game.
static func parse(data: PackedByteArray) -> Dictionary:
	var plain := open(data)
	if plain.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(plain.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY or parsed.get("app", "") != APP_ID:
		return {}
	var files: Variant = parsed.get("files", {})
	if typeof(files) != TYPE_DICTIONARY:
		return {}
	var allowed := FILES.map(func(p: String) -> String: return p.get_file())
	var out := {}
	for name: String in files:
		if allowed.has(name) and typeof(files[name]) == TYPE_STRING:
			out[name] = files[name]
	return out


## Writes the files back and reloads every system that reads them. Returns false if nothing was restored.
static func restore(data: PackedByteArray) -> bool:
	var files := parse(data)
	if files.is_empty():
		return false
	for name: String in files:
		var file := FileAccess.open("user://" + name, FileAccess.WRITE)
		if file == null:
			return false
		file.store_string(files[name])
		file.close()
	GameState.load_game()
	ScreenReader.load_settings()
	ScreenReader.apply_audio()
	Loc.reread()
	ScreenMusic.reread()
	return true


static func write_to(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(build())
	file.close()
	return true


static func read_from(path: String) -> PackedByteArray:
	if not FileAccess.file_exists(path):
		return PackedByteArray()
	return FileAccess.get_file_as_bytes(path)
