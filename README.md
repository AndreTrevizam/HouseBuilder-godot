# Cantinho (Godot)

Um jogo tranquilo de montar e decorar um cômodo. É o port para Godot 4.8 do [HouseBuilder](https://github.com/AndreTrevizam/HouseBuilder), feito em React e Three.js.

A plataforma principal é o navegador. Também há exportação para Mac e Windows.

## Rodar

Abra a pasta na Godot 4.8 e aperte F5, ou:

```sh
godot --path .
```

## Por onde começar a ler

Siga esta ordem. Cada passo usa só o que os anteriores apresentaram.

1. **`furniture/item_data.gd`** e um arquivo de `furniture/items/`. Um item do catálogo é um `Resource`: dados que você edita no Inspetor, sem código.
2. **`room/placed_item.gd`** e **`room/room_layout.gd`**. O cômodo como dados puros: medidas, acabamentos e itens. Não há nada de tela aqui.
3. **`room/placement_rules.gd`** e **`room/room_edits.gd`**. O que pode ficar onde, e as mudanças possíveis. Devolvem o motivo da recusa, ou `""`.
4. **`room/room.gd`** (autoload `Room`). O cômodo aberto. Aplica mudanças, faz desfazer/refazer e avisa por sinais.
5. **`room/room_view.gd`**, **`room/wall_view.gd`** e **`furniture/furniture_view.gd`**. Escutam os sinais de `Room` e desenham.
6. **`builder/builder.gd`** (autoload `Builder`) e **`builder/build_pointer.gd`**. O que está na mão ou selecionado, e como mouse e toque viram ações.
7. **`main.tscn`** e **`main.gd`**. Juntam as partes e alternam entre montar e fotografar.

O caminho de uma ação é sempre o mesmo:

```
clique → BuildPointer → Builder → Room.edit(RoomEdits…) → sinal layout_changed → RoomView, painéis e Saves
```

### As outras pastas

| Pasta | O que tem |
| --- | --- |
| `cameras/` | Câmera de montar, câmera de dentro e por onde dá para andar |
| `environment/` | Céu, sol, nuvens, chuva, neve, raios e luminárias |
| `ui/` | Tema, painéis e barras |
| `photo/` | Filtros de foto |
| `audio/` | Sons do ambiente |
| `save/` | Arquivos salvos, preferências, exportar, importar e abas do navegador |

### Autoloads

`Settings` (preferências), `Room` (cômodo aberto), `Builder` (ação atual), `Saves` (arquivos) e `Sound` (áudio).

## Mudar coisas comuns

- **Novo móvel**: ponha o modelo em `furniture/models/`, duplique um `.tres` de `furniture/items/`, ajuste no Inspetor e adicione em `furniture/catalog.tres`.
- **Rádio**: abra `audio/sound.tscn` e coloque músicas em `Radio Tracks`. O botão da rádio aparece sozinho no painel Ambiente.
- **Cores do dia**: abra `environment/day_cycle.tres`. São gradientes e curvas de 24 horas.

## Testar

As regras que não dependem de tela têm testes:

```sh
godot --headless --path . res://tests/run_tests.tscn
```

O resto é testado jogando, com o [godot-pilot](../godot-pilot):

```sh
godot-pilot open project=. mode=browser
godot-pilot look
godot-pilot fuzz rules=playtests/fuzz.mjs minutes=5 mode=browser
```

O que o jogo faz, e como cada item foi conferido, está em [docs/inventario.md](docs/inventario.md).

## Exportar

```sh
mkdir -p export/web export/mac export/windows
godot --headless --path . --export-release Navegador export/web/index.html
godot --headless --path . --export-release Mac export/mac/Cantinho.zip
godot --headless --path . --export-release Windows export/windows/Cantinho.exe
```

O jogo no navegador não usa threads, então funciona em qualquer hospedagem de arquivos estáticos. Ative a compressão Brotli ou gzip no servidor: sem ela, o download passa de 8 MB para 34 MB.
