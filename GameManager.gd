extends Node
## Central game state. Balance values are kept here so they are easy to edit.

signal state_changed
signal semester_finished

const SAVE_PATH := "user://pacil_save.json" # Legacy single-slot path.
const REAL_SECONDS_PER_GAME_MINUTE := 1.0
const CHECK_IN_MINUTES := 30
const MAX_EATS_PER_DAY := 5
const MAX_GAMES_PER_DAY := 3
const SEMESTER_WEEKS := 16
const SUBJECT_COUNT := 4

var selected_slot := 1
var return_to_gameplay := false
var character_name := "Player"
var character_style := "Alex"
var university := ""
var major := ""
var subjects: Array[String] = ["Subject 1", "Subject 2", "Subject 3", "Subject 4"]
var knowledge: Array[int] = [0, 0, 0, 0]
var assignment_grades: Array[float] = [0, 0, 0, 0]
var quiz_grades: Array[float] = [0, 0, 0, 0]
var midterm_grades: Array[float] = [0, 0, 0, 0]
var final_grades: Array[float] = [0, 0, 0, 0]
var assignment_done: Array[bool] = [false, false, false, false]
var week := 1
var day := 1 # Monday = 1
var minute_of_day := 7 * 60
var mood := 100
var self_study_minutes := 0
var total_assignments := 0
var semester_done := false
var activity_message := "Welcome! Your semester starts on Monday at 07:00."

var _time_accumulator := 0.0
var clock_enabled := false
var clock_paused := false
var gaming_uses_today := 0
var eating_uses_today := 0
var slept_today := false
var quiz_attempt_week: Array[int] = [-1, -1, -1, -1]
var midterm_taken: Array[bool] = [false, false, false, false]
var final_taken: Array[bool] = [false, false, false, false]
var assignment_due_week: Array[int] = [2, 2, 2, 2]
var grade_history: Array[Dictionary] = []
var assignment_tasks: Array[Dictionary] = []
var class_schedule: Array[Dictionary] = []

func _ready() -> void:
	# Let E activate the focused UI control (same as Enter) so menus can be
	# driven entirely from the keyboard.
	var accept_key := InputEventKey.new()
	accept_key.physical_keycode = KEY_E
	if not InputMap.action_has_event("ui_accept", accept_key):
		InputMap.action_add_event("ui_accept", accept_key)

func _process(delta: float) -> void:
	if semester_done or not clock_enabled or clock_paused:
		return
	_time_accumulator += delta
	var elapsed := int(_time_accumulator / REAL_SECONDS_PER_GAME_MINUTE)
	if elapsed > 0:
		_time_accumulator -= elapsed * REAL_SECONDS_PER_GAME_MINUTE
		advance_minutes(elapsed)

func advance_minutes(amount: int) -> void:
	if amount <= 0 or semester_done:
		return
	var old_week := week
	minute_of_day += amount
	while minute_of_day >= 1440:
		minute_of_day -= 1440
		day += 1
		_reset_daily_counters()
		if day > 7:
			day = 1
			week += 1
	if week > SEMESTER_WEEKS:
		week = SEMESTER_WEEKS
		semester_done = true
		semester_finished.emit()
	if week != old_week:
		_release_assignments_for_week()
	state_changed.emit()

func clock_text() -> String:
	var hour := int(minute_of_day / 60)
	var minute := minute_of_day % 60
	return "%02d:%02d" % [hour, minute]

func day_name() -> String:
	return ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"][day - 1]

func perform_class(subject_index: int, duration_hours: int = 2) -> void:
	if not _valid_subject(subject_index): return
	if day > 5:
		activity_message = "There are no classes on weekends."
		state_changed.emit()
		return
	var duration := 2 if duration_hours >= 2 else 1
	var kp := 90 if duration == 2 else 40
	_add_knowledge(subject_index, kp)
	mood = maxi(0, mood - 20 * duration)
	advance_minutes(duration * 60)
	activity_message = "%s class completed. +%d knowledge." % [subjects[subject_index], kp]
	state_changed.emit()

func study(subject_index: int, minutes: int) -> void:
	if not _valid_subject(subject_index) or minutes <= 0: return
	if mood < 30:
		activity_message = "You need at least 30 mood to start studying."
		state_changed.emit()
		return
	var kp := 10 if minutes <= 10 else (20 if minutes < 60 else int(floor(float(minutes) / 60.0)) * 30)
	_add_knowledge(subject_index, kp)
	self_study_minutes += minutes
	var mood_cost := int(floor(float(minutes) / 60.0)) * 15 + 10
	mood = maxi(0, mood - mood_cost)
	advance_minutes(minutes)
	activity_message = "Study session complete. +%d knowledge in %s. (-%d mood)" % [kp, subjects[subject_index], mood_cost]
	state_changed.emit()


func finish_stopped_session(mode: String, elapsed_minutes: int) -> void:
	var elapsed := maxi(0, elapsed_minutes)
	if mode == "study":
		self_study_minutes += elapsed
	var mood_cost := 0
	if mode != "gaming":
		mood_cost = int(floor(float(elapsed) / 60.0)) * 15 + 10
		mood = maxi(0, mood - mood_cost)
	advance_minutes(elapsed)
	activity_message = "%s session stopped. %d in-game minutes passed.%s" % [mode.capitalize(), elapsed, " (-%d mood)" % mood_cost if mood_cost > 0 else ""]
	state_changed.emit()

func complete_gaming_session(minutes: int) -> void:
	if gaming_uses_today >= 3:
		activity_message = "You have reached today's gaming limit (3 sessions)."
		state_changed.emit()
		return
	gaming_uses_today += 1
	mood = mini(100, mood + 35)
	advance_minutes(minutes)
	activity_message = "Gaming session complete. Mood is now %d." % mood
	state_changed.emit()

func do_assignment(subject_index: int, minutes: int = 60) -> void:
	if not _valid_subject(subject_index): return
	if minutes < 60:
		activity_message = "An assignment needs at least 1 hour."
		state_changed.emit()
		return
	var task_index := -1
	var earliest_due := 999
	for i in range(assignment_tasks.size()):
		var task: Dictionary = assignment_tasks[i]
		if int(task.subject) == subject_index and not bool(task.completed) and int(task.due_week) < earliest_due:
			task_index = i
			earliest_due = int(task.due_week)
	if task_index < 0:
		activity_message = "There are currently no assignments for this subject."
		state_changed.emit()
		return
	if mood < 30:
		activity_message = "You need at least 30 mood to start an assignment."
		state_changed.emit()
		return
	_add_knowledge(subject_index, 30)
	var task: Dictionary = assignment_tasks[task_index]
	var late := week > int(task.due_week)
	var grade := 70.0 if late else 100.0
	task.completed = true
	task.grade = grade
	task.completed_week = week
	assignment_tasks[task_index] = task
	assignment_grades[subject_index] = grade
	assignment_done[subject_index] = not _has_assignment_for_subject(subject_index)
	grade_history.append({"type":"Assignment", "subject":subjects[subject_index], "grade":grade, "week":week})
	total_assignments += 1
	var mood_cost := int(floor(float(minutes) / 60.0)) * 15 + 10
	mood = maxi(0, mood - mood_cost)
	advance_minutes(minutes)
	activity_message = "%s assignment completed. Grade: %d%s." % [subjects[subject_index], int(grade), " (late penalty applied)" if late else ""]
	state_changed.emit()

func take_quiz(subject_index: int) -> void:
	if not _valid_subject(subject_index): return
	if week % 2 != 0 or week > 14:
		activity_message = "There is no quiz scheduled this week."
		state_changed.emit()
		return
	if quiz_attempt_week[subject_index] == week:
		activity_message = "You have already taken this subject's quiz this week."
		state_changed.emit()
		return
	var target := quiz_requirement(week)
	var grade := _grade_from_knowledge(knowledge[subject_index], target)
	quiz_grades[subject_index] = grade
	_add_knowledge(subject_index, 40)
	quiz_attempt_week[subject_index] = week
	grade_history.append({"type":"Quiz", "subject":subjects[subject_index], "grade":grade, "week":week})
	mood = max(0, mood - 40)
	advance_minutes(60)
	activity_message = "%s quiz completed. Grade: %d." % [subjects[subject_index], int(grade)]
	state_changed.emit()

func take_midterm(subject_index: int) -> void:
	if not _valid_subject(subject_index): return
	if week != 8:
		activity_message = "Midterms take place in week 8."
		state_changed.emit()
		return
	if midterm_taken[subject_index]:
		activity_message = "You have already taken this subject's midterm."
		state_changed.emit()
		return
	var grade := _grade_from_knowledge(knowledge[subject_index], 1386)
	midterm_grades[subject_index] = grade
	midterm_taken[subject_index] = true
	grade_history.append({"type":"Midterm", "subject":subjects[subject_index], "grade":grade, "week":week})
	mood = max(0, mood - 50)
	advance_minutes(120)
	activity_message = "%s midterm completed. Grade: %d." % [subjects[subject_index], int(grade)]
	state_changed.emit()

func take_final(subject_index: int) -> void:
	if not _valid_subject(subject_index): return
	if week != 16:
		activity_message = "Final exams take place in week 16."
		state_changed.emit()
		return
	if final_taken[subject_index]:
		activity_message = "You have already taken this subject's final."
		state_changed.emit()
		return
	var grade := _grade_from_knowledge(knowledge[subject_index], 2772)
	final_grades[subject_index] = grade
	final_taken[subject_index] = true
	grade_history.append({"type":"Final", "subject":subjects[subject_index], "grade":grade, "week":week})
	mood = max(0, mood - 50)
	advance_minutes(120)
	activity_message = "%s final completed. Grade: %d." % [subjects[subject_index], int(grade)]
	state_changed.emit()

func quiz_requirement(quiz_week: int) -> int:
	var requirements := {2: 154, 4: 488, 6: 858, 10: 1443, 12: 1892, 14: 2376}
	return int(requirements.get(quiz_week, 154))

func _grade_from_knowledge(points: int, requirement: int) -> float:
	var ratio := float(points) / maxf(1.0, float(requirement))
	if ratio < 0.30:
		return 0.0
	if ratio <= 1.0:
		return clampf(100.0 * ratio - 10.0, 0.0, 90.0)
	return clampf(90.0 + (ratio - 1.0) * (10.0 / 0.15), 90.0, 100.0)

func _add_knowledge(index: int, points: int) -> void:
	if mood <= 0: return
	if mood < 30: points = max(0, points - 15)
	knowledge[index] += points

func rest(kind: String) -> void:
	match kind:
		"eat":
			if eating_uses_today >= MAX_EATS_PER_DAY:
				activity_message = "You have already eaten %d times today." % MAX_EATS_PER_DAY
				state_changed.emit()
				return
			eating_uses_today += 1
			mood = mini(100, mood + 20)
			advance_minutes(30)
		"game":
			if gaming_uses_today >= 3:
				activity_message = "You have reached today's gaming limit (3 sessions)."
				state_changed.emit()
				return
			gaming_uses_today += 1
			mood = mini(100, mood + 35)
			advance_minutes(60)
		"sleep":
			if slept_today:
				activity_message = "You have already slept today. You can sleep again after midnight."
				state_changed.emit()
				return
			slept_today = true
			mood = mini(100, mood + 50)
			advance_minutes(360)
	activity_message = "%s completed. Mood is now %d." % [kind.capitalize(), mood]
	state_changed.emit()

func _reset_daily_counters() -> void:
	gaming_uses_today = 0
	eating_uses_today = 0
	slept_today = false


func ensure_class_schedule() -> void:
	# Calendar and class interactions share this schedule. Restore the standard
	# timetable if a legacy or partially written save contains an empty array.
	if class_schedule.is_empty():
		_build_default_schedule()

func reset_class_schedule() -> void:
	_build_default_schedule()

func _build_default_schedule() -> void:
	class_schedule = [
		{"subject":0, "day":1, "hour":8, "duration":2},
		{"subject":1, "day":1, "hour":10, "duration":2},
		{"subject":2, "day":1, "hour":12, "duration":1},
		{"subject":2, "day":2, "hour":8, "duration":2},
		{"subject":3, "day":2, "hour":10, "duration":2},
		{"subject":0, "day":2, "hour":12, "duration":1},
		{"subject":1, "day":3, "hour":8, "duration":2},
		{"subject":2, "day":3, "hour":10, "duration":2},
		{"subject":3, "day":3, "hour":12, "duration":1},
		{"subject":3, "day":4, "hour":8, "duration":2},
		{"subject":0, "day":4, "hour":10, "duration":2},
		{"subject":1, "day":4, "hour":12, "duration":1}
	]

func day_name_for(day_number: int) -> String:
	var names := ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
	return names[clampi(day_number - 1, 0, 6)]

func get_due_schedule_events() -> Array[Dictionary]:
	var due: Array[Dictionary] = []
	if day > 5:
		return due
	for session in class_schedule:
		# Check-in is open from 30 minutes before the start until the start
		# itself. (An exact-minute match lasted one real second and was skipped
		# by any activity that advanced the clock past it.)
		var start_minute := int(session.hour) * 60
		if int(session.day) != day or minute_of_day < start_minute - CHECK_IN_MINUTES or minute_of_day > start_minute:
			continue
		var subject_index := int(session.subject)
		var duration := int(session.duration)
		var kind := "Class"
		if week in [8, 16] and duration == 2:
			continue
		if duration == 1:
			if week == 8:
				kind = "Midterm"
				duration = 2
			elif week == 16:
				kind = "Final"
				duration = 2
			elif week in [2, 4, 6, 10, 12, 14]:
				kind = "Quiz"
			if kind == "Quiz" and quiz_attempt_week[subject_index] == week:
				continue
			if kind == "Midterm" and midterm_taken[subject_index]:
				continue
			if kind == "Final" and final_taken[subject_index]:
				continue
		due.append({"subject":subject_index, "duration":duration, "kind":kind})
	return due

func complete_schedule_event(subject_index: int, kind: String, duration: int) -> void:
	match kind:
		"Quiz": take_quiz(subject_index)
		"Midterm": take_midterm(subject_index)
		"Final": take_final(subject_index)
		_: perform_class(subject_index, duration)

func sleep_has_schedule_overlap() -> bool:
	var end_minute := minute_of_day + 360
	var next_day := (day % 7) + 1
	for session in class_schedule:
		var start_minute := int(session.hour) * 60
		if int(session.day) == day and start_minute >= minute_of_day and start_minute < mini(end_minute, 1440):
			return true
		if end_minute > 1440 and int(session.day) == next_day and start_minute < end_minute - 1440:
			return true
	return false

func _release_assignments_for_week() -> void:
	if week % 2 == 1 and week <= 15:
		for i in SUBJECT_COUNT:
			assignment_tasks.append({"subject":i, "release_week":week, "due_week":mini(16, week + 1), "completed":false, "grade":0.0, "completed_week":0})
			assignment_done[i] = false

func _has_assignment_for_subject(subject_index: int) -> bool:
	for task in assignment_tasks:
		if int(task.subject) == subject_index and not bool(task.completed):
			return true
	return false

func has_any_assignment() -> bool:
	for task in assignment_tasks:
		if not bool(task.completed):
			return true
	return false

func has_assignment_for_subject(subject_index: int) -> bool:
	return _has_assignment_for_subject(subject_index)

## --- Developer helpers (used by the in-game dev menu, key 3) ---
func dev_apply_state(kp: Array, assignment: Array, quiz: Array, midterm: Array, final_exam: Array, new_week: int, new_day: int, new_hour: int, new_mood: int) -> void:
	for i in SUBJECT_COUNT:
		knowledge[i] = maxi(0, int(kp[i]))
		assignment_grades[i] = clampf(float(assignment[i]), 0.0, 100.0)
		quiz_grades[i] = clampf(float(quiz[i]), 0.0, 100.0)
		midterm_grades[i] = clampf(float(midterm[i]), 0.0, 100.0)
		final_grades[i] = clampf(float(final_exam[i]), 0.0, 100.0)
	week = clampi(new_week, 1, SEMESTER_WEEKS)
	day = clampi(new_day, 1, 7)
	minute_of_day = clampi(new_hour, 0, 23) * 60
	mood = clampi(new_mood, 0, 100)
	_sync_assignments_to_week()
	state_changed.emit()

func _sync_assignments_to_week() -> void:
	# Jumping forward in time must still leave the assignments that would have
	# been released on the way (odd weeks up to the current week).
	var release_week := 1
	while release_week <= mini(week, 15):
		for i in SUBJECT_COUNT:
			var exists := false
			for task in assignment_tasks:
				if int(task.subject) == i and int(task.release_week) == release_week:
					exists = true
					break
			if not exists:
				assignment_tasks.append({"subject":i, "release_week":release_week, "due_week":mini(16, release_week + 1), "completed":false, "grade":0.0, "completed_week":0})
		release_week += 2
	for i in SUBJECT_COUNT:
		assignment_done[i] = not _has_assignment_for_subject(i)

func dev_end_semester() -> void:
	week = SEMESTER_WEEKS
	semester_done = true
	clock_paused = true
	semester_finished.emit()
	state_changed.emit()

## Resizes the game window. When the game runs embedded in the Godot editor's
## Game tab the window cannot be resized ("Embedded window can't be resized"),
## so the request is skipped there; it works in a normal window or an export.
func apply_window_size(size: Vector2i) -> bool:
	if Engine.has_method("is_embedded_in_editor") and Engine.is_embedded_in_editor():
		return false
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(size)
	return true

func set_clock_paused(paused: bool) -> void:
	clock_paused = paused

func subject_grade(index: int) -> float:
	if not _valid_subject(index): return 0.0
	return assignment_grades[index] * 0.10 + quiz_grades[index] * 0.20 + midterm_grades[index] * 0.30 + final_grades[index] * 0.40

func grade_points(grade: float) -> float:
	if grade >= 85: return 4.0
	if grade >= 80: return 3.7
	if grade >= 75: return 3.3
	if grade >= 70: return 3.0
	if grade >= 65: return 2.7
	if grade >= 60: return 2.3
	if grade >= 55: return 2.0
	if grade >= 50: return 1.7
	if grade >= 40: return 1.0
	return 0.0

func calculate_ipk() -> float:
	var total := 0.0
	for i in SUBJECT_COUNT:
		total += grade_points(subject_grade(i))
	return total / SUBJECT_COUNT

func _slot_path(slot: int) -> String:
	return "user://pacil_slot_%d.json" % clampi(slot, 1, 3)

func get_slot_summary(slot: int) -> Dictionary:
	var path := _slot_path(slot)
	if not FileAccess.file_exists(path):
		return {"exists": false}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"exists": false}
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"exists": false}
	return {
		"exists": true,
		"character_name": str(parsed.get("character_name", "Player")),
		"week": int(parsed.get("week", 1)),
		"day": int(parsed.get("day", 1))
	}

func _make_save_data() -> Dictionary:
	return {
		"character_name": character_name, "character_style": character_style,
		"university": university, "major": major,
		"subjects": subjects, "knowledge": knowledge, "assignment_grades": assignment_grades,
		"quiz_grades": quiz_grades, "midterm_grades": midterm_grades, "final_grades": final_grades,
		"assignment_done": assignment_done, "week": week, "day": day, "minute_of_day": minute_of_day,
		"mood": mood, "self_study_minutes": self_study_minutes, "total_assignments": total_assignments,
		"semester_done": semester_done,
		"gaming_uses_today": gaming_uses_today, "eating_uses_today": eating_uses_today,
		"slept_today": slept_today, "quiz_attempt_week": quiz_attempt_week,
		"midterm_taken": midterm_taken, "final_taken": final_taken,
		"assignment_due_week": assignment_due_week, "grade_history": grade_history,
		"class_schedule": class_schedule, "assignment_tasks": assignment_tasks
	}

func delete_slot(slot: int) -> bool:
	# Only the three supported save slots may be deleted.
	if slot < 1 or slot > 3:
		return false
	var path := _slot_path(slot)
	if not FileAccess.file_exists(path):
		return false
	var absolute_path := ProjectSettings.globalize_path(path)
	var error := DirAccess.remove_absolute(absolute_path)
	if error != OK:
		push_error("Could not delete save slot %d (error %d)." % [slot, error])
		return false
	return true

func save_slot() -> bool:
	var file := FileAccess.open(_slot_path(selected_slot), FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(_make_save_data(), "\t"))
	return true

func load_slot(slot: int) -> bool:
	var file := FileAccess.open(_slot_path(slot), FileAccess.READ)
	if file == null:
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	selected_slot = clampi(slot, 1, 3)
	character_name = str(parsed.get("character_name", "Player"))
	character_style = str(parsed.get("character_style", "Alex"))
	university = str(parsed.get("university", ""))
	major = str(parsed.get("major", ""))
	subjects.assign(parsed.get("subjects", subjects))
	knowledge.assign(parsed.get("knowledge", knowledge))
	assignment_grades.assign(parsed.get("assignment_grades", assignment_grades))
	quiz_grades.assign(parsed.get("quiz_grades", quiz_grades))
	midterm_grades.assign(parsed.get("midterm_grades", midterm_grades))
	final_grades.assign(parsed.get("final_grades", final_grades))
	assignment_done.assign(parsed.get("assignment_done", assignment_done))
	week = int(parsed.get("week", 1))
	day = int(parsed.get("day", 1))
	minute_of_day = int(parsed.get("minute_of_day", 420))
	mood = int(parsed.get("mood", 100))
	self_study_minutes = int(parsed.get("self_study_minutes", 0))
	total_assignments = int(parsed.get("total_assignments", 0))
	semester_done = bool(parsed.get("semester_done", false))
	gaming_uses_today = int(parsed.get("gaming_uses_today", 0))
	eating_uses_today = int(parsed.get("eating_uses_today", 0))
	slept_today = bool(parsed.get("slept_today", false))
	quiz_attempt_week.assign(parsed.get("quiz_attempt_week", [-1, -1, -1, -1]))
	midterm_taken.assign(parsed.get("midterm_taken", [false, false, false, false]))
	final_taken.assign(parsed.get("final_taken", [false, false, false, false]))
	assignment_due_week.assign(parsed.get("assignment_due_week", [2, 2, 2, 2]))
	grade_history.assign(parsed.get("grade_history", []))
	class_schedule.assign(parsed.get("class_schedule", []))
	assignment_tasks.assign(parsed.get("assignment_tasks", []))
	if class_schedule.is_empty():
		_build_default_schedule()
	if assignment_tasks.is_empty() and week <= 16:
		var release_week := week if week % 2 == 1 else maxi(1, week - 1)
		for i in SUBJECT_COUNT:
			assignment_tasks.append({"subject":i, "release_week":release_week, "due_week":mini(16, release_week + 1), "completed":assignment_done[i], "grade":assignment_grades[i], "completed_week":week if assignment_done[i] else 0})
	clock_enabled = true
	clock_paused = false
	_time_accumulator = 0.0
	state_changed.emit()
	return true

func save_game() -> bool:
	return save_slot()

func load_game() -> bool:
	return load_slot(selected_slot)

func reset_for_new_game() -> void:
	character_name = "Player"
	character_style = "Alex"
	subjects = ["Subject 1", "Subject 2", "Subject 3", "Subject 4"]
	new_game(subjects)
	clock_enabled = false # The semester clock starts only after the player selects Start the day.

func new_game(new_subjects: Array[String]) -> void:
	subjects = new_subjects.duplicate()
	knowledge = [0, 0, 0, 0]
	assignment_grades = [0, 0, 0, 0]
	quiz_grades = [0, 0, 0, 0]
	midterm_grades = [0, 0, 0, 0]
	final_grades = [0, 0, 0, 0]
	assignment_done = [false, false, false, false]
	week = 1; day = 1; minute_of_day = 420; mood = 100
	self_study_minutes = 0; total_assignments = 0; semester_done = false; clock_enabled = true; clock_paused = false
	_time_accumulator = 0.0
	gaming_uses_today = 0; eating_uses_today = 0; slept_today = false
	quiz_attempt_week = [-1, -1, -1, -1]
	midterm_taken = [false, false, false, false]
	final_taken = [false, false, false, false]
	grade_history.clear()
	assignment_tasks.clear()
	assignment_due_week = [2, 2, 2, 2]
	_build_default_schedule()
	_release_assignments_for_week()
	activity_message = "New semester started!"
	state_changed.emit()

func _valid_subject(index: int) -> bool:
	return index >= 0 and index < SUBJECT_COUNT
