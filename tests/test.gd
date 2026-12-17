extends SceneTree
# Run only in a disposable user data directory.
var g
func _initialize():
	call_deferred("check")

func click(p,button=1,pressed=true):
	var e=InputEventMouseButton.new()
	e.position=p
	e.button_index=button
	e.pressed=pressed
	root.push_input(e,true)

func check():
	g=load("res://main.tscn").instantiate()
	if FileAccess.file_exists(g.SAVE) or FileAccess.file_exists(g.DATA) or FileAccess.file_exists(g.OLD_DATA):
		print("Existing profile, aborting test.")
		quit(2)
		return
	root.add_child(g)
	assert(FileAccess.file_exists(g.DATA))
	await process_frame
	await process_frame
	assert(g.screen==3)
	if "--photos" in OS.get_cmdline_user_args(): await photo("menu")
	click(Vector2(880,245))
	await process_frame
	await process_frame
	g.entry.text="Tester"
	click(Vector2(332,190))
	var move=InputEventMouseMotion.new()
	move.position=Vector2(453,190)
	root.push_input(move,true)
	click(move.position,1,false)
	assert(g.strokes.size()==1)
	click(Vector2(900,573))
	assert(g.screen==3)
	await process_frame
	await process_frame
	click(Vector2(870,335))
	assert(g.screen==1)
	g.strokes=[]
	g.load_profile()
	assert(g.strokes.size()==1)
	await process_frame
	await process_frame
	click(Vector2(915,610))
	assert(g.screen==2)
	await process_frame
	await process_frame
	g.set_physics_process(false)
	g.set_process(false)
	click(Vector2(320,304),2)
	click(Vector2(461,304),2,false)
	assert(g.pending==0)
	for j in 11: g.tick(1.0/60)
	assert(g.slots[0]==-1)
	g.tick(1.0/60)
	assert(g.slots[0]==0 and g.ink<86)
	click(Vector2(320,300),5)
	assert(g.slot==1)
	click(Vector2(320,300),4)
	click(Vector2(882,426))
	assert(g.battle.arrows.size()==1 and g.slots[0]==-1)
	var circle=[]
	for i in 33: circle.append(Vector2.from_angle(TAU*i/32)*60)
	for k in 2:
		assert(g.R.gesture(circle,k)==2)
		assert(g.R.gesture([Vector2.ZERO,Vector2(90,0),Vector2(0,80),Vector2(90,80)],k)==3)
		assert(g.R.gesture([Vector2.ZERO,Vector2(100,0)],k)==0)
		assert(g.R.gesture([Vector2.ZERO,Vector2(0,100)],k)==-1)
		g.job=k
		g.reset()
		g.load_skill(0)
		for i in 60: g.tick(1.0/60)
		g.load_skill(1)
		g.load_skill(2)
		var stock=g.ink
		g.load_skill(0)
		assert(g.ink==stock and g.slots==[0,1,2])
		for i in int((g.R.HOLD[k]-1)*60): g.tick(1.0/60)
		assert(g.slots==[-1,1,2])
		for i in 60: g.tick(1.0/60)
		assert(g.slots==[-1,-1,-1])
	assert(g.R.gesture([Vector2.ZERO,Vector2(50,90),Vector2(100,0)],0)==1)
	assert(g.R.gesture([Vector2(0,90),Vector2(50,0),Vector2(100,90)],1)==1)
	assert(g.R.gesture([Vector2(50,100),Vector2(50,0),Vector2(0,45),Vector2(50,0),Vector2(100,45)],1)==1)
	print("PASS - gestures, mouse, profile, queue and timeouts")
	combat()
	for k in 2:
		for m in 5:
			g.job=k
			g.mode=m
			g.reset()
			for i in 540: g.tick(1.0/60)
	seed(2026)
	g.home()
	g.launch(2)
	var first=true
	g.action("speed")
	assert(g.speed==2)
	g.action("pause")
	g._physics_process(1.0/60)
	assert(g.battle.elapsed==0)
	g.action("pause")
	g.speed=1
	for k in 4:
		assert(is_equal_approx(g.R.BOT_DRAW[k]-g.R.DRAW[k],0.1))
		var bot=g.Brain.new({},false)
		bot.draw_id=k
		bot.remaining=g.R.BOT_DRAW[k]
		var a=g.battle
		var view=g.observe(a.enemy,bot.slots,bot.hold)
		for t in roundi(60*g.R.BOT_DRAW[k])-1:
			bot.step(1.0/60,a,a.player,a.enemy,view)
			assert(bot.slots[0]<0)
		bot.step(1.0/60,a,a.player,a.enemy,view)
		assert(bot.slots[0]==k and bot.casts==0)
	print("PASS - four bot draw durations and pause")
	for n in 12:
		assert(g.job==n%2)
		assert(g.battle.player.hp==[450,500][g.job] and g.battle.enemy.hp==[500,450][g.job])
		for i in 3610:
			g.tick(1.0/60)
			if first and n>=3 and g.battle.player.pos.distance_to(g.battle.enemy.pos)>280 and not g.brains[0].slots==[-1,-1,-1] and g.brains[1].draw_id>=0 and "--photos" in OS.get_cmdline_user_args():
				first=false
				await photo("training")
			if g.winner>=0: break
		print("ROUND ",n+1," winner ",g.winner," elapsed ",g.battle.elapsed," hp ",g.battle.player.hp,"/",g.battle.enemy.hp," draws ",g.brains[0].drawings,"/",g.brains[1].drawings)
		assert(g.winner>=0 and g.stats.steps>0)
		for i in 103: g.tick(1.0/60)
	if "--photos" in OS.get_cmdline_user_args() and first: await photo("training")
	var learned=g.stats.duplicate(true)
	g.restore()
	assert(g.stats==learned and g.sum_wins()==12)
	g.home()
	g.launch(1)
	g.switch(2)
	for i in 104: g.tick(1.0/60)
	if "--photos" in OS.get_cmdline_user_args(): await photo("versus")
	for i in 3601:
		g.tick(1.0/60)
		if g.winner>=0: break
	assert(g.winner>=0 and g.stats==learned)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.DATA))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.SAVE))
	print("ALL PASS")
	await create_timer(.35).timeout
	quit()

func photo(name):
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/"+name+".png")

func advance(a,n):
	for j in n: a.tick(1.0/60,Vector2.ZERO)

func combat():
	var a=g.Arena.new(0,0)
	assert(a.player.speed==310)
	a.player.pos.x=320
	a.enemy.pos.x=820
	a.cast(a.player,a.enemy,0,a.enemy.body())
	advance(a,40)
	assert(a.total==18 and a.player.pos.x==155 and a.enemy.pos.x==965)
	a=g.Arena.new(0,0)
	a.player.pos.x=320
	a.enemy.pos.x=860
	a.cast(a.player,a.enemy,0,a.enemy.body())
	advance(a,40)
	assert(a.total==0)
	print("PASS - archer speed, recoil, push and reach")
	a=g.Arena.new(0,0)
	var p=a.player
	var b=a.enemy
	b.pos.x=1190
	p.pos.x=75
	a.cast(p,b,-1,b.body())
	advance(a,65)
	assert(a.arrows[0].p.y>426)
	advance(a,12)
	assert(a.arrows.size()==0 and b.hp==500)
	a=g.Arena.new(0,0)
	p=a.player
	b=a.enemy
	a.cast(p,b,1,b.body())
	assert(a.arrows.size()==5)
	advance(a,60)
	assert(a.total==9)
	a.cast(p,b,2,Vector2(610,474))
	advance(a,361)
	assert(a.traps.size()==0)
	a.cast(p,b,3,b.body())
	b.guard=.8
	advance(a,17)
	assert(a.arrows.is_empty() and p.charge>0)
	advance(a,11)
	assert(a.total==67)
	print("PASS - drop, range cap, fan, trap lifetime and rail")
	a=g.Arena.new(1,0)
	p=a.player
	b=a.enemy
	a.cast(b,p,-1,p.body())
	a.cast(p,b,-1,b.body())
	advance(a,12)
	assert(b.hp==482 and p.hp==500 and a.arrows.is_empty())
	advance(a,20)
	a.cast(p,b,2,p.body())
	a.cast(b,p,-1,p.body())
	advance(a,14)
	assert(p.hp==500 and b.hp==470 and p.boost>0)
	advance(a,35)
	assert(p.guard<=0)
	a.cast(p,b,0,b.body())
	advance(a,26)
	assert(b.hp==446)
	a.cast(p,b,3,b.body())
	advance(a,17)
	assert(b.hp==404 and b.slow>1 and p.pos.x>b.pos.x)
	print("PASS - slash, parry, speed boost, wave and triple strike")
	a=g.Arena.new(1,0)
	p=a.player
	b=a.enemy
	p.pos.x=640
	a.cast(p,b,1,b.body())
	a.cast(b,p,-1,p.body())
	advance(a,17)
	assert(p.hp==500 and b.hp==468 and p.pos.x>b.pos.x)
	advance(a,12)
	p.pos.x=640
	a.cast(p,b,1,b.body())
	a.cast(b,p,0,p.body())
	advance(a,17)
	assert(p.hp==500-roundi(18*(1-g.R.ARMOR[1]/100.0)) and p.pos.x<790 and b.pos.x>900)
	advance(a,11)
	a.cast(b,p,2,p.pos+Vector2(130,0))
	a.cast(p,b,1,b.body())
	advance(a,12)
	assert(p.root>1 and p.dash<=0)
	var place=p.pos
	advance(a,12)
	assert(a.cast(p,b,2,b.body())=="")
	for j in 28: a.tick(1.0/60,Vector2.RIGHT)
	assert(p.pos==place and p.root>0)
	advance(a,30)
	assert(p.root<=0)
	print("PASS - dash, immunity, interrupt, snare, rooted guard")
