# TK DDP1 — Pacil

A top-down semester simulator built in Godot 4.7 (GL Compatibility). You play a student living in one bedroom for a 16-week semester: attend classes, study, do assignments, take quizzes and exams, and keep your mood up. At the end your IPK decides the ending.

## Running the project
1. Open `project.godot` in Godot 4.7.
2. Press Play (main scene: `Start/main_menu.tscn`).
3. Display is 1280x720 (16:9), stretched with `canvas_items` / `keep` aspect. The in-game Options page offers 1280x720, 1600x900 and 1920x1080.

## Controls
| Key | Action |
|---|---|
| WASD / arrow keys | Move |
| E | Interact with the nearest object (a "Press E to interact" prompt appears over it) |
| Arrow keys, then E or Enter | Move focus / activate the focused button, dropdown or dropdown item inside any menu |
| Esc (or right mouse button) | Open/close the Student menu; closes an open interaction menu |
| 3 | Developer menu (see below) |

Menus are fully usable from the keyboard. While any menu, session or event panel is open the in-game clock is paused and the player cannot move.

## Game flow
1. **Main menu** — Start, Options, Exit.
2. **Save slots** — three independent slots (`user://pacil_slot_1.json` ... `_3.json`). Each slot can be **Loaded**, started as a **New Game** (overwrites the slot) or **Deleted** (with confirmation).
3. **Character creation** — pick Alex, Adam, Amelia or Bob and enter a name.
4. **Subjects** — enter exactly four subjects.
5. **Class schedule** — for each subject set two 2-hour classes and one 1-hour class on weekdays, start times 08:00-17:00. Setup rejects overlapping classes, and also 1-hour classes less than 2 hours apart on the same day (they become 2-hour exams in weeks 8 and 16).
6. **Start the day** — the game begins Monday of week 1 at 07:00 in the bedroom.
7. **Semester** — 16 weeks, 7 days per week, 1 real second = 1 in-game minute. Weekends have no classes.
8. **Ending** — when week 16 ends the ending panel shows your final IPK and the ending tier, then returns to the main menu.

## The bedroom
- **Bed** — sleep (+50 mood, 6 hours). Once per day; the menu warns if sleeping would overlap a scheduled class or exam.
- **Computer** (the desk) — three sections:
  - **Study**: choose subject and duration (10 min, 30 min, 1 h, 2 h).
  - **Assignment**: choose a subject that has an unfinished assignment and a duration (1 h or 2 h; at least 1 hour is required). If nothing is available the menu says there are currently no assignments and when the next ones are released.
  - **Gaming**: its own duration picker. +35 mood, up to 3 times per day.
  - "Save before session" is offered at the top of the menu.
- **Door** — check in to a scheduled class, quiz, midterm or final (available from 30 in-game minutes before it starts until its start time), or **Go eat** (+20 mood, 30 minutes, up to 5 times per day; the menu shows how many are left).
- Daily counters (eating, gaming, sleeping) reset at midnight.

## Timed sessions
Study, assignment and gaming run on a real-time timer with **Pause** and **Stop** (stop asks for confirmation). Time passes in-game when the session ends or is stopped. The status menu cannot be opened during a session.

## Academic rules
- **Classes**: 2-hour class +90 KP, 1-hour class +40 KP; mood cost 20 per class hour.
- **Study**: 10 min +10 KP, 11-59 min +20 KP, 1 h or more +30 KP per full hour. Needs mood of at least 30. Mood cost 15 per full hour + 10.
- **Assignments**: released at the start of every odd week (1-15), due the following week. Grade 100, or 70 if completed late. +30 KP, needs mood of at least 30.
- **Quizzes**: weeks 2, 4, 6, 10, 12, 14 (the 1-hour session of each subject). +40 KP, mood -40. Grade comes from KP against that week's target (154, 488, 858, 1443, 1892, 2376). One attempt per subject per quiz week.
- **Midterm**: week 8, **Final**: week 16 (the 1-hour session becomes a 2-hour exam; regular 2-hour classes do not run that week). Targets 1386 and 2772 KP, mood -50.
- **Grade curve**: under 30% of the target = 0; up to 100% maps to 0-90; above 100% rises toward 100.
- **Mood**: below 30 reduces KP gains; at 0 no KP is gained.
- **Subject grade** = assignment 10% + quiz 20% + midterm 30% + final 40%. IPK is the average grade points over the four subjects (>=85 is 4.0, down to 0.0 below 40).
- **Endings**: IPK >= 3.6 best, >= 3.0 great, >= 2.0 mid, otherwise worst.

## HUD and menus
- **Top-left**: "Week N / 16 • Day • HH:MM" and a mood bar (red fill on grey).
- **Bottom bar**: last activity message (hidden when empty).
- **Student menu** (Esc), with four tabs:
  - **Status** — profile, mood, knowledge points, class schedule, upcoming academic events.
  - **Progress** — IPK estimate, per-subject grades, grade history, assignment tracker (shows "no assignments" when none are open), study time.
  - **Calendar** — week-by-week view (Mon-Sun) with classes, quizzes, midterm/final replacements and assignment due markers, plus previous/next week navigation.
  - **Options** — master and music volume, display size, Save, Load (opens the slot picker), Save & leave.
- **Notifications**: a once-per-week pause event on Monday before quiz weeks, the midterm week and the final week (press E to continue), and Friday/weekend reminders.
- **Lighting**: the world is tinted by time of day — full brightness from about 06:30 to 18:00, sunset from 19:00, dim blue night 21:00-05:00, dawn 05:00-06:30. A warm room lamp and a faint monitor glow appear at night.

## Saving
Saving is manual (Options > Save, "Save before session" at the computer, or Save & leave). Each slot stores character, subjects, schedule, grades, assignments, mood, time and daily counters.

## Developer menu
Press **3** while playing (not while another menu is open). It pauses the game and lets you edit:
- Knowledge points, and assignment / quiz / midterm / final grades for each subject (grades 0-100)
- Week (1-16), day of week, hour, and mood (0-100)

Buttons: **Apply**, **Apply & close**, **Show ending** (applies the values, then jumps straight to the semester-end screen), **Close** (3 or Esc also close it). Jumping forward in weeks creates any assignments that would have been released on the way. To disable the menu for a release build set `DEV_MENU_ENABLED := false` at the top of `World/Main/main.gd`.

## Project layout
- `GameManager.gd` — game state, balance numbers, grading, schedule, saving/loading.
- `World/Main/main.gd` + `Main.tscn` — gameplay HUD, interactions, menus, calendar, lighting, dev menu.
- `World/Rooms/test_room.gd` + `test room.tscn` — bedroom tiles, furniture collision, wall door removal.
- `World/Rooms/bedroom_interactable.gd` — bed / computer / door interaction points.
- `Characters/Main character/` — player scene, movement, camera.
- `Setup/setup_flow.gd` — character, subjects and schedule setup.
- `LoadGame/`, `Start/`, `OptionsMenu/` — save-slot picker, main menu, standalone options screen.
- `Characters/Main character/Alex.tres` — shared player sprite frames (the setup flow re-points them to the chosen character sheet).

## Known limitations
- Furniture is always drawn behind the player; true front/behind occlusion needs the decor layer split and y-sort origins set in the editor.
- The bed and door are placeholder drawings (no art in the tileset); the computer reuses the desk.
- Study/assignment sessions do not switch to a first-person computer screen, and there is no "Other" subject option.
