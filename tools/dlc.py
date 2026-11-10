#!/usr/bin/env python3
"""Ferramentas do sistema de DLCs do projeto demonstrativo.

  python tools/dlc.py build    --godot <caminho do executável da Godot>
  python tools/dlc.py test     --godot <caminho do executável da Godot>
  python tools/dlc.py captures --godot <caminho do executável da Godot>
  python tools/dlc.py mods

build     gera o par de chaves (só na primeira vez), exporta o jogo base e cada pasta de
          dlc/<id>/ em build/, e assina cada .pck com a chave privada.
test      roda o build, monta pacotes de teste (bons e maliciosos) e executa
          tests/self_test.tscn com o jogo base exportado (sem a pasta dlc).
captures  igual ao test, mas tira um PNG de cada tela em build/captures/ (precisa de janela).
mods      compacta cada pasta de mods/<id>/ (exemplos de pacotes de jogador) em build/mods/<id>.zip.
          Não precisa da Godot. Copie o .zip para user://pacotes/ para o jogo ler.

Pré-requisitos: Python 3, OpenSSL no PATH e a Godot 4.x (a mesma versão do projeto).
A chave privada fica em tools/private/ (fora do git) e NUNCA entra no jogo.
"""
import argparse
import json
import os
import shutil
import struct
import subprocess
import sys
import zipfile
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUILD = ROOT / "build"
MODS = ROOT / "mods"
MODS_BUILD = BUILD / "mods"
PRIVATE_KEY = ROOT / "tools" / "private" / "chave_privada.pem"
PUBLIC_KEY = ROOT / "keys" / "public_key.pub"

BASE_PRESET = "Jogo base"
BASE_PACK = BUILD / "jogo" / "jogo.pck"
DLC_PACKS = BUILD / "dlc"
TEST_DLC_FOLDER = BUILD / "teste_dlc"
TEST_PACKS_FOLDER = BUILD / "teste_pacotes"
CAPTURES_FOLDER = BUILD / "captures"
SELF_TEST_SCENE = "res://tests/self_test.tscn"
CAPTURES_SCENE = "res://tests/captures.tscn"
CAPTURES_RESOLUTION = "1280x720"

# Variáveis de ambiente lidas pelo jogo (veja DlcPaths em addons/guara_dlc/core/dlc_paths.gd).
ENV_DLC_FOLDER = "GUARA_DLC_DIR"
ENV_COMMUNITY_FOLDER = "GUARA_PACOTES_DIR"
ENV_CAPTURES_FOLDER = "GUARA_CAPTURAS"

# Filtros de exportação do jogo base: sai SEM nenhum DLC e sem a parte de editor do plugin.
BASE_EXCLUDE_FILTER = "dlc/*, mods/*, build/*, tools/*, addons/guara_dlc/plugin.*"
BASE_INCLUDE_FILTER = "*.pub"  # a chave pública não é recurso, então precisa de filtro

GOOD_MAP = '{"linhas": ["#####", "#.@.#", "#####"]}'
FAKE_PNG_SIZE = 5000  # o cabeçalho declara 5000x5000 sem ter os pixels


def run(*args, **kwargs):
    print("$", " ".join(str(a) for a in args))
    return subprocess.run([str(a) for a in args], check=kwargs.pop("check", True), **kwargs)


def ensure_keys():
    if PRIVATE_KEY.exists() and PUBLIC_KEY.exists():
        return
    PRIVATE_KEY.parent.mkdir(parents=True, exist_ok=True)
    PUBLIC_KEY.parent.mkdir(parents=True, exist_ok=True)
    run("openssl", "genrsa", "-out", PRIVATE_KEY, "2048")
    run("openssl", "rsa", "-in", PRIVATE_KEY, "-pubout", "-out", PUBLIC_KEY)


def dlc_ids():
    return sorted(p.name for p in (ROOT / "dlc").iterdir() if (p / "manifest.json").exists())


def preset(index, name, output_path, export_filter, files="", include="", exclude=""):
    return f"""[preset.{index}]

name="{name}"
platform="Windows Desktop"
runnable=false
advanced_options=false
dedicated_server=false
custom_features=""
export_filter="{export_filter}"
export_files=PackedStringArray({files})
include_filter="{include}"
exclude_filter="{exclude}"
export_path="{output_path}"
patches=PackedStringArray()
encryption_include_filters=""
encryption_exclude_filters=""
seed=0
encrypt_pck=false
encrypt_directory=false
script_export_mode=2

[preset.{index}.options]

custom_template/debug=""
custom_template/release=""
binary_format/architecture="x86_64"
binary_format/embed_pck=false

"""


def write_export_presets():
    """Um preset para o jogo base e um por pasta dlc/<id>/ (gerados, não escritos à mão)."""
    text = preset(
        0, BASE_PRESET, "build/jogo/jogo.exe", "all_resources",
        include=BASE_INCLUDE_FILTER, exclude=BASE_EXCLUDE_FILTER,
    )
    for index, dlc_id in enumerate(dlc_ids(), start=1):
        scenes = sorted((ROOT / "dlc" / dlc_id).glob("*.tscn"))
        files = ", ".join(f'"res://dlc/{dlc_id}/{scene.name}"' for scene in scenes)
        text += preset(
            index, f"DLC {dlc_id}", f"build/dlc/{dlc_id}.pck", "resources",
            files=files,
            include=f"dlc/{dlc_id}/*",  # garante o manifest.json (não é recurso)
        )
    (ROOT / "export_presets.cfg").write_text(text, encoding="utf-8", newline="\n")


def export_pack(godot, preset_name, output):
    output.parent.mkdir(parents=True, exist_ok=True)
    run(godot, "--headless", "--path", ROOT, "--export-pack", preset_name, output)
    if not output.exists():
        sys.exit(f"A Godot não gerou {output}")


def sign(pack):
    run("openssl", "dgst", "-sha256", "-sign", PRIVATE_KEY, "-out", str(pack) + ".sig", pack)


def build(godot):
    ensure_keys()
    write_export_presets()
    # A chave pública acabou de ser criada? Importa o arquivo novo antes de exportar.
    run(godot, "--headless", "--path", ROOT, "--import", check=False)
    export_pack(godot, BASE_PRESET, BASE_PACK)
    for dlc_id in dlc_ids():
        pack = DLC_PACKS / f"{dlc_id}.pck"
        export_pack(godot, f"DLC {dlc_id}", pack)
        sign(pack)
    print("\nPronto. Pacotes em", BUILD)


def make_png(width, height, rgb=(200, 60, 60), fake_header=False):
    def chunk(kind, data):
        body = struct.pack(">I", len(data)) + kind + data
        return body + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)

    if fake_header:  # só o cabeçalho importa
        width, height, rows = FAKE_PNG_SIZE, FAKE_PNG_SIZE, b""
    else:
        rows = b"".join(b"\x00" + bytes(rgb) * width for _ in range(height))
    header = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(rows)) + chunk(b"IEND", b"")


def community_manifest(pack_id="mapa_do_ze", **extra):
    data = {"id": pack_id, "nome": "Mapa do Zé", "autor": "Zé", "mapa": "mapa.json", "icone": "icone.png"}
    data.update(extra)
    return json.dumps(data)


def write_zip(path, files):
    with zipfile.ZipFile(path, "w") as archive:
        for name, content in files.items():
            info = zipfile.ZipInfo("x")
            info.filename = name  # evita que o Python normalize "\\" e ".." no Windows
            archive.writestr(info, content)


def build_test_packs():
    for folder in (TEST_DLC_FOLDER, TEST_PACKS_FOLDER):
        shutil.rmtree(folder, ignore_errors=True)
        folder.mkdir(parents=True)

    # DLCs oficiais: bom, "do futuro", adulterado e sem assinatura.
    for dlc_id in ("ilha_de_gelo", "ilha_do_futuro"):
        shutil.copy(DLC_PACKS / f"{dlc_id}.pck", TEST_DLC_FOLDER)
        shutil.copy(DLC_PACKS / f"{dlc_id}.pck.sig", TEST_DLC_FOLDER)
    data = bytearray((DLC_PACKS / "ilha_de_gelo.pck").read_bytes())
    data[len(data) // 2] ^= 0xFF  # troca um byte: a assinatura antiga não vale mais
    (TEST_DLC_FOLDER / "gelo_adulterado.pck").write_bytes(data)
    shutil.copy(DLC_PACKS / "ilha_de_gelo.pck.sig", TEST_DLC_FOLDER / "gelo_adulterado.pck.sig")
    shutil.copy(DLC_PACKS / "ilha_de_gelo.pck", TEST_DLC_FOLDER / "sem_assinatura.pck")

    # Pacotes de jogadores.
    good = {"manifest.json": community_manifest(), "mapa.json": GOOD_MAP, "icone.png": make_png(16, 16)}
    write_zip(TEST_PACKS_FOLDER / "bom.zip", good)
    write_zip(TEST_PACKS_FOLDER / "com_script.zip", {**good, "ataque.gd": "extends Node\nfunc _init():\n\tOS.execute('calc', [])"})
    write_zip(TEST_PACKS_FOLDER / "caminho_suspeito.zip", {**good, "../fora.png": make_png(16, 16)})
    write_zip(TEST_PACKS_FOLDER / "barra_invertida.zip", {**good, "..\\fora.png": make_png(16, 16)})
    write_zip(TEST_PACKS_FOLDER / "imagem_enorme.zip", {**good, "icone.png": make_png(0, 0, fake_header=True)})
    write_zip(TEST_PACKS_FOLDER / "id_invalido.zip", {**good, "manifest.json": community_manifest(pack_id="../Hack")})
    write_zip(TEST_PACKS_FOLDER / "mapa_invalido.zip", {**good, "mapa.json": '{"linhas": ["#X#"]}'})
    write_zip(TEST_PACKS_FOLDER / "sem_manifesto.zip", {"mapa.json": GOOD_MAP})
    (TEST_PACKS_FOLDER / "nao_e_zip.zip").write_bytes(b"isto nao e um zip")

    # Os mods de exemplo (pasta mods/) também precisam passar pelo leitor.
    pack_mods(TEST_PACKS_FOLDER)


def pack_mods(output_folder):
    """Cada pasta de mods/<id>/ vira <id>.zip (só os arquivos dela, na raiz do zip)."""
    output_folder.mkdir(parents=True, exist_ok=True)
    ids = sorted(p.name for p in MODS.iterdir() if (p / "manifest.json").exists())
    for mod_id in ids:
        files = {f.name: f.read_bytes() for f in sorted((MODS / mod_id).iterdir()) if f.is_file()}
        write_zip(output_folder / f"{mod_id}.zip", files)
    return ids


def mods(_godot=None):
    for mod_id in pack_mods(MODS_BUILD):
        print("mod:", MODS_BUILD / f"{mod_id}.zip")


def test_environment(**extra):
    return dict(os.environ, **{ENV_DLC_FOLDER: str(TEST_DLC_FOLDER), ENV_COMMUNITY_FOLDER: str(TEST_PACKS_FOLDER)}, **extra)


def captures(godot):
    """Uma captura PNG de cada tela, com o jogo base exportado + os pacotes de teste (precisa de janela)."""
    build(godot)
    build_test_packs()
    env = test_environment(**{ENV_CAPTURES_FOLDER: str(CAPTURES_FOLDER)})
    run(godot, "--main-pack", BASE_PACK, "--resolution", CAPTURES_RESOLUTION, CAPTURES_SCENE, env=env)
    print("Capturas em", CAPTURES_FOLDER)


def test(godot):
    build(godot)
    build_test_packs()
    result = run(godot, "--headless", "--main-pack", BASE_PACK, SELF_TEST_SCENE, env=test_environment(), check=False)
    sys.exit(result.returncode)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("command", choices=["build", "test", "captures", "mods"])
    parser.add_argument("--godot", default=os.environ.get("GODOT"), help="executável da Godot (ou variável GODOT)")
    args = parser.parse_args()
    if args.command == "mods":
        mods()
        sys.exit(0)
    if not args.godot:
        sys.exit("Informe --godot <executável> ou defina a variável GODOT.")
    {"build": build, "test": test, "captures": captures}[args.command](args.godot)
