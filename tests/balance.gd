extends SceneTree
const A=preload("res://arena.gd")
const B=preload("res://brain.gd")
const R=preload("res://rules.gd")
func obs(f,b):
	var t=false
	for j in 3:
		if b.slots[j] in [1,3] and b.hold[j]>.18: t=true
	return {"hp":f.hp,"pos":f.pos,"body":f.body(),"guard":f.guard,"threat":t}
func _initialize():
	var args=OS.get_cmdline_user_args()
	var base=int(args[0]) if args.size()>0 else 70000
	var speed=R.SPEED.duplicate()
	var armor=R.ARMOR.duplicate()
	if args.size()>=5:
		speed=[int(args[1]),int(args[2])]
		armor=[int(args[3]),int(args[4])]
	var wins=[0,0,0]
	var seconds=0.0
	var sides=[0,0]
	var timeout=0
	var output=FileAccess.open(args[5],FileAccess.WRITE) if args.size()>5 else null
	if output: output.store_line("seed,archer_side,archer_speed,sword_speed,archer_armor,sword_armor,archer_hp,sword_hp,duration_s,winner")
	for n in 200:
		seed(base+n)
		var a=A.new(n%2,-1)
		var p=a.player
		var b=a.enemy
		for f in [p,b]:
			f.speed=speed[f.job]
			f.armor=armor[f.job]
		var x=B.new({},true)
		var y=B.new({},true)
		for j in 3600:
			var left=obs(p,x)
			var right=obs(b,y)
			x.step(1.0/60,a,p,b,right)
			y.step(1.0/60,a,b,p,left)
			a.tick(1.0/60,x.direction,y.direction)
			if p.hp<=0 or b.hp<=0: break
		var winner=2 if p.hp==b.hp else (p.job if p.hp>b.hp else b.job)
		wins[winner]+=1
		if winner==0: sides[n%2]+=1
		seconds+=a.elapsed
		if a.elapsed>=59.99: timeout+=1
		if output: output.store_line("%d,%s,%d,%d,%d,%d,%d,%d,%.3f,%s"%[base+n,["left","right"][n%2],speed[0],speed[1],armor[0],armor[1],p.hp if p.job==0 else b.hp,b.hp if p.job==0 else p.hp,a.elapsed,["archer","sword","draw"][winner]])
	if output: output.close()
	print("RUN ",base," ",speed," ",armor," W ",wins," sides ",sides," mean ",seconds/200," timeout ",timeout)
	quit()
