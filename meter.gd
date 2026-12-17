extends RefCounted
const L=preload("res://league.gd")
const B=preload("res://brain.gd")
const A=preload("res://arena.gd")
var wins=[0,0,0]
var pairs=[[0,0,0],[0,0,0],[0,0,0]]
var done=0
var count=20
var snapshot
var at_round
var running=false
var a
var x
var y
var fresh=false
var mean=0.0
func _init(q,at,n,blank=false):
	snapshot=[{},{}] if blank else q.duplicate(true)
	at_round=at
	count=n
	fresh=blank
	running=true
func pump():
	# Keep rendering between batches and never update the training agents.
	var until=Time.get_ticks_usec()+10500
	while running and Time.get_ticks_usec()<until:
		var idx=done%3
		var pair=L.PAIRS[idx]
		if a==null:
			var first=int(done/3)%2
			a=A.new(pair[first],-1,pair[1-first])
			x=B.new(snapshot[0],false)
			y=B.new(snapshot[1],false)
		L.step(a,x,y,1.0/60)
		var p=a.player
		var b=a.enemy
		if p.hp<=0 or b.hp<=0 or a.elapsed>=60:
			if p.hp==b.hp: pairs[idx][2]+=1
			else:
				var winner=p.job if p.hp>b.hp else b.job
				wins[winner]+=1
				pairs[idx][pair.find(winner)]+=1
			mean+=a.elapsed
			a=null
			done+=1
			running=done<3*count
