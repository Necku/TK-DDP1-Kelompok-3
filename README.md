# TK DDP1 Kelompok 3 - Pacil Life Simulator

## Startup flow
1. Main Menu → Start.
2. Choose one of three save slots. Each slot has separate save data; choose **New Game** to overwrite that slot or **Load** to continue it.
3. Create a character by entering a name. The screen reuses the character scene and sprite frames already in the project; choose Alex, Adam, Amelia, or Bob and enter a character name.
4. Enter exactly four subjects.
5. Select **Start the day** to enter the bedroom/gameplay scene.

## Controls
- WASD / arrow keys: move.
- E or Enter: open/close the interaction menu.
- Esc: open/close the status panel.

## Save files
Save slots are stored separately in `user://pacil_slot_1.json`, `user://pacil_slot_2.json`, and `user://pacil_slot_3.json`. The active slot is autosaved when the game state changes and can also be saved manually from the gameplay UI.

## Editing
- Semester, mood, knowledge, grades, and time rules: `GameManager.gd`.
- Save slot selection: `LoadGame/load_game.gd`.
- Character and subject setup flow: `Setup/setup_flow.gd`.
- Gameplay HUD and interaction actions: `World/Main/main.gd`.
- Player movement and E/Enter input: `Characters/Main character/char.gd`.

The implementation reuses the project's existing character scene, sprite frames, font, and UI panel texture. It does not add external art assets.
