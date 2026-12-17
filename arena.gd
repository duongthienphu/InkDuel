extends RefCounted
const R=preload("res://rules.gd")
const FIELD=Rect2(64,405,1152,146)
const MODES=["Đứng yên","Tên thường","Tên quạt / Z","Kiếm áp sát","Kiếm phản đòn","Họa sư"]
class Fighter:
	var interrupt=0
	var copied=-1
	var anchor=0.0
	var target=Vector2.ZERO
	var shield_hits=false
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

const POSTS=[Vector2(222,270),Vector2(640,244),Vector2(1058,270)]
var objects=[]
func _init(k,m,other=-1):
	mode=m
	player=Fighter.new(k,Vector2(782 if k==1 else 360,474))
	enemy=Fighter.new(2 if mode==5 else (1 if mode>=3 else 0),Vector2(882,474),true)
	if mode!=0: player.pos.x=350
	if mode==4: enemy.guard=.7
	if mode<0:
		player.pos=Vector2(320,474)
		enemy=Fighter.new(other if other>=0 else (1 if k==0 else 0),Vector2(960,474))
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

func shot(f,kind,u,speed,reach,code=-1):
	arrows.append({"code":code,"src":f,"p":f.body(),"vel":u*speed,"left":min(reach,R.CAP),"kind":kind,"travel":0.0})

func slide(f,delta):
	var dest=(f.pos+delta).clamp(FIELD.position,FIELD.end)
	for o in objects:
		if o.kind=="wall" and o.src!=f and abs(dest.y-o.p.y)<98:
			if abs(dest.x-o.p.x)<29 and abs(dest.x-o.p.x)<abs(f.pos.x-o.p.x) or (dest.x-o.p.x)*(f.pos.x-o.p.x)<0:
				f.dash=0
				f.anchor=0
				dest.x=f.pos.x
	f.pos=dest

func strike(f,b):
	f.hits-=1
	f.delay=.115
	fx("cut",f.body(),[f.body().direction_to(b.body()).angle()+.28*(f.hits-1),115],.16)
	if f.shield_hits: return
	if b.body().distance_to(f.body())<=145:
		stop_draw(b,true)
		hurt(b,14)
		

# A failed cast returns a reason and leaves the loaded slot intact.
func cast(f,b,i,p):
	var k=R.owner(f.job,i)
	i=R.skill(i)
	var code=10+5*k+i if i>=0 else -1
	if f.hp<=0 or b.hp<=0 or f.cd>.00001 or f.dash>0 or f.charge>0: return "Chưa thể ra đòn."
	var u=f.body().direction_to(p)
	if u==Vector2.ZERO: u=Vector2(f.face,0)
	if f.root>0 and ((k==1 and i in [1,3]) or (k==0 and i in [0,4])): return "Đang bị trói, không thể di chuyển."
	if k==1 and i==3 and (f.body().distance_to(b.body())>380 or b.body().distance_to(p)>68):
		return "Nhấp vào mục tiêu trong tầm 380 px."
	f.face=1 if u.x>=0 else -1
	f.aim=u
	f.cd=.34
	audio=2
	if k==2:
		match i:
			-1: shot(f,"orb",u,610,930)
			0: spawn(f,"wall",p.clamp(FIELD.position,FIELD.end),4,code)
			1: spawn(f,"clone",f.pos,3,code)
			2: spawn(f,"well",p.clamp(FIELD.position,FIELD.end),2.5,code)
			3: spawn(f,"bomb",b.pos,.6,code)
			4: shot(f,"mimic",u,730,900,code)
	elif k==0:
		match i:
			-1: shot(f,"normal",u,800,R.CAP)
			0:
				shot(f,"push",u,1070,R.PUSH_RANGE,code)
				f.vz=275
				var start=f.body()
				slide(f,-u*R.RECOIL)
				fx("dash",start,f.body())
			1:
				for j in [-1.5,-.5,.5,1.5]: shot(f,"fan",u.rotated(j*.085),860,R.CAP,code)
			2:
				var ground=p.clamp(FIELD.position,FIELD.end)
				traps.append({"code":code,"src":f,"p":ground,"life":6.0})
			3:
				f.charge=.3
				f.cd=.59
			4:
				var dest=p
				for post in POSTS:
					if p.distance_to(post)<52: dest=post
				shot(f,"hook",f.body().direction_to(dest),1440,1600,code)
				arrows[-1].left=1500
	else:
		match i:
			-1:
				f.slash=.16
				f.cut_fan=false
				fx("cut",f.body(),[u.angle(),108])
				var d=b.body()-f.body()
				var cleared=false
				for o in objects.duplicate():
					if o.src!=f and o.kind=="clone" and f.pos.distance_to(o.p)<115:
						pop(o,f)
						cleared=true
				if not cleared and d.length()<=108 and d.dot(u)>=.22*d.length():
					stop_draw(b)
					hurt(b,R.BLADE)
			0: shot(f,"wave",u,1050,480,code)
			1:
				var dest=p
				if p.distance_to(b.body())<55: dest=b.pos+u*60
				var delta=(dest-f.pos).limit_length(340)
				f.dash=.25
				f.velocity=delta/.25
				f.struck=false
			2:
				f.guard=.7
				f.cd=.18
			3:
				var start=f.body()
				f.pos=(b.pos-Vector2(b.face*65,0)).clamp(FIELD.position,FIELD.end)
				f.face=1 if b.pos.x>=f.pos.x else -1
				fx("dash",start,f.body())
				f.shield_hits=false
				for o in objects.duplicate():
					if o.src==b and o.kind=="clone" and o.p.distance_to(b.pos)<160:
						pop(o,f)
						f.shield_hits=true
						break
				f.hits=3
				strike(f,b)
			4:
				fx("wind",f.body(),u.angle(),.35)
				for t in traps.duplicate():
					if cone(f,t.p,u): traps.erase(t)
				for o in objects.duplicate():
					if o.kind=="well" and cone(f,o.p,u): objects.erase(o)
				if cone(f,b.pos,u):
					slide(b,b.pos.direction_to(f.pos)*min(125,max(0,b.pos.distance_to(f.pos)-62)))
					b.vz=380
					b.dash=0
					hurt(b,R.WIND)
	return ""

func step_fighter(f,b,d,dt):
	if f.hp<=0: return
	for key in ["cd","slash","guard","boost","slow","root","flash"]:
		f[key]=max(0,f[key]-dt)
	if f.charge>0:
		f.charge-=dt
		if f.charge<.000001:
			f.charge=0
			shot(f,"rail",f.aim,4100,R.CAP,13)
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
		if f.anchor>0:
			slide(f,(f.target-f.pos)*min(1.0,dt/f.anchor))
			f.anchor=max(0,f.anchor-dt)
		elif rushing:
			slide(f,f.velocity*min(dt,f.dash))
			f.dash=max(0,f.dash-dt)
			fx("dash",start-Vector2(0,48+f.height),f.body(),.13)
		else:
			var speed=f.speed*(.65 if f.slow>0 and not rushing else 1.0)*(1.2 if f.boost>0 else 1.0)
			slide(f,d.normalized()*speed*dt)
	f.walking=f.pos!=start
	for t in traps.duplicate():
		if t.src==f or f.height>18: continue
		var foot=Geometry2D.get_closest_point_to_segment(t.p,start,f.pos)
		if foot.distance_to(t.p)<=48:
			f.pos=foot
			f.root=1.2
			f.anchor=0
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
	if a.kind in ["normal","orb","fan","push"]:
		for o in objects:
			if o.kind=="well":
				var pull=o.p-Vector2(0,48)-a.p
				if pull.length()<188: a.vel=(a.vel+pull.normalized()*dt*1800).normalized()*a.vel.length()
	if a.kind=="normal" and a.travel>=560: a.vel.y+=240*dt
	var dist=min(a.left,a.vel.length()*dt)
	a.p+=a.vel.normalized()*dist
	a.left-=dist
	a.travel+=dist
	var near=Geometry2D.get_closest_point_to_segment(b.body(),prev,a.p)
	var delta=near-b.body()
	if interact(a,b,near): return
	var arrow=a.kind in ["normal","push","fan","orb","wave","hook","mimic"]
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
		if a.kind in ["normal","orb","fan"] and b.dash>0:
			arrows.erase(a)
			return
		if a.kind=="mimic":
			arrows.erase(a)
			return
		if a.kind=="hook":
			grapple(a,b.pos)
			return
		if a.kind in ["normal","orb","wave","push"] and a.travel<200: stop_draw(b)
		if a.kind=="push":
			b.dash=0
			if b.root<=0: slide(b,a.vel.normalized()*R.KNOCKBACK)
		hurt(b,{"orb":(R.ORB if a.travel<=320 else R.FAR),"normal":R.SHOT,"push":18,"fan":9,"rail":58,"wave":24}[a.kind])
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
		if mode==5: i=[0,1,2,3,-1,4][turn%6]
		if cast(enemy,player,i,player.body())=="":
			next=elapsed+[0,1.5,2.0,1.15,1.6,2.0][mode]
			turn+=1
	if mode==3 and enemy.pos.distance_to(player.pos)>85: return d
	return Vector2.ZERO

func tick(dt,d,other=null):
	elapsed+=dt
	if respawn>0:
		respawn-=dt
		if respawn<=0:
			enemy=Fighter.new(2 if mode==5 else (1 if mode>=3 else 0),Vector2(882,474),true)
			arrows.clear()
			traps.clear()
			objects.clear()
			next=elapsed+1.5
	for t in traps.duplicate():
		t.life-=dt
		if t.life<.000001: traps.erase(t)
	update_objects(dt)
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

func stop_draw(f,all=false):
	f.interrupt=max(f.interrupt,2 if all else 1)
	f.charge=0

func cone(f,p,u):
	var d=p-f.pos
	return d.length()<=230 and d.dot(u)>=-.05*d.length()

func spawn(f,kind,p,life,code):
	objects.append({"src":f,"kind":kind,"p":p,"life":life,"code":code})

func pop(o,b):
	objects.erase(o)
	fx("bind",o.p-Vector2(0,42),115,.35)
	if b.pos.distance_to(o.p)<=115: b.slow=R.SLOW_TIME

func update_objects(dt):
	if objects.is_empty(): return
	for o in objects.duplicate():
		o.life-=dt
		var b=enemy if o.src==player else player
		if o.kind=="clone":
			o.p=o.p.move_toward(b.pos,dt*350)
			if o.p.distance_to(b.pos)<38:
				pop(o,b)
				continue
		if o.kind=="well" and b.dash<=0 and b.root<=0 and b.pos.distance_to(o.p)<175:
			slide(b,b.pos.move_toward(o.p,dt*R.PULL)-b.pos)
		if o.life<.00001:
			if o.kind=="bomb":
				if b.pos.distance_to(o.p)<=R.RADIUS: hurt(b,R.BOMB)
				fx("bomb",o.p,R.RADIUS,.3)
			objects.erase(o)

func grapple(a,p):
	arrows.erase(a)
	var f=a.src
	if f.root>0: return
	f.anchor=.29
	f.target=p.clamp(FIELD.position,FIELD.end)
	f.vz=490
	fx("rope",f.body(),p,.29)

func copy_spell(a,code):
	a.src.copied=code
	fx("bind",a.p,57)
	arrows.erase(a)

func interact(a,b,near):
	if a.kind=="mimic":
		for v in arrows:
			if v.src==b and v.code>=10 and v.p.distance_to(a.p)<57:
				copy_spell(a,v.code)
				return true
		if a.p.distance_to(b.body())<83:
			if b.charge>0 or b.dash>0 or b.guard>0 or b.hits>0:
				copy_spell(a,13 if b.charge>0 else (16 if b.dash>0 else (17 if b.guard>0 else 18)))
				return true
		for e in effects:
			if e[0]=="wind" and e[1].distance_to(b.body())<80 and e[1].distance_to(a.p)<185:
				copy_spell(a,19)
				return true
	if a.kind in ["wave","mimic"]:
		for t in traps.duplicate():
			if t.src!=a.src and (t.p-Vector2(0,48)).distance_to(a.p)<69:
				if a.kind=="wave": traps.erase(t)
				else:
					copy_spell(a,t.code)
					return true
	if a.kind!="rail":
		for o in objects.duplicate():
			if o.src==a.src: continue
			var d=a.p-o.p
			if a.kind=="mimic" and abs(d.x)<65 and abs(d.y)<175:
				copy_spell(a,o.code)
				return true
			if o.kind=="wall" and abs(d.x)<=21 and d.y>=-192 and d.y<=54:
				if a.kind in ["wave","hook"]:
					objects.erase(o)
					fx("bind",a.p,65)
				if a.kind!="wave":
					arrows.erase(a)
					return true
			if o.kind=="clone" and (d+Vector2(0,48)).length()<44:
				pop(o,a.src)
				if a.kind!="wave":
					arrows.erase(a)
					return true
	if a.kind=="hook":
		for post in POSTS:
			if post.distance_to(a.p)<32:
				grapple(a,post)
				return true
		if a.p.x<=FIELD.position.x or a.p.x>=FIELD.end.x or a.p.y<160:
			grapple(a,a.p)
			return true
	return false
