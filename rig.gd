extends RefCounted
const NAMES=["Đầu","Thân","Tay trái","Tay phải","Chân trái","Chân phải"]
const HEAD=Vector2(0,-81)
const SHOULDER=Vector2(0,-62)
const HIP=Vector2(0,-34)

# Joint coordinates in the facing-right frame. Class weapons use the same wrists.
static func pose(k=-1,step=0.0,sway=0.0,attack=0.0,air=false):
	var shift=Vector2(0,sway)
	var neck=SHOULDER+shift
	var hip=HIP+shift
	var out=[[HEAD+shift],[Vector2(0,-68)+shift,hip]]
	for side in [-1,1]:
		var elbow=Vector2(side*21,-49)
		var hand=Vector2(side*32,-31)
		if k==0:
			elbow=Vector2(-17,-52) if side<0 else Vector2(19,-60.5)
			hand=Vector2(2+attack*21,-60) if side<0 else Vector2(38,-59)
		elif k==1:
			elbow=Vector2(-13,-45) if side<0 else Vector2(11+attack*5,-54)
			hand=Vector2(5,-43) if side<0 else Vector2(21+attack*10,-46)
		elif k==2:
			elbow=Vector2(-8,-52.5) if side<0 else Vector2(10,-54.5)
			hand=Vector2(-16,-43) if side<0 else Vector2(20,-47)
		out.append([neck,elbow+shift,hand+shift])
	for side in [-1,1]:
		var foot=Vector2(side*(17+step*14),-3+min(0,side*step)*9)
		if air: foot+=Vector2(-8,-10 if side<0 else -3)
		var knee=hip.lerp(foot,.52)+Vector2(4+abs(step)*4+(6 if air else 0),0)
		out.append([hip,knee,foot])
	return out

static func gap(p,joints):
	if joints.size()==1: return p.distance_to(joints[0])
	var d=INF
	for i in range(1,joints.size()):
		d=min(d,p.distance_to(Geometry2D.get_closest_point_to_segment(p,joints[i-1],joints[i])))
	return d

# Editor controls are offsets from the original pose, never collision coordinates.
const HANDLES=[[0,0],[2,0],[1,1],[2,1],[2,2],[3,1],[3,2],[4,1],[4,2],[5,1],[5,2]]
const RADII=[10,6,6,8,11,8,11,6,8,6,8]

static func neutral():
	var offsets=PackedVector2Array()
	offsets.resize(HANDLES.size())
	return offsets

static func bound(i,delta):
	var v=delta.limit_length(RADII[i])
	if i in [8,10]: v.y=min(v.y,3.0)
	return v

static func adjust(bones,offsets):
	for i in HANDLES.size():
		var h=HANDLES[i]
		bones[h[0]][h[1]]+=offsets[i]
	bones[1][0]+=offsets[1]
	bones[3][0]=bones[2][0]
	bones[4][0]=bones[1][1]
	bones[5][0]=bones[1][1]
	return bones

# A large outline or detached decoration follows the torso unless pinned by hand.
static func assign(pts,choice,rest):
	if choice>=0 and choice<6: return choice
	var best=INF
	var part=1
	for j in 6:
		var cost=0.0
		var far=0.0
		for p in pts:
			var d=gap(p,rest[j])
			far=max(far,d)
			cost+=d*d
		if far>(33 if j==0 else 19): continue
		if cost<best:
			best=cost
			part=j
	return part

# Cache a continuous displacement field in the drawing pose. A point on a
# boundary has the same weights even when two different strokes meet there.
static func bind_point(p,choice,rest):
	var influences=[]
	var total=0.0
	if choice<2 and choice>=0: return influences
	var trunk=gap(p,rest[1])
	var head=maxf(0.0,p.distance_to(rest[0][0])-14.0)
	var core=minf(trunk,head)
	var base=1.0/pow(1.0+core*core/18.0,2)
	for j in range(2,6):
		if choice>=2 and j!=choice: continue
		var chain=rest[j]
		var d=gap(p,chain)
		var w=1.0
		if choice<0:
			w=(1.0-smoothstep(10.0,24.0,d))/pow(1.0+d*d/18.0,2)
			if w<.00001: continue
		var v=chain[1]
		var axis=chain[0].direction_to(chain[2])
		var mix=smoothstep(-6.0,6.0,(p-v).dot(axis))
		# Blend into the shared shoulder or hip so hand-painted seams meet.
		var root=smoothstep(0.0,6.0,p.distance_to(chain[0]))
		total+=w
		for side in 2:
			var weight=w*root*(mix if side else 1.0-mix)
			if weight<.000001: continue
			var a=chain[side]
			var ab=chain[side+1]-a
			var t=clampf((p-a).dot(ab)/maxf(.001,ab.length_squared()),0,1)
			var local=p-a-ab*t
			influences.append([2*(j-2)+side,t,local,weight])
	var denom=total+(maxf(.0008,base) if choice<0 else 0.0)
	for item in influences: item[3]/=denom
	return influences

static func bind_stroke(pts,choice,rest):
	var dense=PackedVector2Array()
	var links=[]
	for p in pts:
		if dense.size():
			var prev=dense[-1]
			var steps=clampi(ceili(prev.distance_to(p)/1.7),1,160)
			for i in range(1,steps): dense.append(prev.lerp(p,float(i)/steps))
		dense.append(p)
	for p in dense: links.append(bind_point(p,choice,rest))
	return [dense,links]

static func transforms(rest,current):
	var bones=[]
	for j in range(2,6):
		for i in 2:
			var a=current[j][i]
			var axis=current[j][i+1]-a
			var original=rest[j][i+1]-rest[j][i]
			bones.append([a,axis,Transform2D(original.angle_to(axis),Vector2.ZERO)])
	return [bones,current[1][0]-rest[1][0]]

static func deform(binding,frame):
	var result=PackedVector2Array()
	result.resize(binding[0].size())
	for i in result.size():
		var base=binding[0][i]+frame[1]
		var q=base
		for link in binding[1][i]:
			var bone=frame[0][link[0]]
			q+=(bone[0]+bone[1]*link[1]+bone[2]*link[2]-base)*link[3]
		result[i]=q
	return result
