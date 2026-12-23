class_name GameUI extends CanvasLayer
var G: Node
func menu_open() -> void: pass
func hud_open() -> void: pass
func pause_open() -> void: pass
func over_open(_w: String, _b: bool) -> void: pass
func countdown(cb: Callable) -> void: cb.call()
func banner(_a: String, _b: String) -> void: pass
func pop(_t: String) -> void: pass
func hurt() -> void: pass
func bump_ducks() -> void: pass
func back() -> bool: return false
func tick(_d: float) -> void: pass
