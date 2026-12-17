extends RefCounted
const R=preload("res://rules.gd")
const FIELD=Rect2(64,405,1152,146)
const MODES=["Đứng yên","Tên thường","Tên quạt / Z","Kiếm áp sát","Kiếm phản đòn"]
class Fighter:
	var pos=Vector2.ZERO
	var job=0
	var face=1
	var hp=0
	var armor=0
	var speed=0
	var walking=false
	var cd=0.0
	var slash=0.0
	var cut_fan=false
	var aim=Vector2.RIGHT
	var guard=0.0
	var boost=0.0
	var slow=0.0
	var root=0.0
	var dash=0.0
	var velocity=Vector2.ZERO
	var struck=false
	var charge=0.0
	var hits=0
	var delay=0.0
	var flash=0.0
	var height=0.0
	var vz=0.0
	func _init(k,p,training=false):
		job=k
		pos=p
		hp=500 if training else R.HP[k]
		armor=0 if training else R.ARMOR[k]
		speed=R.SPEED[k]
		if training: face=-1
	func body(): return pos-Vector2(0,height+48)
	func jump():
		if height==0 and vz==0 and root<=0 and dash<=0 and charge<=0:
			vz=516 if job==0 else 398

var player
var enemy
var mode=0
var elapsed=0.0
var next=1.5
var turn=0
var arrows=[]
var traps=[]
var effects=[]
var total=0
var impacts=0
var respawn=0.0
var message=""
var audio=-1

func _init(k,m):
	mode=m
	player=Fighter.new(k,Vector2(360 if k==0 else 782,474))
	enemy=Fighter.new(1 if mode>=3 else 0,Vector2(882,474),true)
	if mode!=0: player.pos.x=350
	if mode==4: enemy.guard=.8
	if mode<0:
		player.pos=Vector2(320,474)
		enemy=Fighter.new(1-k,Vector2(960,474))
		enemy.face=-1

func fx(kind,p,value,duration=.25):
	effects.append([kind,p,duration,value,duration])

func hurt(f,n):
	if f.hp<=0: return
	var loss=min(f.hp,roundi(n*(1-f.armor/100.0)))
	f.hp-=loss
	f.flash=.16
	fx("hit",f.body()+Vector2(randf_range(-18,18),-52),loss,.6)
	audio=3
	if f==enemy:
		total+=loss
		impacts+=1
	if f.hp==0:
		f.guard=0
		f.charge=0
		f.dash=0
		f.hits=0
		if f==enemy:
			respawn=2.0
			message="Hạ bù nhìn! Dựng lại sau 2 giây."

func shot(f,kind,u,speed,reach):
	arrows.append({"src":f,"p":f.body(),"vel":u*speed,"left":min(reach,R.CAP),"kind":kind,"travel":0.0})

func slide(f,delta):
	f.pos=(f.pos+delta).clamp(FIELD.position,FIELD.end)

func strike(f,b):
	f.hits-=1
	f.delay=.115
	fx("cut",f.body(),[f.body().direction_to(b.body()).angle()+.28*(f.hits-1),115],.16)
	if b.body().distance_to(f.body())<=145:
		hurt(b,14)
		b.slow=1.5

# A failed cast returns a reason and leaves the loaded slot intact.
func cast(f,b,i,p):
	if f.hp<=0 or b.hp<=0 or f.cd>.00001 or f.dash>0 or f.charge>0: return "Chưa thể ra đòn."
	var u=f.body().direction_to(p)
	if u==Vector2.ZERO: u=Vector2(f.face,0)
	if f.root>0 and ((f.job==1 and i in [1,3]) or (f.job==0 and i==0)): return "Đang bị trói, không thể di chuyển."
	if f.job==1 and i==3 and (f.body().distance_to(b.body())>380 or b.body().distance_to(p)>68):
		return "Nhấp vào mục tiêu trong tầm 380 px."
	f.face=1 if u.x>=0 else -1
	f.aim=u
	f.cd=.34
	audio=2
	if f.job==0:
		match i:
			-1: shot(f,"normal",u,800,R.CAP)
			0:
				shot(f,"push",u,1070,R.PUSH_RANGE)
				var start=f.body()
				slide(f,-u*R.RECOIL)
				fx("dash",start,f.body())
			1:
				for j in range(-2,3): shot(f,"fan",u.rotated(j*.105),860,R.CAP)
			2:
				var ground=p.clamp(FIELD.position,FIELD.end)
				traps.append({"src":f,"p":ground,"life":6.0})
			3:
				f.charge=.3
				f.cd=.59
	else:
		match i:
			-1:
				f.slash=.16
				f.cut_fan=false
				fx("cut",f.body(),[u.angle(),108])
				var d=b.body()-f.body()
				if d.length()<=108 and d.dot(u)>=.22*d.length(): hurt(b,18)
			0: shot(f,"wave",u,920,480)
			1:
				var dest=p
				if p.distance_to(b.body())<55: dest=b.pos+u*60
				var delta=(dest-f.pos).limit_length(340)
				f.dash=.18
				f.velocity=delta/.18
				f.struck=false
			2:
				f.guard=.8
				f.cd=.18
			3:
				var start=f.body()
				f.pos=(b.pos-Vector2(b.face*65,0)).clamp(FIELD.position,FIELD.end)
				f.face=1 if b.pos.x>=f.pos.x else -1
				fx("dash",start,f.body())
				f.hits=3
				strike(f,b)
	return ""

func step_fighter(f,b,d,dt):
	if f.hp<=0: return
	for key in ["cd","slash","guard","boost","slow","root","flash"]:
		f[key]=max(0,f[key]-dt)
	if f.charge>0:
		f.charge-=dt
		if f.charge<.000001:
			f.charge=0
			shot(f,"rail",f.aim,4100,R.CAP)
			audio=2
	if f.hits>0:
		f.delay-=dt
		if f.delay<=0: strike(f,b)
	f.vz-=1080*dt
	f.height=max(0,f.height+f.vz*dt)
	if f.height==0: f.vz=0
	var start=f.pos
	var rushing=f.dash>0
	if f.root<=0 and f.charge<=0:
		if rushing:
			slide(f,f.velocity*min(dt,f.dash))
			f.dash=max(0,f.dash-dt)
			fx("dash",start-Vector2(0,48+f.height),f.body(),.13)
		else:
			var speed=f.speed*(.6 if f.slow>0 else 1.0)*(1.2 if f.boost>0 else 1.0)
			slide(f,d.normalized()*speed*dt)
	f.walking=f.pos!=start
	for t in traps.duplicate():
		if t.src==f or f.height>18: continue
		var foot=Geometry2D.get_closest_point_to_segment(t.p,start,f.pos)
		if foot.distance_to(t.p)<=48:
			f.pos=foot
			f.root=1.2
			f.dash=0
			traps.erase(t)
			fx("bind",f.pos,48)
			break
	if rushing and not f.struck and f.root<=0 and f.body().distance_to(b.body())<=58:
		hurt(b,32)
		f.struck=true

func fly(a,dt):
	var b=enemy if a.src==player else player
	var prev=a.p
	if a.kind=="normal" and a.travel>=560: a.vel.y+=240*dt
	var dist=min(a.left,a.vel.length()*dt)
	a.p+=a.vel.normalized()*dist
	a.left-=dist
	a.travel+=dist
	var near=Geometry2D.get_closest_point_to_segment(b.body(),prev,a.p)
	var delta=near-b.body()
	var arrow=a.kind in ["normal","push","fan"]
	if b.hp>0 and arrow and b.guard>0 and delta.length()<=70:
		a.p=near
		a.vel=near.direction_to(a.src.body())*a.vel.length()
		a.src=b
		a.travel=0
		a.left=R.CAP
		b.boost=1.5
		fx("bind",near,34)
		message="Phản tên!  +20% tốc độ trong 1,5 s"
		return
	if (a.kind=="normal" or (a.kind=="fan" and not b.cut_fan)) and b.slash>0 and delta.length()<=108 and delta.dot(b.aim)>=0:
		if a.kind=="fan": b.cut_fan=true
		fx("bind",near,24)
		arrows.erase(a)
		message="Chém vỡ tên!"
		return
	var body=Rect2(b.pos-Vector2(19,b.height+94),Vector2(38,94))
	if a.kind=="wave": body=body.grow(18)
	var contact=body.has_point(prev) or body.has_point(a.p)
	if not contact:
		var corners=[body.position,Vector2(body.end.x,body.position.y),body.end,Vector2(body.position.x,body.end.y)]
		for i in 4:
			if Geometry2D.segment_intersects_segment(prev,a.p,corners[i],corners[(i+1)%4])!=null:
				contact=true
				break
	if b.hp>0 and contact:
		if a.kind=="normal" and b.dash>0:
			arrows.erase(a)
			return
		if a.kind=="push":
			b.dash=0
			if b.root<=0: slide(b,a.vel.normalized()*R.KNOCKBACK)
		hurt(b,{"normal":12,"push":18,"fan":9,"rail":58,"wave":24}[a.kind])
		arrows.erase(a)
	elif a.left<=.001: arrows.erase(a)

func drill():
	var d=enemy.pos.direction_to(player.pos)
	if mode==0 or enemy.hp<=0: return Vector2.ZERO
	if enemy.charge<=0: enemy.face=1 if d.x>=0 else -1
	if elapsed>=next:
		var i=-1
		if mode==2: i=1 if turn%2==0 else 3
		if mode==3 and enemy.pos.distance_to(player.pos)>110: i=1
		if mode==4: i=2
		if cast(enemy,player,i,player.body())=="":
			next=elapsed+[0,1.5,2.0,1.15,1.6][mode]
			turn+=1
	if mode==3 and enemy.pos.distance_to(player.pos)>85: return d
	return Vector2.ZERO

func tick(dt,d,other=null):
	elapsed+=dt
	if respawn>0:
		respawn-=dt
		if respawn<=0:
			enemy=Fighter.new(1 if mode>=3 else 0,Vector2(882,474),true)
			arrows.clear()
			traps.clear()
			next=elapsed+1.5
	for t in traps.duplicate():
		t.life-=dt
		if t.life<.000001: traps.erase(t)
	step_fighter(player,enemy,d,dt)
	step_fighter(enemy,player,drill() if other==null else other,dt)
	# Separate grounded duelists after a dash, allowing crossing and jumping.
	if mode<0 and player.dash<=0 and enemy.dash<=0 and abs(player.height-enemy.height)<60:
		var gap=enemy.pos-player.pos
		if gap.length()<64:
			var n=gap.normalized() if gap.length()>.001 else Vector2.RIGHT
			var push=64-gap.length()
			if player.root<=0: slide(player,-n*push*(1.0 if enemy.root>0 else .5))
			if enemy.root<=0: slide(enemy,n*max(0,64-player.pos.distance_to(enemy.pos)))
			if player.root<=0: slide(player,-n*max(0,64-player.pos.distance_to(enemy.pos)))
	for a in arrows.duplicate(): fly(a,dt)
	for e in effects.duplicate():
		e[2]-=dt
		if e[2]<=0: effects.erase(e)
