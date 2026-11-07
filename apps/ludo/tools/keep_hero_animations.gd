@tool
extends EditorScenePostImport
## Import hook for the KayKit heroes: keeps only the animations the game plays
## (Idle and Cheer, see Themes3D and Board3DView) and drops the rest of the
## pack's seventy-odd, which cuts each hero to a fraction of its size.

const KEEP := ["Idle", "Cheer"]


func _post_import(scene: Node) -> Object:
	for player: AnimationPlayer in scene.find_children("*", "AnimationPlayer", true, false):
		for library_name in player.get_animation_library_list():
			var library := player.get_animation_library(library_name)
			for animation_name in library.get_animation_list():
				if not KEEP.has(String(animation_name)):
					library.remove_animation(animation_name)
	return scene
