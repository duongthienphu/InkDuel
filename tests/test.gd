extends SceneTree
const A=preload("res://arena.gd")
const R=preload("res://rules.gd")
var a
var f
var b
func pair(k,j):
	a=A.new(k,-1,j)
	f=a.player
	b=a.enemy
	b.pos.x=580
func advance(n):
	for i in n: a.tick(1.0/60,Vector2.ZERO,Vector2.ZERO)
func _initialize(): call_deferred("run")
func run():
	for k in 3:
		for i in 5:
			pair(k,(k+1)%3)
			assert(a.cast(f,b,i,b.body())=="")
			advance(60)
		assert(R.gesture([Vector2(0,100),Vector2(50,0),Vector2(100,100)],k)==1)
	assert(R.gesture([Vector2(100,0),Vector2(0,15),Vector2(10,40),Vector2(95,60),Vector2(100,80),Vector2(0,100)])==4)
	# Short upper arcs, rising tails, reversed gestures and wrong inputs.
	var cases=[
		[1,[[0,0],[0,110],[140,15]]],
		[3,[[0,0],[200,1],[32,72],[420,41]]],
		[4,[[95,0],[73,29],[86,72],[99,90],[0,92]]],
		[-1,[[0,0],[0,90],[0,150]]],
		[-1,[[0,0],[3,2],[4,1]]]]
	for example in cases:
		var stroke=[]
		for p in example[1]: stroke.append(Vector2(p[0],p[1]))
		for direction in 2:
			assert(R.gesture(stroke)==example[0])
			stroke.reverse()
	var mid=Vector2(450,474)
	pair(0,2)
	a.cast(b,f,0,mid)
	a.cast(f,b,1,b.body())
	assert(a.arrows.size()==4)
	advance(35)
	assert(b.hp==R.HP[2] and a.arrows.is_empty())
	a.cast(f,b,4,b.body())
	advance(15)
	assert(a.objects.is_empty())
	pair(1,2)
	a.cast(b,f,0,mid)
	a.cast(f,b,1,b.body())
	advance(23)
	assert(f.pos.x<450 and b.hp==R.HP[2])
	a.cast(f,b,0,b.body())
	advance(20)
	assert(a.objects.is_empty() and b.hp<R.HP[2])
	pair(0,1)
	a.cast(b,f,2,f.body())
	a.cast(f,b,-1,b.body())
	advance(40)
	assert(f.hp<R.HP[0] and b.hp==R.HP[1])
	pair(0,1)
	a.spawn(b,"wall",mid,4,20)
	a.cast(b,f,2,f.body())
	a.cast(f,b,3,b.body())
	advance(25)
	assert(b.hp<R.HP[1] and a.objects.size()==1)
	pair(1,0)
	a.cast(b,f,2,mid)
	a.cast(f,b,1,b.body())
	advance(15)
	assert(f.root>0 and f.dash==0)
	pair(1,2)
	a.cast(b,f,1,mid)
	a.cast(f,b,3,b.body())
	advance(20)
	assert(b.hp==R.HP[2] and f.slow>0)
	pair(1,0)
	a.cast(b,f,3,f.body())
	a.cast(f,b,3,b.body())
	assert(b.interrupt==2 and b.charge==0)
	pair(1,2)
	a.cast(b,f,2,mid)
	a.cast(f,b,4,b.body())
	assert(a.objects.is_empty())
	pair(2,0)
	a.cast(b,f,2,mid)
	a.cast(f,b,4,b.body())
	advance(12)
	assert(f.copied==12)
	pair(2,1)
	a.cast(f,b,3,b.body())
	a.cast(b,f,2,f.body())
	advance(35)
	assert(b.hp==R.HP[1])
	advance(1)
	assert(b.hp<R.HP[1])
	var g=load("res://main.tscn").instantiate()
	g.DATA=ProjectSettings.globalize_path("user://test-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	g.set_physics_process(false)
	g.launch(2)
	g.schedule=9
	g.per_pair=2
	for t in 9:
		g.battle.enemy.hp=0
		g.duel_tick(1.0/60,Vector2.ZERO)
		if t<8: g.new_duel()
	assert(g.measuring and g.meter.at_round==9)
	var saved=g.stats.duplicate(true)
	while g.meter.running: await process_frame
	assert(g.meter.done==6 and g.stats==saved)
	DirAccess.remove_absolute(g.DATA)
	print("PASS combat, glyphs, training, meter")
	quit()
