extends RefCounted
const CLASSES=["Cung thủ","Kiếm sư","Họa sư"]
const HP=[450,500,445]
const SPEED=[310,280,295]
const ARMOR=[9,18,12]
const HOLD=[5.0,8.0,6.0]
const PUSH_RANGE=510.0
const RECOIL=165.0
const KNOCKBACK=145.0
# Preserve Z index from v0.7. UI order is — ^ O S Z.
const ORDER=[0,1,2,4,3]
const COST=[15,25,30,40,25]
const DRAW=[0.2,0.3,0.4,0.7,0.5]
const BOT_DRAW=[0.3,0.4,0.5,0.8,0.6]
const ORB=40
const FAR=12
const BOMB=45
const RADIUS=142
const PULL=112
const SLOW_TIME=1.5
const BLADE=16
const WIND=21
const SHOT=16
const BASIC=["Tên thường · Tầm 998 px, rơi nhẹ sau 560 px.","Chém gần · Phá tên thường nếu căn đúng nhịp.","Đạn mực · 610 px/s, gây 40 sát thương đến 320 px, xa hơn gây 12."]
const SKILLS=[["Bắn lùi","Mưa tên","Bẫy dây mực","Tên xuyên phá","Dây neo"],["Kiếm khí trảm","Lướt chém","Vòng phản đòn","Liên hoàn trảm","Gió hất tung"],["Tường mực","Bóng mực","Hố trọng lực","Ấn chú nổ","Bắt chước"]]
const INFO=[
 ["Bật lùi 165 px, đẩy địch 145 px và ngắt lướt. Tầm 510 px, gây 18 sát thương.",
 "Bắn 4 tên hình quạt, mỗi tên gây 9 sát thương. Dọn bóng mực.",
 "Bẫy ẩn tồn tại 6 s, trói 1,2 s. Địch vẫn có thể xoay, bắn hoặc đỡ.",
 "Ngắm đỏ 0,3 s rồi bắn xuyên tường và phản đòn, gây 58 sát thương.",
 "Móc mép sân, bục hoặc địch để bay tới. Nếu móc trúng tường mực, kéo sập tường."],
 ["Phóng kiếm khí 480 px, gây 24 sát thương. Cắt tường, bẫy và xuyên bóng.",
 "Lướt tối đa 340 px trong 0,25 s, miễn tên thường và mưa tên. Gây 32 sát thương.",
 "Phản đạn và phép bay trong 0,7 s. Phản thành công tăng tốc chạy 20% trong 1,5 s.",
 "Nhấp gần địch trong 380 px. Chớp ra sau, 3 × 14 sát thương và ngắt nét vẽ.",
 "Quét 230 px phía trước, xóa bẫy và hố. Kéo và hất tung, gây 21 sát thương."],
 ["Đặt tường 4 s ở điểm chọn, chặn đạn thường và đường lao tới.",
 "Bóng đuổi địch 3 s. Chạm hoặc trúng đòn sẽ nổ, làm chậm 35% trong 1,5 s.",
 "Xoáy 2,5 s hút địch và bẻ đường đạn thường. Lướt chém bỏ qua lực hút.",
 "Nổ sau 0,6 s tại chân địch, bán kính 142 px, gây 45 sát thương. Không thể phản đòn.",
 "Sóng chạm chiêu hoặc bẫy sẽ chép chiêu vào ô trống. Không chép đánh thường."]]
const CAP=998.4
static func owner(job,id): return int((id-10)/5) if id>=10 else job
static func skill(id): return id%5 if id>=10 else id
static func title(job,id): return SKILLS[owner(job,id)][skill(id)]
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
	var area=0.0
	for i in 33: area+=path[i].cross(path[(i+1)%33])
	if abs(winding)>4.15 and abs(winding)<8.6 and inner<=5 and abs(area)>.87 and path[0].distance_to(path[-1])<.79:
		return 2
	# Either end can be the starting point. Check for a real reversal across the Z.
	if path[0].y>path[-1].y: path.reverse()
	# Wide Z: the trailing bar can climb nearly to the height of the top bar.
	# Track both extrema before deciding whether the endpoints form a chevron.
	if size.x>size.y*1.4 and abs(path[0].x-path[-1].x)>.61:
		if path[0].x>path[-1].x: path.reverse()
		var peak=0
		for i in range(1,32):
			if path[i].x>path[peak].x: peak=i
			if path[peak].x-path[0].x>.23 and path[peak].x-path[i].x>.24 and path[-1].x-path[i].x>.32 and path[i].y-path[peak].y>.36:
				return 3
		if path[0].y>path[-1].y: path.reverse()
	# A quick S can look like a narrow hook with a long exit stroke.
	# Find the ordered turns, independent of which half contains the waist.
	if path[0].y<.39 and path[-1].y>.58 and path[-1].y-path[0].y>.47:
		var backtrack=0.0
		for i in range(1,33): backtrack+=max(0.0,path[i-1].y-path[i].y)
		if backtrack<.72:
			for sign_x in [1,-1]:
				var high=-2.0
				var start=path[0].x*sign_x
				var end=path[-1].x*sign_x
				var turn_y=0.0
				for i in range(1,32):
					var x=path[i].x*sign_x
					var y=path[i].y
					if x>high and y<.64:
						high=x
						turn_y=y
					if y<.44 or y-turn_y<.18: continue
					var entry=high-start
					var waist=high-x
					var tail=end-x
					if sign_x==1 and waist>.24 and entry>.19 and tail>.29: return 3
					if sign_x==1 and waist>.67 and entry>.39 and tail>.075 and y>.75: return 3
					if sign_x==-1 and waist>.095 and entry>.12 and tail>.24: return 4
					if sign_x==-1 and waist>.075 and entry>-.01 and tail>.54 and end-start>.32 and y>.64: return 4
	# Either chevron orientation is accepted. A check mark may have a vertical arm.
	# Measure each arm independently, accepting unequal arms and rounded tips.
	if path[0].x>path[-1].x: path.reverse()
	if path[0].y+path[-1].y>1.0:
		for i in 33: path[i]=Vector2(path[i].x,1-path[i].y)
	if path[-1].x-path[0].x>.61 and max(path[0].y,path[-1].y)<.58:
		var tip=0
		for i in 33:
			if path[i].y>path[tip].y: tip=i
		if tip>=4 and tip<=28:
			var err=0.0
			for i in 33:
				var end=path[0] if i<tip else path[-1]
				err+=path[i].distance_to(Geometry2D.get_closest_point_to_segment(path[i],path[tip],end))
			if err/33<.175: return 1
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
