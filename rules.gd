extends RefCounted
const CLASSES=["Cung thủ","Kiếm sư"]
# Baseline 100 HP, 10% damage reduction and 260 px/s.
const HP=[450,500]
const SPEED=[310,286]
const PUSH_RANGE=510.0
const RECOIL=165.0
const KNOCKBACK=145.0
const ARMOR=[8,25]
const HOLD=[5.0,8.0]
const COST=[15,25,30,40]
const DRAW=[0.2,0.3,0.4,0.7]
const BOT_DRAW=[0.3,0.4,0.5,0.8]
const BASIC=["Tên thường · 12 sát thương, rơi nhẹ từ 560 px","Chém gần · 18 sát thương, phá tên thường trong 0,16 s đầu"]
const SKILLS=[["Bắn lùi","Mưa tên","Bẫy dây mực","Tên xuyên phá"],["Kiếm khí","Lướt chém","Phản đòn","Liên hoàn trảm"]]
const INFO=[
 ["Bắn lùi · Tầm 510 px, bật lùi 165 px, đẩy địch 145 px, ngắt lướt, gây 18 sát thương.",
 "Mưa tên rải thảm · Bắn 5 tên hình quạt, mỗi tên gây 9 sát thương.",
 "Bẫy dây mực · Đặt trên sàn trong 6 s. Trói 1,2 s, vẫn có thể đỡ và đánh.",
 "Mũi tên xuyên phá · Ngắm đỏ 0,3 s rồi bắn xuyên phản đòn, gây 58 sát thương."],
 ["Kiếm khí xung kích · Phóng thẳng 480 px, gây 24 sát thương.",
 "Lướt chém xuyên phá · Lướt tối đa 340 px, miễn tên thường, gây 32 sát thương.",
 "Bức tường kiếm · Phản tên trong 0,8 s. Phản thành công tăng 20% tốc chạy 1,5 s.",
 "Liên hoàn trảm · Nhấp gần địch trong 380 px. Chém 3 × 14, làm chậm 40% trong 1,5 s."]]
const CAP=998.4 # 78% of the logical 1280 px view

# Equal arc-length samples tame inconsistent mouse event rates and small hooks.
static func samples(points):
	var line=Curve2D.new()
	for v in points:
		if not line.point_count or v.distance_to(line.get_point_position(line.point_count-1))>1.0:
			line.add_point(v)
	var out=PackedVector2Array()
	if line.point_count<2 or line.get_baked_length()<26: return out
	for i in 33: out.append(line.sample_baked(line.get_baked_length()*i/32.0))
	var copy=out.duplicate()
	for i in range(1,32):
		out[i]=(copy[i-1]+copy[i]*2+copy[i+1])*.25
	return out

static func gesture(points,job=0):
	var pts=samples(points)
	if pts.is_empty(): return -1
	var box=Rect2(pts[0],Vector2.ZERO)
	var length=0.0
	for i in range(1,33):
		box=box.expand(pts[i])
		length+=pts[i].distance_to(pts[i-1])
	var size=box.size
	var delta=pts[-1]-pts[0]
	if max(size.x,size.y)<21 or length<24: return -1
	# Test bowing relative to the chord so tilted strokes can still be horizontal.
	var bend=0.0
	for v in pts: bend=max(bend,abs(delta.normalized().cross(v-pts[0])))
	if abs(delta.x)>size.x*.78 and abs(delta.y)<abs(delta.x)*.66 and bend<abs(delta.x)*.265 and delta.length()>length*.775:
		return 0
	if min(size.x,size.y)<12: return -1
	var path=PackedVector2Array()
	for v in pts: path.append((v-box.position)/size)
	# Recognize open ellipses in either direction. A Z or a scribble crosses the center.
	var winding=0.0
	var inner=0
	var center=Vector2(.5,.5)
	for i in range(1,33):
		winding+=(path[i-1]-center).angle_to(path[i]-center)
		if path[i].distance_to(center)<.235: inner+=1
	if abs(winding)>4.55 and abs(winding)<8.6 and inner<=2 and delta.length()<length*.32:
		return 2
	# Either end can be the starting point. Check for a real reversal across the Z.
	if path[0].y>path[-1].y: path.reverse()
	if path[0].y<.42 and path[-1].y>.58 and path[0].x<.52 and path[-1].x>.48:
		var right=0.0
		for i in range(2,30):
			if path[i].y<.44: right=max(right,path[i].x)
			if path[i].y>.56 and right-path[i].x>.42: return 3
	# Measure each arm independently, accepting unequal arms and rounded tips.
	if path[0].x>path[-1].x: path.reverse()
	if job==1:
		for i in 33: path[i]=Vector2(path[i].x,1-path[i].y)
	if path[-1].x-path[0].x>.61 and max(path[0].y,path[-1].y)<.58:
		var tip=0
		for i in 33:
			if path[i].y>path[tip].y: tip=i
		if tip>=5 and tip<=27 and path[tip].x>.12 and path[tip].x<.88:
			var err=0.0
			for i in 33:
				var end=path[0] if i<tip else path[-1]
				err+=path[i].distance_to(Geometry2D.get_closest_point_to_segment(path[i],path[tip],end))
			if err/33<.175: return 1
	if job==1:
		var shapes=[[[50,100],[50,0],[0,45],[50,0],[100,45]],[[50,100],[50,0],[100,45],[50,0],[0,45]],[[0,50],[100,50],[55,0],[100,50],[55,100]],[[0,50],[100,50],[55,100],[100,50],[55,0]]]
		for shape in shapes:
			var exact=[]
			for pair in shape: exact.append(Vector2(pair[0],pair[1]))
			var ref=samples(exact)
			for direction in 2:
				var err=0.0
				for i in 33:
					err+=ref[i].distance_to((pts[i]-box.position)/size*100)
				if err/33<21: return 1
				ref.reverse()
	return -1
