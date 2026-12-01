class_name Scenes
## The living backdrops a board theme can bring, by name.


## A new backdrop for `theme`'s scene, or null for none. `page`: it covers the
## whole window, beyond the screen's centred column on tablets and the web (a
## screen backdrop); otherwise it fills its parent (a Market preview). A
## Painted Skin background replaces the scenery drawn in code, and the
## theme's light spots on it breathe and glint.
static func for_theme(theme: BoardTheme, page := true) -> Control:
	match theme.scene:
		"forest":
			var forest := ForestScene.new(theme.skin_texture("background"), theme.lights["background"], theme.glints["background"])
			forest.page = page
			return forest
	return null
