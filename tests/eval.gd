extends SceneTree
const L=preload("res://league.gd")
func _initialize():
	var args=OS.get_cmdline_user_args()
	var i=int(args[0])
	var n=int(args[1])
	var base=int(args[2])
	var file=FileAccess.open(args[3],FileAccess.WRITE)
	var q=[{},{}]
	if i<0:
		for t in n:
			seed(base+t)
			var pair=L.ROTATION[t%9]
			var result=L.play(pair[0],pair[1],q,true)
			file.store_line("%d,%d,%d,%d,%.3f,%d,%d"%[base+t,pair[0],pair[1],result[0],result[1],result[2],result[3]])
		FileAccess.open(args[4],FileAccess.WRITE).store_var(q)
	else:
		if args.size()>4: q=FileAccess.open(args[4],FileAccess.READ).get_var()
		for t in n:
			seed(base+t)
			var k=L.PAIRS[i][t%2]
			var j=L.PAIRS[i][1-t%2]
			var result=L.play(k,j,q,false)
			file.store_line("%d,%d,%d,%d,%.3f,%d,%d"%[base+t,k,j,result[0],result[1],result[2],result[3]])
	file.close()
	quit()
