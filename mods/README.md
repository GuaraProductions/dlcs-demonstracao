# Mods de exemplo (pacotes de jogador)

Cada pasta aqui é o **código-fonte** de um pacote de jogador. Um pacote é um `.zip` só de
**dados**: o jogo nunca monta o zip nem executa nada dele, só lê o `manifest.json`, o mapa e o ícone.

| Pasta | O que mostra |
|---|---|
| `mapa_do_ze/` | O menor mapa possível (5×3). |
| `labirinto_simples/` | Um labirinto de verdade, com paredes e corredores. |
| `sala_em_cruz/` | Mapa sem paredes nas bordas, só nos cantos. |
| `mapa_da_raposa/` | O mod da apresentação: o chão desenha o rosto da raposa (15×11), o início é o nariz e o ícone é a raposa do canal. |

## Como criar o seu

1. Copie uma pasta e troque o nome para o `id` do seu mod (a-z, 0-9 e `_`, de 3 a 32 caracteres).
2. `manifest.json`:
   ```json
   {"id": "meu_mapa", "nome": "Meu Mapa", "autor": "Você", "mapa": "mapa.json", "icone": "icone.png"}
   ```
   `nome` e `autor` aceitam até 40 caracteres. `mapa` e `icone` são nomes de arquivos que precisam existir no zip.
3. `mapa.json`: `{"linhas": ["#####", "#.@.#", "#####"]}`, com `#` parede, `.` chão e `@` início (até 32×32).
4. `icone.png`: PNG de até 128 px de lado e 512 KB.
5. Compacte: `python tools/dlc.py mods` (não precisa da Godot) gera `build/mods/<id>.zip`.
6. Copie o zip para `user://pacotes/` e abra a tela **Pacotes da comunidade**.

Qualquer outro tipo de arquivo (`.gd`, `.tscn`, `.dll`...), caminho com `..` ou zip acima dos
limites é recusado. Os limites ficam em Project Settings > `guara_dlc/community`.
