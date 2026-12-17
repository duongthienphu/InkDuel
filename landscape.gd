extends Node2D
const BLACK=Color("262626")
const GRAPHITE=Color("686868")
const SHEET=Color("fcfcfc")

static func grid(canvas,rect):
	canvas.draw_rect(rect,SHEET)
	for i in range(0,int(rect.size.x),20):
		canvas.draw_line(rect.position+Vector2(i,0),rect.position+Vector2(i,rect.size.y),Color("dcdcdc") if i%100==0 else Color("eaeaea"),1.2,true)
	for i in range(0,int(rect.size.y),20):
		canvas.draw_line(rect.position+Vector2(0,i),rect.position+Vector2(rect.size.x,i),Color("dcdcdc") if i%100==0 else Color("eaeaea"),1.2,true)

func sketch(points,c=BLACK,w=2.0):
	var path=PackedVector2Array()
	for pair in points: path.append(Vector2(pair[0],pair[1]))
	draw_polyline(path,c,w,true)

func _draw():
	grid(self,Rect2(0,0,1280,720))
	for x in [48,52]: draw_line(Vector2(x,0),Vector2(x,720),Color("adadad"),1)
	for y in range(44,720,48):
		draw_circle(Vector2(23,y),7,BLACK,true,-1,true)
		draw_line(Vector2(0,y+4),Vector2(23,y),BLACK,6,true)
		draw_line(Vector2(0,y+3),Vector2(22,y-1),Color("bbbbbb"),2,true)
	if get_parent().screen!=2 or get_parent().duel!=0: return
	# Doodle in the upper margin.
	var path=Curve2D.new()
	path.add_point(Vector2(97,222),Vector2.ZERO,Vector2(90,60))
	path.add_point(Vector2(229,218),Vector2(-12,62),Vector2(9,-46))
	path.add_point(Vector2(193,230),Vector2(-27,-37),Vector2(42,56))
	path.add_point(Vector2(326,199),Vector2(-38,38))
	for i in range(0,int(path.get_baked_length())-9,16):
		draw_line(path.sample_baked(i),path.sample_baked(i+9),GRAPHITE,1.7,true)
	sketch([[311,180],[391,158],[351,219],[343,198],[311,180]])
	sketch([[343,198],[346,189],[391,158],[337,194],[338,211],[346,204]],BLACK,1.6)
	for i in 5:
		draw_line(Vector2(351+i*3,210-i*4),Vector2(352+i*3,215-i*4),GRAPHITE,1.2,true)
	for p in [Vector2(434,216),Vector2(1100,222),Vector2(1067,244),Vector2(681,168)]:
		draw_set_transform(p,.16,Vector2.ONE*(.65 if p.x<1100 else 1.1))
		sketch([[0,-14],[3,-3],[12,0],[3,3],[0,14],[-3,3],[-12,0],[-3,-3],[0,-14]],GRAPHITE,1.8)
	draw_set_transform(Vector2.ZERO)
