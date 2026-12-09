class_name StudentData
extends RefCounted
## One place for the data shown by the Status, Progress and Compare pages.
## Change these from your game; the pages refresh whenever they are shown.
## Example:  StudentData.mood = 40

const EVENT_COLORS := {
	"class": Color(0.25, 0.55, 0.95),
	"assignment": Color(0.65, 0.35, 0.9),
	"quiz": Color(0.9, 0.25, 0.25),
	"event": Color(0.3, 0.75, 0.3),
}

static var mood := 72
static var mood_max := 100
static var mood_note := "Feeling pretty good today."

# Per subject: knowledge points (kp / kp_max), bar color, current grade and percent.
static var subjects: Array[Dictionary] = [
	{"name": "Calculus", "kp": 85, "kp_max": 100, "color": Color(0.2, 0.5, 0.95), "grade": "A-", "percent": 92.5},
	{"name": "Data Structures", "kp": 70, "kp_max": 100, "color": Color(0.62, 0.3, 0.95), "grade": "B+", "percent": 87.0},
	{"name": "Physics", "kp": 60, "kp_max": 100, "color": Color(0.3, 0.78, 0.2), "grade": "B", "percent": 80.0},
	{"name": "Discrete Math", "kp": 75, "kp_max": 100, "color": Color(0.95, 0.55, 0.1), "grade": "A", "percent": 94.0},
	{"name": "Programming", "kp": 90, "kp_max": 100, "color": Color(0.15, 0.75, 0.75), "grade": "A-", "percent": 91.0},
]

# Class schedule and due dates, one entry per day. type: class, assignment, quiz or event.
static var calendar_index := 0
static var calendar: Array[Dictionary] = [
	{"label": "Mon, Jun 16", "events": [
		{"time": "08:00", "title": "Calculus Lecture", "type": "class"},
		{"time": "10:00", "title": "Free Time", "type": "event"},
		{"time": "13:00", "title": "Physics Lecture", "type": "class"},
		{"time": "15:00", "title": "Library Study", "type": "assignment"},
	]},
	{"label": "Tue, Jun 17", "events": [
		{"time": "09:00", "title": "Data Structures Lecture", "type": "class"},
		{"time": "11:00", "title": "Calculus Quiz", "type": "quiz"},
		{"time": "14:00", "title": "Programming Lab", "type": "class"},
	]},
	{"label": "Wed, Jun 18", "events": [
		{"time": "08:00", "title": "Discrete Math Lecture", "type": "class"},
		{"time": "13:00", "title": "Physics Lecture", "type": "class"},
		{"time": "23:59", "title": "Math Assignment due", "type": "assignment"},
	]},
	{"label": "Thu, Jun 19", "events": [
		{"time": "10:00", "title": "Programming Lecture", "type": "class"},
		{"time": "14:00", "title": "Student Club Meeting", "type": "event"},
	]},
	{"label": "Fri, Jun 20", "events": [
		{"time": "09:00", "title": "Physics Quiz", "type": "quiz"},
		{"time": "13:00", "title": "Data Structures Lecture", "type": "class"},
	]},
]

static var quizzes: Array[Dictionary] = [
	{"title": "Calculus Quiz", "date": "Jun 17", "required_kp": 100},
	{"title": "Physics Quiz", "date": "Jun 20", "required_kp": 80},
]
static var deadlines: Array[Dictionary] = [
	{"title": "Math Assignment", "date": "Jun 18"},
	{"title": "CS Project", "date": "Jun 21"},
]

static var semester_gpa := 3.67
static var cumulative_gpa := 3.54

# type: Quiz, Assignment or Midterm
static var results: Array[Dictionary] = [
	{"type": "Quiz", "subject": "Calculus", "score": 95, "max": 100, "date": "Jun 10"},
	{"type": "Assignment", "subject": "Physics", "score": 90, "max": 100, "date": "Jun 8"},
	{"type": "Midterm", "subject": "Discrete Math", "score": 88, "max": 100, "date": "Jun 1"},
]

# Self-study hours for Mon..Sun
static var study_hours: Array[float] = [1.5, 1.7, 2.8, 1.7, 0.8, 2.8, 1.2]
