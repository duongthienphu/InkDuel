extends SceneTree
const Rig=preload("res://rig.gd")
func _initialize():
	var worst=0.0
	var frames=0
	for adjusted in 2:
		var offsets=Rig.neutral()
		if adjusted:
			for i in offsets.size(): offsets[i]=Rig.bound(i,Vector2.from_angle(i*1.8)*4)
		var r=Rig.adjust(Rig.pose(),offsets)
		var tests=[]
		for j in [2,4]:
			var path=PackedVector2Array([r[j][2],r[j][1],r[j][0],r[j+1][1],r[j+1][2]])
			var mesh=Rig.bind_stroke(path,-1,r)
			var initial=Rig.deform(mesh,Rig.transforms(r,r))
			for k in initial.size(): assert(initial[k].distance_to(mesh[0][k])<.001)
			var edge=PackedVector2Array([r[j][0]+Vector2(-2,0),r[j][1]+Vector2(-3,0),r[j][2]+Vector2(-3,0)])
			tests.append([j,mesh,Rig.bind_stroke(edge,-1,r),Rig.bind_stroke(edge.slice(1),-1,r)])
		for job in 3:
			for tick in 120:
				var phase=tick*TAU/120
				var now=Rig.adjust(Rig.pose(job,sin(phase),sin(phase)*1.2,abs(sin(phase)),tick>=60),offsets)
				var frame=Rig.transforms(r,now)
				for case in tests:
					var j=case[0]
					var p=Rig.deform(case[1],frame)
					worst=max(worst,p[0].distance_to(now[j][2]),p[-1].distance_to(now[j+1][2]))
					var border=Rig.deform(case[2],frame)
					var joined=Rig.deform(case[3],frame)
					assert(border[border.size()-joined.size()].distance_to(joined[0])<.001)
					for v in border: assert(v.is_finite())
				frames+=1
	print("poses=",frames," max extremity error=",worst)
	assert(worst<2.0)
	quit()
