class_name DlcSignature
extends RefCounted
## Confere a assinatura RSA + SHA-256 de um .pck de DLC oficial.
## A chave privada nunca entra no projeto. Aqui só existe a chave pública.


static func is_trusted(pack_path: String, public_key_path: String) -> bool:
	var signature := FileAccess.get_file_as_bytes(DlcPaths.signature_path(pack_path))
	return not signature.is_empty() and is_valid(pack_path, signature, public_key_path)


static func is_valid(pack_path: String, signature: PackedByteArray, public_key_path: String) -> bool:
	var key := CryptoKey.new()
	if key.load(public_key_path, true) != OK:
		push_warning("Chave pública não encontrada em %s" % public_key_path)
		return false
	var digest := hash_file(pack_path)
	if digest.is_empty():
		return false
	return Crypto.new().verify(HashingContext.HASH_SHA256, digest, signature, key)


static func hash_file(path: String) -> PackedByteArray:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return PackedByteArray()
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	while file.get_position() < file.get_length():
		context.update(file.get_buffer(1024 * 1024))
	return context.finish()
