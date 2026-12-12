extends SceneTree
## Prova dei gesti con le dita sulla mappa: un dito sposta, il pizzico ingrandisce,
## staccando un dito dopo il pizzico la mappa non salta.
## godot --headless --path godot -s res://tests/prova_tocco.gd

var errori := 0
var ok_n := 0

func controlla(ok: bool, cosa: String) -> void:
	print(("OK    " if ok else "ERRORE ") + cosa)
	if ok:
		ok_n += 1
	else:
		errori += 1

func tocca(n: Node, i: int, p: Vector2, giu: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = giu
	n._input(e)

func trascina(n: Node, i: int, da: Vector2, a: Vector2) -> void:
	var passi := 10
	for k in passi:
		var e := InputEventScreenDrag.new()
		e.index = i
		var p0 := da.lerp(a, float(k) / passi)
		var p1 := da.lerp(a, float(k + 1) / passi)
		e.position = p1
		e.relative = p1 - p0
		n._input(e)

## scorrimento a metà corsa, così il trascinamento non sbatte contro i bordi
func _al_centro(board: ScrollContainer) -> void:
	board.scroll_horizontal = int(board.get_h_scroll_bar().max_value - board.size.x) / 2
	board.scroll_vertical = int(board.get_v_scroll_bar().max_value - board.size.y) / 2

func _initialize() -> void:
	root.size = Vector2i(1400, 900)
	var main = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	for k in 6:
		await process_frame
	var board: ScrollContainer = main._board
	main._set_zoom(2.0)
	for k in 3:
		await process_frame
	var c: Vector2 = board.global_position + board.size / 2.0
	_al_centro(board)
	# un dito sposta: trascinando a sinistra/in alto lo scorrimento aumenta di altrettanto
	var s0 := Vector2(board.scroll_horizontal, board.scroll_vertical)
	tocca(main, 0, c, true)
	trascina(main, 0, c, c + Vector2(-120, -80))
	tocca(main, 0, c + Vector2(-120, -80), false)
	var s1 := Vector2(board.scroll_horizontal, board.scroll_vertical)
	controlla((s1 - s0).distance_to(Vector2(120, 80)) < 2.0, "2D: un dito trascina la mappa (%s)" % str(s1 - s0))
	# pizzico: le dita si allontanano, lo zoom cresce
	var z0: float = main._zoom
	tocca(main, 0, c + Vector2(-100, 0), true)
	tocca(main, 1, c + Vector2(100, 0), true)
	trascina(main, 0, c + Vector2(-100, 0), c + Vector2(-160, 0))
	controlla(main._zoom > z0 * 1.2, "2D: il pizzico ingrandisce (%.2f -> %.2f)" % [z0, main._zoom])
	# stacco un dito e trascino l'altro: non deve muoversi nulla
	tocca(main, 0, c + Vector2(-160, 0), false)
	var prima := [board.scroll_horizontal, board.scroll_vertical, main._zoom]
	trascina(main, 1, c + Vector2(100, 0), c + Vector2(200, 60))
	controlla(board.scroll_horizontal == prima[0] and board.scroll_vertical == prima[1] and is_equal_approx(main._zoom, prima[2]), "2D: staccando un dito la mappa non salta")
	tocca(main, 1, c + Vector2(200, 60), false)
	# dopo aver alzato tutte le dita un dito torna a spostare
	_al_centro(board)
	await process_frame
	s0 = Vector2(board.scroll_horizontal, board.scroll_vertical)
	tocca(main, 0, c, true)
	trascina(main, 0, c, c + Vector2(-60, -40))
	tocca(main, 0, c + Vector2(-60, -40), false)
	s1 = Vector2(board.scroll_horizontal, board.scroll_vertical)
	controlla((s1 - s0).length() > 30.0, "2D: alzate tutte le dita, un dito sposta di nuovo")
	print("PROVA TOCCO: ", "tutto a posto (%d verifiche)" % ok_n if errori == 0 else "%d errori" % errori)
	quit(1 if errori > 0 else 0)
