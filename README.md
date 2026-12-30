# Projeto demonstrativo: sistema de DLCs

Implementa tudo o que o vídeo **"Como fazer DLCs para o seu jogo no Godot!"** propõe. É uma
**proposta de arquitetura**: a Godot só entrega o básico (exportar um pacote e montá-lo com
`ProjectSettings.load_resource_pack()`), o resto é nosso.

**Versão do Godot:** Godot 4.8

![Biblioteca de DLCs](docs/media/library.png)

## Capturas de tela

| Menu principal | Seleção de fases (Jogo base + DLCs) |
|---|---|
| ![Menu principal](docs/media/menu.png) | ![Seleção de fases](docs/media/levels.png) |

## O que tem aqui

Código, em inglês; textos da tela e o formato dos JSONs (`nome`, `versao`, `fases`...), em português.

| Caminho | O que é |
|---|---|
| [`addons/guara_dlc/`](addons/guara_dlc/) | **Plugin** com o sistema todo, separado por pasta (abaixo). [`plugin.gd`](addons/guara_dlc/plugin.gd) registra as settings `guara_dlc/*` e o autoload `DlcManager`. |
| [`addons/guara_dlc/core/`](addons/guara_dlc/core/) | Lógica: `dlc_manager.gd` (autoload: acha `.pck`, confere a assinatura, monta, valida o manifesto, baixa), `dlc_signature.gd` (SHA-256 + `Crypto.verify`), `dlc_config.gd` (lê as settings), `dlc_paths.gd` (nomes e caminhos fixos do contrato). |
| [`addons/guara_dlc/data/`](addons/guara_dlc/data/) | **Resources**: o schema do sistema, com campos tipados e comentados (`DlcManifest`, `DlcRecord`, `DlcLevel`, `DlcSetting`, `CommunityPackManifest` e `CommunityPackResult`). |
| [`addons/guara_dlc/community/`](addons/guara_dlc/community/) | `community_pack_reader.gd`: pacote de **dados** de jogador (`.zip`), com inspeção por `ZIPReader`, lista de permitidos, limites e leitura sem montar nada. |
| [`keys/public_key.pub`](keys/public_key.pub) | Chave pública (vai no jogo; é do projeto, não do plugin). A privada fica em `tools/private/` (fora do git, nunca entra no jogo). |
| [`dlc/ilha_de_gelo/`](dlc/ilha_de_gelo/) | DLC de exemplo ([`fase_01.tscn`](dlc/ilha_de_gelo/fase_01.tscn), [`fase_gelo.gd`](dlc/ilha_de_gelo/fase_gelo.gd), [`manifest.json`](dlc/ilha_de_gelo/manifest.json)), com um script que mora dentro do pacote. |
| [`dlc/ilha_do_futuro/`](dlc/ilha_do_futuro/) | DLC que exige o jogo 9.0.0 ([`manifest.json`](dlc/ilha_do_futuro/manifest.json)), para testar a recusa por versão. |
| [`levels/`](levels/) | [`level.tscn`](levels/level.tscn) (a fase genérica: fundo, título e botão já montados na cena) + [`level.gd`](levels/level.gd). [`base_level_01.tscn`](levels/base_level_01.tscn) e as fases dos DLCs são **cenas herdadas** dela, só mudam título e cor. |
| [`menu/`](menu/) | Menu principal ([`menu.tscn`](menu/menu.tscn), [`menu.gd`](menu/menu.gd)) — leva às 3 telas. |
| [`ui/`](ui/) | [`theme/brand.tres`](ui/theme/brand.tres) (Theme do canal) + [`theme/brand_tone.gd`](ui/theme/brand_tone.gd), [`screens/`](ui/screens/) ([`library.tscn`](ui/screens/library.tscn), [`community.tscn`](ui/screens/community.tscn), [`levels.tscn`](ui/screens/levels.tscn)), [`components/`](ui/components/), [`data/`](ui/data/) e [`fonts/`](ui/fonts/) (Bricolage Grotesque, Inter e JetBrains Mono, licença OFL). |
| [`tools/dlc.py`](tools/dlc.py) | `build` (chaves, presets, exportação e assinatura), `test` (build + pacotes maliciosos + teste) e `captures` (um PNG de cada tela em `build/captures/`, precisa de janela). |
| [`tests/`](tests/) | `self_test` (sem interface; sai com código 0 se tudo passou) e `captures`. |

## Configuração (Project Settings)

Com o plugin ativo, tudo fica em **Project Settings > guara_dlc** (ative "Configurações avançadas").
A versão do jogo vem da setting nativa `application/config/version`. O jogo exportado lê os
valores salvos no [`project.godot`](project.godot), com o padrão como reserva (`DlcConfig`).

| Setting | Padrão |
|---|---|
| `core/search_folders` | `["<exe>/dlc", "user://dlc"]` |
| `core/download_folder` | `user://dlc` |
| `core/public_key` | `res://keys/public_key.pub` |
| `core/base_levels` | `{"res://levels/base_level_01.tscn": "Floresta (jogo base)"}` |
| `core/id_regex` | `^[a-z0-9_]{3,32}$` |
| `core/allow_overwrite` | `false` |
| `core/require_signature` | `true` (só pode ser desligada rodando pelo editor) |
| `core/download_url` | `http://localhost:8000/` |
| `community/packs_folder` | `user://pacotes` |
| `community/allowed_extensions` | `["json", "png"]` |
| `community/max_files`, `max_zip_bytes`, `max_json_bytes`, `max_image_bytes`, `max_image_side`, `max_map_side` | 20, 5 MB, 64 KB, 512 KB, 128, 32 |

## Como usar

Precisa de Python 3, OpenSSL no PATH e a Godot **da mesma versão do projeto (4.8)**.

1. Clone o repositório:
   ```bash
   git clone https://github.com/GuaraProductions/dlcs-demonstracao.git
   ```
2. Para abrir direto no editor, importe [`project.godot`](project.godot) no **Godot 4.8** e pressione `F5`.
3. Para rodar o build completo com exportação, assinatura e testes:
   ```bash
   python tools/dlc.py test --godot "godot"
   ```

Isso exporta o jogo base **sem** a pasta `dlc/` (`build/jogo/jogo.pck`), exporta e assina
cada DLC (`build/dlc/<id>.pck` + `.sig`), monta pacotes bons e maliciosos e roda o
`self_test` em cima do jogo exportado. Para só gerar os pacotes: `python tools/dlc.py build ...`.

[`export_presets.cfg`](export_presets.cfg) está no projeto (um preset do jogo base + um por pasta de `dlc/`) e o script o
regenera a cada `build`. Uma pasta nova em `dlc/<id>/` com um `manifest.json` já vira um DLC no
próximo build. Os presets exportam só o `.pck` (`runnable=false`); o jogo base exclui `dlc/`, `mods/`,
`build/` e `tools/`.

### Mods de exemplo

[`mods/`](mods/) tem quatro pacotes de jogador prontos (`mapa_da_raposa` é o da apresentação). `python tools/dlc.py mods` compacta
cada um em `build/mods/<id>.zip`, e o `test` confere que o leitor aceita todos. Veja [`mods/README.md`](mods/README.md)
para o formato e como criar o seu.

### Telas

O `DlcManager` guarda em `records` (`DlcRecord`) o que aconteceu com cada pacote (os 4 passos: assinatura,
montagem, manifesto, fases). A tela **Biblioteca de DLCs** ([`ui/screens/library.tscn`](ui/screens/library.tscn)) mostra esses registros, a **Pacotes da
comunidade** ([`ui/screens/community.tscn`](ui/screens/community.tscn)) mostra a inspeção dos zips e a **Seleção de fases** ([`ui/screens/levels.tscn`](ui/screens/levels.tscn)) agrupa jogo base, DLCs
instalados e DLCs recusados (bloqueados). O botão "Baixar DLC de teste" usa a URL da variável
`GUARA_URL_DLC` (padrão `http://localhost:8000/`). Para ver as telas sem abrir o editor:
`python tools/dlc.py captures --godot <exe>`.

### Ver no jogo de verdade

1. Rode `build`.
2. Copie `build/dlc/*.pck` e `*.pck.sig` para a pasta `dlc/` ao lado do executável do jogo
   (ou para `user://dlc`) e abra o jogo exportado. O menu mostra os DLCs instalados e os recusados.
3. Zips de jogadores: coloque em `user://pacotes/` (ou aponte `GUARA_PACOTES_DIR`).
4. No editor, as pastas `dlc/<id>/` aparecem como instaladas direto do projeto (modo de
   desenvolvimento). Para testar o caminho real (pacote assinado), use o jogo exportado.
