class_name MainNav
extends NavBar
## The app's bottom navigation: App.TABS, with tabs whose screen isn't built
## yet shown as coming soon. A tap opens that screen.


func _init(active: String) -> void:
	super(App.TABS, active)
	for tab: Array in App.TABS:
		set_ready(tab[0], App.SCREENS.has(tab[0]))
	tab_pressed.connect(func(id: String) -> void:
		if id != active:
			App.router.go(id))
