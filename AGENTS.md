# Instruções para agentes

- Godot 4.8, GDScript com tipos. O dono do projeto está aprendendo Godot com este código: prefira o jeito mais simples e idiomático.
- Comentários só para o que não é óbvio. Classes têm uma descrição curta com `##`.
- Toda mudança no cômodo passa por `Room.edit` ou `Room.drag` com uma função de `RoomEdits`. As telas só escutam sinais.
- Teste jogando, com o godot-pilot. Testes de código só para regras sem tela, em `tests/`.
- Depois de mudar algo: rode `godot --headless --path . res://tests/run_tests.tscn` e jogue a parte que mudou, primeiro no navegador.
- O projeto não tem o piloto dentro dele: o godot-pilot trabalha em uma cópia.
