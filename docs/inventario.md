# Inventário de comportamentos

O que o jogo original faz, e como cada item foi conferido nesta versão.

- **Jogado**: feito com o godot-pilot, usando mouse, teclado ou toque, e conferido na tela e no estado do jogo.
- **Fuzzing**: conferido por ações sorteadas (`playtests/fuzz.mjs`).
- **Teste**: conferido por um teste de regra em `tests/`.
- **Só código**: portado e revisado, mas não exercitado.

## Cômodo

| # | Comportamento | Conferido |
| --- | --- | --- |
| 1 | Aumentar e diminuir o cômodo pelas setas, de 0,5 em 0,5 m, entre 2 e 12 m | Jogado, Teste, Fuzzing |
| 2 | Parede não avança sobre móveis; o aviso explica | Teste, Fuzzing |
| 3 | Pintar uma parede ou todas, por dentro ou por fora | Jogado |
| 4 | Trocar piso e teto | Jogado, Teste |
| 5 | Altura do teto de 2,2 a 4,0 m; um arrasto é um passo do desfazer | Fuzzing |
| 6 | Paredes na frente da câmera aparecem cortadas | Jogado |

## Móveis

| # | Comportamento | Conferido |
| --- | --- | --- |
| 7 | Catálogo com 43 itens, por cômodo e por função | Jogado, Teste |
| 8 | Busca sem diferença de acento | Teste |
| 9 | Colocar com prévia; vermelha onde não cabe | Jogado, Fuzzing |
| 10 | Continuar colocando o mesmo item até o Esc | Jogado |
| 11 | Porta e janela abrem um buraco na parede, por onde entra luz | Jogado |
| 12 | Deslizar porta e janela na parede | Jogado |
| 13 | Empilhar objetos em móveis com tampo | Jogado, Teste, Fuzzing |
| 14 | Mover, girar, duplicar e apagar levam junto o que está em cima | Jogado, Teste, Fuzzing |
| 15 | Trocar cor | Jogado |
| 16 | Acender e apagar luz | Jogado |
| 17 | Ajuste fino pelo botão ou segurando Alt | Jogado |
| 18 | Desfazer e refazer; um arrasto é um passo | Jogado, Teste, Fuzzing |
| 19 | Atalhos: R, Shift+R, Delete, Ctrl/Cmd+D, Z, Shift+Z, Y e Esc | Jogados |
| 20 | Toda recusa mostra o motivo | Jogado, Fuzzing |

## Ambiente

| # | Comportamento | Conferido |
| --- | --- | --- |
| 21 | Hora do dia com céu, sol, lua e estrelas | Jogado, Teste; cores comparadas com o original |
| 22 | Seis climas, com nuvens, chuva, neve e neblina | Jogado |
| 23 | Raios e trovões na tempestade | Jogado |
| 24 | Chuva não cai dentro do cômodo | Jogado |
| 25 | Só as luminárias mais próximas iluminam; 8 acesas não estouram a imagem | Jogado |
| 26 | Sons de chuva, vento, grilos e passarinhos | Tocando no estado do jogo; ninguém ouviu |
| 27 | Volume e mudo (novo) | Jogado |
| 28 | Rádio aparece só quando há músicas | Jogado, com uma música de teste em uma cópia |
| 29 | Qualidade automática, baixa, média e alta | Troca jogada; queda automática só código |

## Foto

| # | Comportamento | Conferido |
| --- | --- | --- |
| 30 | Câmera de fora e de dentro | Jogado |
| 31 | Andar com WASD e setas, sem atravessar paredes nem móveis | Jogado, Fuzzing |
| 32 | Clique prende o mouse; Esc solta e, de novo, sai do modo foto | Jogado |
| 33 | Filtros Nenhum, Quente, Frio e Filme | Jogado |
| 34 | Hora e clima pela barra da foto | Jogado |
| 35 | Capturar, ver e baixar PNG sem a interface | Jogado no navegador; no Mac, a janela de salvar é só código |

## Cômodos salvos

| # | Comportamento | Conferido |
| --- | --- | --- |
| 36 | Salvamento automático; recarregar volta igual | Jogado, Fuzzing |
| 37 | Novo, abrir, renomear, duplicar e apagar com confirmação | Jogado |
| 38 | Exportar e importar; arquivo quebrado é recusado | Jogado, Teste |
| 39 | Duas abas abertas ficam iguais e avisam | Jogado |
| 40 | Aviso quando o navegador não deixa salvar | Jogado em uma cópia que finge não poder salvar |

## Tela pequena e toque

| # | Comportamento | Conferido |
| --- | --- | --- |
| 41 | Painel de baixo que recolhe; barra só com ícones | Jogado |
| 42 | Tocar para mirar e confirmar no botão | Jogado |
| 43 | Um dedo gira a câmera | Jogado |
| 44 | Dois dedos aproximam e deslocam | Jogado |
| 45 | Controle de toque para andar, e arrastar para olhar | Jogado |

## Abertura

| # | Comportamento | Conferido |
| --- | --- | --- |
| 46 | "Arrumando o cantinho…" enquanto carrega | Jogado, com rede lenta |

## Mudou de propósito

- Sem botões de redes sociais e sem Vercel Analytics.
- Cômodos salvos na versão web antiga não abrem aqui.
- Uma ação que não muda nada não cria um passo no desfazer.
- Com muitas luminárias acesas, elas dividem a força.
- O vidro das janelas é só transparente, sem refração.
- O aviso aparece em cima, para não cobrir a barra de ferramentas.
