# Repair notes — December 2026

## Implemented in this build

- Replaced the hardcoded `Vector2` interaction lookup with actual scene nodes in the `bedroom_interactable` group.
- Added visible temporary bed, computer/desk, and bottom-door placeholders. Replace `World/Rooms/bedroom_interactable.gd` drawings with sprites when final art is available.
- Moved the player start point near the bottom doorway and enabled Y sorting for room props.
- Removed the unused `OpenButton` and `SkillsMenu` instances from the player scene.
- Kept E as the world-interaction key; Enter is no longer consumed by the player and can activate focused UI buttons.
- Added class schedule configuration during new-game setup: 2 two-hour sessions and 1 one-hour session per subject, weekdays, 08:00–17:00 start times, with overlap validation.
- Door interaction now only offers a scheduled class/quiz/exam exactly 30 in-game minutes before its configured start. The always-available Eat action remains.
- Added quiz knowledge points, corrected study/assignment knowledge and mood calculations, class mood costs, the documented quiz/midterm/final grade curve, and retake prevention.
- Added assignment tasks released every two weeks and due the following week; late completions receive the 30-point penalty. Assignment sessions require at least one hour.
- Added daily limits from the specification: gaming 3/day, eating 5/day, sleeping once/day; counters reset at midnight. Bed warns when sleep overlaps a scheduled session.
- Added real-time study, assignment, and gaming timers with pause, stop confirmation, and in-game time advancement after completion/stop. Save is offered before starting a computer session and the player cannot open the status/save UI during a running session.
- Pauses the in-game clock while interaction/status menus and real-time sessions are active.
- Removed activity-change autosaving; saving is now player-triggered. Load opens the three-slot selector.
- Added a semester-ending reveal panel with IPK and ending tier.
- Consolidated player name/university/major storage into `GameManager`; `Global.gd` now stores only display ratio.
- Routed gameplay music through the `Music` bus, removed debug prints, and prevented repeated room loads from restarting the same track.
- Fixed the duplicate `[autoload]` section in `project.godot`.

## Known remaining work / not yet verified

- The room prop coordinates are provisional. Open the project in Godot and visually confirm the placeholders are inside the room and aligned with the intended bed/desk/bottom doorway; adjust the three node positions in `World/Main/Main.tscn` if needed.
- Study/assignment/gaming timers currently have duration selection and pause/stop, but do not yet provide configurable break intervals.
- Study and assignment sessions do not yet switch to a dedicated first-person computer-screen scene.
- The Computer menu does not yet support the special `Other` subject option (including evenly distributed KP and random assignment completion).
- Status/progress information is combined in one panel rather than separate tabs, and the calendar is currently a text schedule/deadline view rather than a visual calendar.
- The in-game Options scene is accessible from Status and returns to gameplay, but the complete tabbed Status/Progress/Options redesign is not finished.
- Weekend-before-exam warnings and a dedicated save-slot picker on the Save action remain to be added.
- Godot is not installed in this environment, so I could not run the project or validate GDScript with the Godot parser. Please open the project in Godot 4.7 and check the Output panel before treating this build as final.
