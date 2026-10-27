class_name TableScenes
## Builds the 2D scene a table cosmetic plays in, behind the flat board. Ids
## match Cosmetics.ITEMS. The Royal Hall is the app's own page, so it needs
## none; 3D tables (Themes3D) are whole dioramas, built by Board3DView.


## The backdrop for `table_id`, or null for the plain page.
static func create(table_id: String) -> Control:
	return null
