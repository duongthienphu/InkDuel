extends RefCounted
const A=preload("res://arena.gd")
const B=preload("res://brain.gd")
const PAIRS=[[0,1],[0,2],[1,2]]
const ROTATION=[[0,1],[2,0],[1,2],[0,0],[1,0],[0,2],[2,1],[1,1],[2,2]]
static func obs(f,ids,times):
	var threat=false
	for j in 3:
		if ids[j]>=0 and ids[j]%5 in [1,3] and times[j]>.18: threat=true
	return {"job":f.job,"hp":f.hp,"pos":f.pos,"body":f.body(),"guard":f.guard,"threat":threat}
static func step(a,x,y,dt):
	var p=a.player
	var b=a.enemy
	var left=obs(p,x.slots,x.hold)
	var right=obs(b,y.slots,y.hold)
	x.step(dt,a,p,b,right)
	y.step(dt,a,b,p,left)
	a.tick(dt,x.direction,y.direction)
	x.sync(p)
	y.sync(b)
static func finish(a,x,y):
	var p=a.player
	var b=a.enemy
	var reward=0 if p.hp==b.hp else (2 if p.hp>b.hp else -2)
	x.finish(p,obs(b,y.slots,y.hold),reward)
	y.finish(b,obs(p,x.slots,x.hold),-reward)
static func play(k,j,q,learn):
	var a=A.new(k,-1,j)
	var x=B.new(q[0],learn)
	var y=B.new(q[1],learn)
	for t in 3600:
		step(a,x,y,1.0/60)
		if a.player.hp<=0 or a.enemy.hp<=0: break
	if learn:
		finish(a,x,y)
		q[0]=x.table
		q[1]=y.table
	var l=a.player.hp
	var r=a.enemy.hp
	return [k if l>r else (j if l<r else -1),a.elapsed,l,r]
