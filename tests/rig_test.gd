extends SceneTree
const Rig=preload("res://rig.gd")
var g
func _initialize(): call_deferred("run")
func stroke(points):
	for i in points.size():
		var e
		if i==0 or i==points.size()-1:
			e=InputEventMouseButton.new()
			e.button_index=MOUSE_BUTTON_LEFT
			e.pressed=i==0
		else:
			e=InputEventMouseMotion.new()
		e.position=g.BASE+points[i]*g.ZOOM
		g._input(e)

func run():
	g=load("res://main.tscn").instantiate()
	g.DATA=ProjectSettings.globalize_path("user://test-%s.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	g.switch(0)
	g.strokes=[]
	g.base_on=true
	g.entry.text="Test"
	await process_frame
	for mode in 2:
		if mode: g.action("base")
		stroke([Vector2(-86,-110),Vector2(0,-20),Vector2(88,7)])
		stroke([Vector2(-17,-3),Vector2(17,-3)])
		assert(g.strokes.size()==2)
		g.action("clear")
		g.action("undo")
		assert(g.strokes.size()==2)
		g.action("clear")
	g.action("bone1")
	stroke([Vector2(-85,-115),Vector2(-65,-90)])
	assert(g.strokes[0][3]==0)
	g.action("auto_all")
	assert(g.strokes[0][4]==-1)
	g.action("undo")
	assert(g.strokes[0][4]==0)
	g.action("joints")
	assert(g.adjusting)
	var rest=Rig.pose()
	for i in Rig.HANDLES.size():
		var h=Rig.HANDLES[i]
		var q=rest[h[0]][h[1]]
		stroke([q,q+Vector2(50,-20),q+Vector2(80,-25)])
		assert(is_equal_approx(g.offsets[i].length(),float(Rig.RADII[i])))
		g.action("undo")
		assert(g.offsets[i]==Vector2.ZERO)
	stroke([Rig.HEAD,Rig.HEAD+Vector2(5,0)])
	assert(g.offsets[0].distance_to(Vector2(5,0))<.01)
	var saved=g.offsets.duplicate()
	g.action("align")
	assert(g.offsets==Rig.neutral())
	g.action("undo")
	assert(g.offsets==saved)
	g.action("base")
	assert(g.rest_pose()==rest)
	g.action("base")
	assert(g.offsets==saved)
	for i in range(1,4):
		g.action("view"+str(i))
		g.job=i-1
		await process_frame
	if OS.get_cmdline_user_args().has("isolated") and not FileAccess.file_exists(g.SAVE):
		g.save_profile()
		assert(g.screen==3)
		g.strokes=[]
		g.load_profile()
		assert(not g.base_on and g.strokes.size()==1 and g.strokes[0][3]==0 and g.offsets==saved)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(g.SAVE))
		print("PASS partial drawing save and reload")
	g.launch(0)
	g.switch(2)
	var f=g.battle.player
	var data=[f.hp,f.pos,f.speed,f.armor]
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=KEY_F
	g._input(e)
	assert(g.focus_mode and data==[f.hp,f.pos,f.speed,f.armor])
	g.action("focus")
	assert(not g.focus_mode and g.strokes.size()==1)
	print("PASS free ink both modes, pin, 11 joints, undo/reset, focus")
	DirAccess.remove_absolute(g.DATA)
	await create_timer(.4).timeout
	quit()
