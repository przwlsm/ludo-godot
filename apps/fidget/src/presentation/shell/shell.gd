extends Control
## The root: hosts the screens and plays the splash once.


func _ready() -> void:
	App.router.attach(self)
	App.router.go("home")
	var home := App.router.current() as HomeScreen
	add_child(Splash.new(home))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		App.router.back()
