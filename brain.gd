extends RefCounted
const R=preload("res://rules.gd")
# Actions 0..3 prepare a skill, 4 attacks, 5 changes distance and jumps.
var table={}
var updates=0
var last=""
var action=-1
var margin=0
var learn=false
var slots=[-1,-1,-1]
var hold=[0.0,0.0,0.0]
var ink=100.0
var draw_id=-1
var remaining=0.0
var ready=0.36
var direction=Vector2.ZERO
var rethink=0.0
var chosen=-1
var last_cast="Quan sát"
var casts=0
var drawings=0
var drift=1
var escape=0.0

func _init(values,training):
	table=values.duplicate(true)
	learn=training

func update(f,opp,future,bonus=0):
	if not learn or last=="": return
	var reward=(f.hp-opp.hp-margin)/40.0+bonus
	var row=table[last]
	row[action]+=0.18*(reward+0.87*future-row[action])
	updates+=1

func finish(f,opp,bonus):
	update(f,opp,0,bonus)
	last=""

func choose(f,opp,dist):
	var area=0 if dist<115 else (1 if dist<360 else 2)
	var state="%d_%d_%d_%d_%d"%[f.job,area,int(ink>=30),int(f.hp<opp.hp),int(opp.threat)]
	var options=[5]
	if (f.job==0 and dist<=990) or (f.job==1 and dist<124): options.append(4)
	for i in 4:
		if R.COST[i]>ink or not slots.has(-1) or i in slots: continue
		if f.job==1 and ((i==0 and dist>505) or (i==3 and dist>374) or (i==1 and dist<95)): continue
		if f.job==0 and ((i==0 and dist>R.PUSH_RANGE-20) or (i==1 and dist>550)): continue
		options.append(i)
	var prior=[.4,.4,.29,.52,.31,.08] if f.job==0 else [.35,.54,.28,.68,.45,.09]
	if opp.threat: prior[2]+=.35
	if not table.has(state): table[state]=prior
	var row=table[state]
	var pick=options[0]
	for i in options:
		if row[i]>row[pick]: pick=i
	update(f,opp,row[pick])
	if randf() < (.22 if learn else .07): pick=options.pick_random()
	last=state
	margin=f.hp-opp.hp
	action=pick
	return pick

func step(dt,a,f,other,opp):
	for j in 3:
		hold[j]=max(0,hold[j]-dt)
		if hold[j]<=.00001: slots[j]=-1
	ink=min(100,ink+9*dt)
	var delta=opp.body-f.body()
	var dist=delta.length()
	escape-=dt
	rethink-=dt
	if rethink<=0:
		rethink=.145
		if f.cd<=0: f.face=1 if delta.x>=0 else -1
		var approach=opp.pos-f.pos
		if randf()<.17: drift*=-1
		if f.job==0:
			direction=Vector2(sign(delta.x)*(1 if dist>655 else (-1 if dist<390 else 0)),drift*.42)
			if f.pos.y<415: drift=1
			if f.pos.y>540: drift=-1
		else: direction=approach.normalized() if approach.length()>75 else Vector2.ZERO
		if opp.guard>0 and f.job==0 and dist<420: direction=-approach.normalized()
		if f.job==0 and dist<240 and (f.pos.x<125 or f.pos.x>1155) and escape<=0:
			escape=1.1
			f.jump()
		if escape>0: direction=Vector2(1 if f.pos.x<640 else -1,0)
	ready-=dt
	if draw_id>=0:
		remaining-=dt
		if remaining<=.00001:
			var j=slots.find(-1)
			slots[j]=draw_id
			hold[j]=R.HOLD[f.job]
			draw_id=-1
			drawings+=1
			ready=.31
		return
	if ready>.00001 or f.cd>.00001 or f.dash>0 or f.charge>0: return
	# Use a prepared skill if its conditions are met. Keep unusable skills on hold.
	for j in 3:
		var i=slots[j]
		if i<0: continue
		if f.job==1 and ((i==3 and dist>380) or (i==0 and dist>500) or (i==1 and dist>510)): continue
		if f.job==0 and i==0 and dist>R.PUSH_RANGE-15: continue
		if f.root>0 and ((f.job==1 and i in [1,3]) or (f.job==0 and i==0)): continue
		var aim=opp.body
		if i==2 and f.job==0: aim=f.pos.lerp(opp.pos,.26)
		if a.cast(f,other,i,aim)=="":
			last_cast=R.SKILLS[f.job][i]
			chosen=j
			slots[j]=-1
			hold[j]=0
			ready=.55
			casts+=1
			return
	var decision=choose(f,opp,dist)
	if decision<4:
		draw_id=decision
		remaining=R.BOT_DRAW[decision]
		ink-=R.COST[decision]
	elif decision==4:
		a.cast(f,other,-1,opp.body)
		ready=.62
		last_cast="Đánh thường"
		casts+=1
	else:
		if randf()<.46: f.jump()
		ready=.34
		last_cast="Di chuyển"
