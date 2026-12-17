extends SceneTree
const R=preload("res://rules.gd")
func _initialize():
	seed(1701)
	var errors=0
	for id in 4:
		var count=0
		for n in 100:
			var job=n%2
			var samples=[]
			var angle=randf_range(-.26,.26)
			var w=randf_range(48,130)
			var h=randf_range(46,105)
			var start=randf_range(0,TAU)
			var sweep=randf_range(4.95,6.8)
			var bow=randf_range(-.23,.23)
			var tip=randf_range(.28,.72)
			for j in 16:
				var t=j/15.0
				var v=Vector2.ZERO
				match id:
					0: v=Vector2(w*t,w*bow*sin(t*PI))
					1: v=Vector2(w*t,h*(1 if job==0 else -1)*(t/tip if t<tip else (1-t)/(1-tip)))
					2: v=Vector2.from_angle(start+t*sweep)*Vector2(w,h)*.5
					3:
						var vs=[Vector2.ZERO,Vector2(w,h*.07),Vector2(w*.08,h*.94),Vector2(w,h)]
						var k=mini(2,j/5)
						v=vs[k].lerp(vs[k+1],3*t-k)
				samples.append(v.rotated(angle)+Vector2(randf_range(-3,3),randf_range(-3,3)))
			if n%4<2: samples.reverse()
			var got=R.gesture(samples,job)
			if got==id: count+=1
			elif got!=-1: errors+=1
		print("Shape ",id," correct ",count," / 100")
	print("Mistaken for another skill ",errors)
	quit()
