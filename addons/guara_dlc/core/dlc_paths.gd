class_name DlcPaths
extends RefCounted
## Nomes e caminhos fixos do contrato entre o jogo base e os DLCs. Nada aqui é configurável:
## mudar qualquer valor muda o formato dos pacotes já publicados.

## Raiz onde cada DLC guarda seus arquivos: res://dlc/<id>/
const CONTRACT_ROOT := "res://dlc"
const MANIFEST_FILE := "manifest.json"
const PACK_EXTENSION := "pck"
## A assinatura fica ao lado do pacote: ilha_de_gelo.pck.sig
const SIGNATURE_SUFFIX := ".sig"
## Em "core/search_folders", este texto vira a pasta do executável.
const EXE_FOLDER_TOKEN := "<exe>"

## Variáveis de ambiente usadas só por testes e ferramentas (nunca configuração do jogo).
const ENV_EXTRA_DLC_FOLDER := "GUARA_DLC_DIR"
const ENV_COMMUNITY_FOLDER := "GUARA_PACOTES_DIR"
const ENV_DOWNLOAD_URL := "GUARA_URL_DLC"
const ENV_CAPTURES_FOLDER := "GUARA_CAPTURAS"


static func dlc_folder(id: String) -> String:
	return CONTRACT_ROOT.path_join(id)


static func manifest_path(id: String) -> String:
	return dlc_folder(id).path_join(MANIFEST_FILE)


## Toda fase do DLC precisa começar com este prefixo.
static func level_prefix(id: String) -> String:
	return dlc_folder(id) + "/"


static func signature_path(pack_path: String) -> String:
	return pack_path + SIGNATURE_SUFFIX
