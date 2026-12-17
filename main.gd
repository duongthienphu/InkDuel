extends Node2D
const R=preload("res://rules.gd")
const Page=preload("res://landscape.gd")
const DARK=Color("161616")
const PAPER=Color.WHITE
const RED=Color("de3545")
const BLUE=Color("235deb")
const MUTED=Color("555555")
const RULE=Color("bcbcbc")
const LIGHT=Color("eeeeee")
const COLORS=[DARK,Color("393939"),MUTED,Color("818181"),Color("adadad"),Color("d7d7d7"),PAPER]
const PAD=Rect2(108,144,560,472)
const BASE=Vector2(388,522)
const Arena=preload("res://arena.gd")
const SAVE="user://duelist.cfg"
var screen=0
var job=0
var guide=false
var nick=""
var entry=LineEdit.new()
var strokes=[]
var pen=0
var width_id=1
var trace=[]
var hot=[]
var clock=0.0
var battle
var ink=100.0
var slots=[-1,-1,-1]
var hold=[0.0,0.0,0.0]
var slot=0
var mode=0
var note=""
var timer=0.0
var sound=[]
var bg=Page.new()

func _ready():
	bg.z_index=-1
	add_child(bg)
	add_child(entry)
	entry.position=Vector2(748,237)
	entry.size=Vector2(402,48)
	entry.max_length=12
	entry.placeholder_text="Nhập tên nhân vật"
	entry.add_theme_font_size_override("font_size",21)
	entry.add_theme_color_override("font_color",DARK)
	entry.add_theme_color_override("font_placeholder_color",MUTED)
	entry.add_theme_color_override("caret_color",DARK)
	for s in ["normal","focus"]:
		entry.add_theme_stylebox_override(s,style(PAPER,3,DARK if s=="focus" else RULE))
	for f in [400,720,175,85]:
		var player=AudioStreamPlayer.new()
		var stream=AudioStreamWAV.new()
		var data=PackedByteArray()
		for i in 2800:
			var t=i/22050.0
			var value=int(5800*sin(TAU*f*t*(1.0-2*t))*exp(-28*t))
			data.append(value&255)
			data.append((value>>8)&255)
		stream.format=AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate=22050
		stream.data=data
		player.stream=stream
		add_child(player)
		sound.append(player)
	load_profile()
	restore()
	switch(3)

func beep(i):
	sound[i].play()

func load_profile():
	var cfg=ConfigFile.new()
	if cfg.load(SAVE)==OK:
		nick=cfg.get_value("player","name","")
		strokes=cfg.get_value("player","ink",[])

func save_profile():
	var n=entry.text.strip_edges()
	if n=="": return notify("Nhập tên trước khi lưu.")
	var cfg=ConfigFile.new()
	cfg.set_value("player","name",n)
	cfg.set_value("player","ink",strokes)
	if cfg.save(SAVE)!=OK: return notify("Không thể lưu hồ sơ.")
	nick=n
	switch(3)

func switch(s):
	screen=s
	bg.queue_redraw()
	trace=[]
	guide=false
	timer=0
	entry.visible=s==0
	if s==0: entry.text=nick
	else: entry.release_focus()
	if s==2:
		mode=0
		reset()
	queue_redraw()

func reset():
	pending=-1
	winner=-1
	paused=false
	if duel: new_duel()
	else: battle=Arena.new(job,mode)
	ink=100
	slots=[-1,-1,-1]
	hold=[0.0,0.0,0.0]
	slot=0
	trace=[]
	timer=0

func notify(s):
	note=s
	timer=1.65

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:
			if guide: action("guide")
			elif trace.size(): trace=[]
			else: home()
		elif not entry.has_focus():
			if e.keycode==KEY_G: action("guide")
			elif screen==2 and not guide:
				if e.keycode==KEY_P and duel: action("pause")
				if paused or duel==2: return
				if e.keycode==KEY_R: reset()
				if winner>=0: return
				if e.keycode==KEY_SPACE: battle.player.jump()
				if not duel and e.keycode==KEY_T: action("counter")
				if e.keycode>=KEY_1 and e.keycode<=KEY_3: slot=e.keycode-KEY_1
		return
	if e is InputEventMouseMotion and trace.size():
		if (screen!=0 or PAD.grow(-9).has_point(e.position)) and trace[-1].distance_to(e.position)>2:
			trace.append(e.position)
		return
	if not e is InputEventMouseButton: return
	var p=e.position
	if e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
		for h in hot:
			if h[0].has_point(p):
				action(h[1])
				get_viewport().set_input_as_handled()
				return
	if guide: return
	if screen==0 and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed and PAD.grow(-9).has_point(p):
			entry.release_focus()
			trace=[p]
		elif not e.pressed and trace.size():
			var pts=PackedVector2Array()
			for q in trace: pts.append((q-BASE)/3.1)
			strokes.append([pts,COLORS[pen],[5,10,17][width_id]/3.1])
			trace=[]
	if screen!=2 or duel==2 or paused or winner>=0 or pending>=0: return
	if e.button_index==MOUSE_BUTTON_RIGHT:
		if e.pressed:
			trace=[p]
			started=battle.elapsed
		elif trace.size():
			trace.append(p)
			draw_request(R.gesture(trace,job))
			trace=[]
	elif e.pressed and not trace.size():
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: slot=posmod(slot-1,3)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: slot=(slot+1)%3
		if e.button_index==MOUSE_BUTTON_LEFT and p.y>110 and p.y<589: cast(p)

func action(a):
	beep(0)
	if a=="home" or a=="cancel": home()
	elif a=="train": launch(2)
	elif a=="duel": launch(1)
	elif a=="practice": launch(0)
	elif a=="pause" and (winner<0 or duel==2):
		paused=not paused
		trace=[]
	elif a=="speed": speed=.25 if speed==4 else speed*2
	elif a.begins_with("color"): pen=int(a.right(1))
	elif a.begins_with("size"): width_id=int(a.right(1))
	elif a.begins_with("slot"): slot=int(a.right(1))
	elif a=="guide":
		guide=not guide
		trace=[]
		entry.visible=screen==0 and not guide
		timer=0
	elif a=="undo": strokes.pop_back()
	elif a=="clear": strokes=[]
	elif a=="save": save_profile()
	
	elif a=="edit": switch(0)
	elif a=="archer": job=0
	elif a=="sword": job=1
	elif a=="start": switch(2)
	elif a=="back": switch(1)
	elif a=="reset": reset()
	elif a=="counter" and not duel:
		mode=(mode+1)%Arena.MODES.size()
		reset()
		notify("Bài tập · "+Arena.MODES[mode])

func load_skill(i):
	if i<0: return notify("Thử vẽ —, "+("V" if job==0 else "^")+", O hoặc Z.")
	if not slots.has(-1): return notify("Đã đầy cả ba ô.")
	if ink<R.COST[i]: return notify("Chưa đủ mực.")
	var dest=slot
	while slots[dest]!=-1: dest=(dest+1)%3
	ink-=R.COST[i]
	slots[dest]=i
	hold[dest]=R.HOLD[job]
	beep(1)
	notify("Ô %d   ·   %s"%[dest+1,R.SKILLS[job][i]])

func cast(p):
	var reason=battle.cast(battle.player,battle.enemy,slots[slot],p)
	if reason!="":
		if reason!="Chưa thể ra đòn.": notify(reason)
		return
	slots[slot]=-1
	hold[slot]=0
	timer=0

const Brain=preload("res://brain.gd")
const OLD_DATA="user://dojo.cfg"
var DATA=ProjectSettings.globalize_path("res://dojo.cfg") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join("dojo.cfg")
var blocked_save=false
var duel=0 # 0 practice, 1 player vs bot, 2 self-play
var brains=[]
var stats={"wins":[0,0,0],"q":[{},{}],"steps":0,"history":[]}
var paused=false
var fraction=0.0
var speed=1.0
var winner=-1
var rest=0.0
var round_no=1
var save_error=false
var pending=-1
var wait_draw=0.0
var started=0.0

func restore():
	var source=DATA
	if not FileAccess.file_exists(source):
		if not FileAccess.file_exists(OLD_DATA):
			persist()
			return
		source=OLD_DATA
	var file=ConfigFile.new()
	var raw=null
	if file.load(source)==OK:
		raw=file.get_value("training","data",null)
		if raw is PackedByteArray: raw=bytes_to_var(raw)
	if raw is Dictionary and raw.has_all(["wins","steps","history","q"]):
		stats=raw
		if source!=DATA: persist()
	else:
		blocked_save=true
		save_error=true
		push_error("Không đọc được dữ liệu AI. Giữ nguyên tệp "+source)

func persist():
	if blocked_save: return
	var file=ConfigFile.new()
	file.set_value("training","data",var_to_bytes(stats))
	var tmp=DATA+".tmp"
	save_error=file.save(tmp)!=OK
	if not save_error: save_error=DirAccess.rename_absolute(tmp,DATA)!=OK
	if save_error: push_error("Không ghi được "+DATA)

func home():
	if screen==0:
		strokes=[]
		nick=""
		load_profile()
	duel=0
	speed=1.0
	fraction=0.0
	paused=false
	switch(3)

func launch(n):
	duel=n
	speed=1.0
	fraction=0.0
	paused=false
	switch(2 if n==2 else 1)

func new_duel():
	round_no=stats.wins[0]+stats.wins[1]+stats.wins[2]+1 if duel==2 else 1
	if duel==2: job=(round_no-1)%2
	battle=Arena.new(job,-1)
	brains=[Brain.new(stats.q[0],duel==2),Brain.new(stats.q[1],duel==2)]
	winner=-1
	rest=0
	paused=false

func observe(f,ids,times):
	var threat=false
	for j in 3:
		if ids[j] in [1,3] and times[j]>.18: threat=true
	return {"hp":f.hp,"pos":f.pos,"body":f.body(),"slots":ids.duplicate(),"hold":times.duplicate(),"guard":f.guard,"threat":threat}

func finish_round():
	var f=battle.player
	var b=battle.enemy
	winner=2 if f.hp==b.hp else (0 if f.hp>b.hp else 1)
	rest=1.7
	if duel!=2: return
	var reward=0 if winner==2 else (2 if winner==0 else -2)
	brains[0].finish(f,observe(b,brains[1].slots,brains[1].hold),reward)
	brains[1].finish(b,observe(f,brains[0].slots,brains[0].hold),-reward)
	stats.wins[winner]+=1
	for j in 2:
		stats.q[j]=brains[j].table
		stats.steps+=brains[j].updates
	stats.history.push_front(winner)
	if stats.history.size()>10: stats.history.pop_back()
	persist()

func duel_tick(dt,d):
	var f=battle.player
	var b=battle.enemy
	var opponent=observe(b,brains[1].slots,brains[1].hold)
	var first=observe(f,slots,hold)
	if duel==2:
		first=observe(f,brains[0].slots,brains[0].hold)
		brains[0].step(dt,battle,f,b,opponent)
		d=brains[0].direction
	brains[1].step(dt,battle,b,f,first)
	battle.tick(dt,d,brains[1].direction)
	if f.hp<=0 or b.hp<=0 or battle.elapsed>=60: finish_round()

func simulate(dt):
	if winner>=0:
		if duel==2:
			rest-=dt
			if rest<=0: reset()
		return
	for j in 3:
		if slots[j]>=0:
			hold[j]-=dt
			if hold[j]<=.00001:
				hold[j]=0
				slots[j]=-1
	ink=min(100,ink+9*dt)
	if pending>=0:
		wait_draw-=dt
		if wait_draw<=.00001:
			load_skill(pending)
			pending=-1
	var d=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	if duel!=2 and battle.player.cd<=0: battle.player.face=1 if get_local_mouse_position().x>=battle.player.pos.x else -1
	if duel: duel_tick(dt,d)
	else: battle.tick(dt,d)
	if battle.audio>=0:
		if speed==1: beep(battle.audio)
		battle.audio=-1
	if battle.message!="":
		if duel!=2: notify(battle.message)
		battle.message=""
	if duel==0 and battle.player.hp<=0:
		reset()
		notify("Đã hồi sinh · Sân tập đặt lại.")

func tick(dt):
	fraction+=speed
	var steps=int(fraction)
	fraction-=steps
	for j in steps:
		simulate(dt)
		if winner>=0 and duel!=2: break

func draw_request(i):
	if i<0 or ink<R.COST[i] or not slots.has(-1):
		load_skill(i)
		return
	wait_draw=R.DRAW[i]-(battle.elapsed-started)
	if wait_draw>.00001:
		pending=i
		timer=0
	else: load_skill(i)

func _physics_process(dt):
	if screen==2 and not guide and not paused: tick(dt)

func _process(dt):
	if not guide:
		clock+=dt
		timer-=dt
	queue_redraw()

func style(c,r=8,edge=null):
	var b=StyleBoxFlat.new()
	b.bg_color=c
	b.set_corner_radius_all(r)
	if edge!=null:
		b.set_border_width_all(2)
		b.border_color=edge
	return b

func box(x,y,w,h,c=PAPER,r=8,edge=null):
	draw_style_box(style(c,r,edge),Rect2(x,y,w,h))

func txt(x,y,s,sz=18,c=DARK,w=-1):
	draw_string(ThemeDB.fallback_font,Vector2(x,y),str(s),HORIZONTAL_ALIGNMENT_CENTER if w>0 else HORIZONTAL_ALIGNMENT_LEFT,w,sz,c)

func button(x,y,w,h,label,key,c=DARK,sz=17):
	var rect=Rect2(x,y,w,h)
	hot.append([rect,key])
	var over=rect.has_point(get_local_mouse_position())
	var filled=c==DARK
	if over: filled=not filled
	if filled: box(x+3,y+3,w,h,Color("aaaaaa"),4)
	box(x,y,w,h,DARK if filled else PAPER,4,DARK)
	txt(x,y+h*.5+sz*.34,label,sz,PAPER if filled else DARK,w)

func card(x,y,w,h,selected=true):
	box(x+5,y+5,w,h,DARK if selected else RULE,5)
	box(x,y,w,h,PAPER,5,DARK if selected else RULE)

func line(a,b,c,w):
	draw_line(a,b,c,w,true)
	draw_circle(a,w*.5,c)
	draw_circle(b,w*.5,c)

func symbol(p,i,c,sz=13,k=-1):
	if k<0: k=job
	if i==0: line(p-Vector2(sz,0),p+Vector2(sz,0),c,3)
	elif i==1:
		var y=sz*.73*(1 if k==0 else -1)
		line(p-Vector2(sz,y),p+Vector2(0,y),c,3)
		line(p+Vector2(0,y),p+Vector2(sz,-y),c,3)
	elif i==2: draw_arc(p,sz*.86,0,TAU,42,c,3,true)
	elif i==3:
		var a=Vector2(sz*.85,sz*.73)
		var b=Vector2(a.x,-a.y)
		draw_polyline([p-a,p+b,p-b,p+a],c,3,true)

func paint(pts,c,w):
	if pts.size()>1: draw_polyline(pts,c,w,true)
	for p in pts: draw_circle(p,w*.5,c)

func hero(at,sc,dir,k,moving=false,attacking=0.0,airborne=false,custom=true):
	draw_set_transform(at,0,Vector2(dir*sc,sc))
	if not airborne: draw_ellipse_shadow(34)
	var step=sin(clock*15) if moving else 0.0
	var sway=0 if k<0 else sin(clock*3)*1.4-abs(step)*3
	var hip=Vector2(0,-34+sway)
	for f in [-1,1]:
		var foot=Vector2(f*(17+step*14),-3-min(0,f*step)*-9)
		var knee=hip.lerp(foot,.52)+Vector2(4+abs(step)*4,0)
		line(hip,knee,DARK,7)
		line(knee,foot,DARK,6)
		line(foot,foot+Vector2(5,0),DARK,6)
	draw_set_transform(at+Vector2(0,sway*sc),0,Vector2(dir*sc,sc))
	line(Vector2(0,-34),Vector2(0,-68),DARK,10)
	var a=Vector2(0,-62)
	if k>=0:
		var flap=sin(clock*7)*4
		draw_colored_polygon([a,a+Vector2(-24,-6),a+Vector2(-48,flap),a+Vector2(-36,flap+3),a+Vector2(-41,flap+9),a+Vector2(-23,3),a+Vector2(0,8)],MUTED)
	draw_circle(Vector2(0,-81),16,DARK,true,-1,true)
	line(Vector2(5,-81),Vector2(11,-82),PAPER,2.5)
	if k<0:
		for f in [-1,1]:
			line(a,Vector2(f*21,-49),DARK,6)
			line(Vector2(f*21,-49),Vector2(f*32,-31),DARK,6)
	elif k==0:
		var grip=Vector2(38,-59)
		line(a,grip,DARK,6)
		var pull=Vector2(2+attacking*21,-60)
		line(a,Vector2(-17,-52),DARK,6)
		line(Vector2(-17,-52),pull,DARK,5)
		draw_arc(Vector2(4,-59),34,-1.14,1.14,32,DARK,4,true)
		draw_polyline([Vector2(18,-90),pull,Vector2(18,-28)],DARK,1.5,true)
		line(pull,Vector2(52,-60),DARK,1.8)
		draw_colored_polygon([Vector2(56,-60),Vector2(46,-64),Vector2(46,-56)],DARK)
	else:
		var hand=Vector2(21+attacking*10,-46)
		line(a,Vector2(-13,-45),DARK,6)
		line(Vector2(-13,-45),Vector2(5,-43),DARK,6)
		line(a,hand,DARK,7)
		var u=Vector2.from_angle(-1.02+attacking*1.62)
		var n=u.orthogonal()
		line(hand-u*10,hand+u*54,DARK,6)
		line(hand+u*9,hand+u*54,PAPER,2)
		line(hand+u*7+n*8,hand+u*7-n*8,MUTED,4)
	# Render old colored accessories in graphite without changing saved data.
	for stroke in (strokes if custom else []):
		var shade=stroke[1].get_luminance()
		paint(stroke[0],Color(shade,shade,shade),stroke[2])
	draw_set_transform(Vector2.ZERO)

func draw_ellipse_shadow(sz):
	var pts=PackedVector2Array()
	for i in 32: pts.append(Vector2.from_angle(TAU*i/32)*Vector2(sz,sz*.18))
	draw_colored_polygon(pts,Color("00000027"))

func _draw():
	hot=[]
	if screen in [0,1]:
		button(75,29,154,44,"Sổ tay   [G]","guide")
		txt(250,60,"INK  /  DUEL",25,DARK)
		button(1040,30,160,42,"Menu   [Esc]","home",MUTED)
	if screen==3: menu()
	elif screen==0: editor()
	elif screen==1: select_job()
	else: field()
	if trace.size():
		paint(trace,COLORS[pen] if screen==0 else BLUE,[5,10,17][width_id] if screen==0 else 6)
	if screen==2 and pending>=0 and winner<0:
		box(466,537,348,39,DARK)
		txt(466,563,"Đang vẽ  ·  %s   %.1f s"%[R.SKILLS[job][pending],wait_draw],17,PAPER,348)
	elif timer>0 and (screen!=2 or winner<0):
		var y=539 if screen==2 else 659
		box(394,y,492,40,DARK)
		txt(394,y+27,note,17,PAPER,492)
	if guide:
		hot=[]
		manual()

func editor():
	card(76,102,1120,536)
	Page.grid(self,PAD)
	draw_rect(PAD,DARK,false,2)
	txt(130,178,"KHUNG VẼ",15,MUTED)
	txt(502,178,"%d nét vẽ"%strokes.size(),15,MUTED,144)
	hero(BASE,3.1,1,-1)
	txt(108,591,"Giữ chuột trái và vẽ trực tiếp lên nhân vật.",17,MUTED,560)
	txt(748,157,"01    /    HỒ SƠ CỤC BỘ",16,DARK)
	txt(748,205,"Tạo nhân vật" if nick=="" else "Sửa nhân vật",35)
	txt(748,325,"Màu mực",19)
	for i in COLORS.size():
		var p=Vector2(770+i*58,361)
		draw_circle(p,22,DARK if pen==i else RULE,true,-1,true)
		draw_circle(p,19,PAPER,true,-1,true)
		draw_circle(p,16,COLORS[i],true,-1,true)
		hot.append([Rect2(p-Vector2(23,23),Vector2(46,46)),"color"+str(i)])
	txt(748,423,"Cỡ nét",18)
	for i in 3:
		var p=Vector2(925+i*80,416)
		box(p.x-33,396,66,40,DARK if i==width_id else LIGHT)
		line(p-Vector2(11,0),p+Vector2(11,0),PAPER if i==width_id else DARK,[5,10,17][i])
		hot.append([Rect2(p-Vector2(33,20),Vector2(66,40)),"size"+str(i)])
	button(748,456,192,42,"Hoàn tác","undo",MUTED)
	button(958,456,192,42,"Xóa nét vẽ","clear",MUTED)
	txt(748,533,"Phụ kiện không làm thay đổi vùng trúng đòn.",16,MUTED)
	if nick!="": button(748,557,94,52,"Hủy","cancel")
	var diff=110 if nick!="" else 0
	button(748+diff,557,402-diff,52,"Lưu nhân vật  →","save",DARK,19)

func select_job():
	txt(0,126,"Chọn hệ chiến đấu",39,DARK,1280)
	for i in 2:
		var x=124+i*528
		var c=DARK
		card(x,163,504,376,i==job)
		hot.append([Rect2(x,163,504,376),"archer" if i==0 else "sword"])
		draw_circle(Vector2(x+119,322),89,LIGHT)
		hero(Vector2(x+111,407),1.76,1,i)
		txt(x+222,218,R.CLASSES[i],31,c)
		txt(x+222,251,"Tầm xa  /  Giữ 5 giây" if i==0 else "Cận chiến  /  Giữ 8 giây",17,MUTED)
		for j in 3:
			var val=[R.HP[i],R.SPEED[i],R.ARMOR[i]][j]
			txt(x+222,295+45*j,["Máu","Tốc độ","Phòng thủ"][j],16)
			txt(x+386,295+45*j,str(val)+[""," px/s","%"][j],16,c)
			box(x+222,304+45*j,235,6,LIGHT,3)
			box(x+222,304+45*j,235.0*val/[500,320,30][j],6,RED if j==0 else c,3)
		for j in 4:
			symbol(Vector2(x+24+j*116,448),j,BLUE,8,i)
			txt(x+38+j*116,453,R.SKILLS[i][j],13)
		button(x+21,477,462,44,"Đã chọn" if job==i else "Chọn "+R.CLASSES[i],"archer" if i==0 else "sword",c if job==i else MUTED)
	card(124,563,1032,85)
	txt(157,612,nick if nick else "Khách",22,DARK)
	txt(420,614,"ĐẤU BOT" if duel else "LUYỆN TẬP",17,MUTED,290)
	button(783,579,345,52,"Đấu bot   →" if duel==1 else "Vào sân tập   →","start",DARK,21)

func dummy(f):
	draw_set_transform(f.pos,f.flash*.9 if f.hp>0 else 1.4)
	draw_ellipse_shadow(46)
	line(Vector2(-29,-4),Vector2(29,-4),DARK,9)
	line(Vector2(0,-5),Vector2(0,-88),DARK,12)
	line(Vector2(-43,-62),Vector2(43,-62),DARK,12)
	draw_circle(Vector2(0,-91),14,DARK)
	for i in 4: draw_circle(Vector2(0,-54),29-7*i,[DARK,PAPER,DARK,PAPER][i],true,-1,true)
	draw_circle(Vector2(0,-54),5,DARK)
	if f.flash>0: draw_circle(Vector2(0,-54),31,Color(1,.2,.2,f.flash*4))
	draw_set_transform(Vector2.ZERO)
	var x=clamp(f.pos.x-94,65,1080)
	var y=f.pos.y-164
	box(x,y,188,44,PAPER,4,DARK)
	txt(x,y+21,"Bù nhìn   %d / 500"%f.hp,16,DARK,188)
	box(x+9,y+29,170,6,LIGHT)
	if f.hp>0: box(x+9,y+29,170*f.hp/500.0,6,RED)

func status(f):
	var c=f.body()
	if f.charge>0:
		line(c,c+f.aim*R.CAP,RED,2)
		draw_circle(c,10+f.charge*40,RED,false,3,true)
	if f.guard>0:
		draw_arc(c,70,0,TAU,64,Color("235deb50"),2,true)
		for j in 4:
			var a=clock*10+j*PI/2
			draw_arc(c,70,a,a+1,16,BLUE,4,true)
			var u=Vector2.from_angle(a)
			line(c+u*64,c+u*76,BLUE,3)
	if f.root>0:
		for j in 3: draw_arc(f.pos-Vector2(0,j*9),20,0,TAU,24,BLUE,2,true)
	var label=""
	if f.boost>0: label="Tăng tốc %.1f"%f.boost
	if f.slow>0: label="Chậm 40%% · %.1f"%f.slow
	if f.root>0: label="Trói · %.1f"%f.root
	if label!="":
		var x=clamp(f.pos.x-68,59,1130)
		box(x,f.pos.y+6,136,25,BLUE,3)
		txt(x,f.pos.y+24,label,14,PAPER,136)

func field():
	var f=battle.player
	var b=battle.enemy
	for t in battle.traps:
		draw_circle(t.p,48,Color("235deb12"))
		draw_arc(t.p,48,0,TAU*t.life/6,60,Color("235deb90"),2,true)
		txt(t.p.x-40,t.p.y+6,"%.1f"%t.life,15,BLUE,80)
	if job==1 and slots[slot]==3:
		draw_arc(f.body(),380,0,TAU,128,Color("235deb55"),2,true)
		if f.body().distance_to(b.body())<=380: draw_circle(b.body(),68,BLUE,false,2,true)
	if job==0 and slots[slot]==2:
		draw_circle(get_local_mouse_position().clamp(Arena.FIELD.position,Arena.FIELD.end),48,BLUE,false,2,true)
	if duel: duelist(b,1)
	else: dummy(b)
	if f.height>0 and not duel:
		draw_set_transform(f.pos)
		draw_ellipse_shadow(34)
		draw_set_transform(Vector2.ZERO)
	if duel: duelist(f,0)
	else: hero(f.pos-Vector2(0,f.height),1,f.face,job,f.walking and f.height<=0,sin(PI*min(f.cd,.34)/.34),f.height>0)
	status(b)
	status(f)
	for a in battle.arrows:
		var u=a.vel.normalized()
		if a.kind=="wave":
			draw_arc(a.p-u*45,52,u.angle()-.72,u.angle()+.72,25,BLUE,7,true)
		else:
			line(a.p-u*(162 if a.kind=="rail" else 45),a.p,DARK if a.kind=="normal" else BLUE,7 if a.kind=="rail" else 4)
			line(a.p-u*22,a.p,PAPER,1.5)
			draw_colored_polygon([a.p+u*6,a.p-u*8+u.orthogonal()*6,a.p-u*8-u.orthogonal()*6],DARK)
	for e in battle.effects:
		var t=e[2]/e[4]
		var c=Color(BLUE,t)
		var v=e[3]
		match e[0]:
			"hit": txt(clamp(e[1].x+(52 if duel and e[1].x<1150 else (-98 if duel else 0)),60,1220),e[1].y-46*(1-t),"−"+str(v),24,RED)
			"bind": draw_arc(e[1],v*(1-.7*t),0,TAU,32,c,5,true)
			"dash": line(e[1],v,c,13*t)
			"cut": draw_arc(e[1],v[1]*(1-.25*t),v[0]-1.35,v[0]+1.35,64,c,9,true)
	if duel:
		duel_hud()
		if duel==2 or winner>=0 or paused: return
	else: practice_hud()
	player_slots()

func practice_hud():
	var f=battle.player
	card(70,22,1184,84)
	button(84,39,124,48,"Sổ tay [G]","guide")
	txt(229,55,nick if nick else "Khách",18)
	txt(229,82,R.CLASSES[job]+"   /   Giáp %d%%"%R.ARMOR[job],15,MUTED)
	for j in 2:
		var val=f.hp if j==0 else int(ink)
		var cap=R.HP[job] if j==0 else 100
		txt(452,53+30*j,("HP  " if j==0 else "Mực  ")+"%d/%d"%[val,cap],15)
		box(564,42+30*j,159,12,LIGHT,2)
		if val>0: box(564,42+30*j,159.0*val/cap,12,[RED,DARK][j],2)
	txt(755,54,"Tổng sát thương   %d"%battle.total,16)
	txt(755,81,"Trúng đích   %d"%battle.impacts,16,MUTED)
	button(975,40,120,48,"Đặt lại R","reset",MUTED)
	button(1108,40,130,48,"Đổi hệ","back")
	button(949,127,304,40,"[T]   "+Arena.MODES[mode]+"    →","counter",DARK if mode else MUTED)
	button(75,127,128,40,"Menu  [Esc]","home",MUTED)

func player_slots():
	card(70,589,1184,111)
	for j in 3:
		var x=85+j*163
		var active=slot==j
		var fg=PAPER if active else DARK
		box(x,603,152,83,DARK if active else PAPER,4,DARK if active else RULE)
		hot.append([Rect2(x,603,152,83),"slot"+str(j)])
		txt(x+12,627,"Ô "+str(j+1),14,fg)
		var id=slots[j]
		if id>=0:
			var c=Color("82b5ff") if active else BLUE
			symbol(Vector2(x+127,623),id,c,10)
			txt(x+53,628,"%.1f s"%hold[j],15,c)
			box(x+10,673,132*hold[j]/R.HOLD[job],4,c,2)
		txt(x+12,659,"Đánh thường" if id<0 else R.SKILLS[job][id],16,fg)
	for j in 4:
		var x=588+j*161
		symbol(Vector2(x+10,626),j,BLUE,10)
		txt(x+30,632,R.SKILLS[job][j],15)
		txt(x+30,654,"%d mực · %.1fs"%[R.COST[j],R.DRAW[j]],13,MUTED)
	txt(573,685,"Giữ phải vẽ   /   Cuộn đổi ô   /   Trái dùng chiêu   /   WASD di chuyển   /   Space nhảy",14,MUTED,670)

func manual():
	draw_rect(Rect2(0,0,1280,720),Color("111111aa"))
	card(85,32,1110,650)
	txt(125,86,"Sổ tay võ đường",32)
	button(991,51,161,45,"Đóng   [G]","guide")
	txt(125,127,"Giữ chuột phải vẽ một nét. Tự nạp vào ô trống từ ô đang chọn. Cuộn hoặc nhấn 1–3, nhấp trái để dùng.",17)
	txt(125,155,"Ô trống đánh thường. Mực hồi 9/s. Hết giờ mất chiêu. Vẽ ^ hoặc mũi tên ↑ cho Kiếm sư, V cho Cung thủ.",17)
	for k in 2:
		var y=201+k*198
		txt(125,y,"%s   /   Giữ %d s     ·     %s"%[R.CLASSES[k],R.HOLD[k],R.BASIC[k]],19)
		for j in 4:
			var yy=y+35+j*36
			symbol(Vector2(144,yy-6),j,BLUE,11,k)
			txt(174,yy,"%d mực"%R.COST[j],16,MUTED)
			txt(265,yy,R.INFO[k][j],17)
	txt(125,592,"WASD di chuyển, Space nhảy. T đổi bài tập và đặt lại sân. R tập lại. Esc hủy nét hoặc về chọn hệ.",16,MUTED)
	txt(125,620,"Tên bay tối đa 78% màn hình. Bẫy bám vùng sàn di chuyển. Chiêu lướt và dịch chuyển bị khóa khi trói.",16,MUTED)
	txt(125,648,"Vẽ tối thiểu 0,2 / 0,3 / 0,4 / 0,7 giây. Bot cần thêm 0,1 giây mỗi nét. P tạm dừng. Esc về menu.",16,MUTED)

func menu():
	txt(93,81,"VÕ ĐƯỜNG   /   07",17,MUTED)
	button(1020,42,176,48,"Sổ tay   [G]","guide",MUTED)
	card(714,131,480,453)
	txt(754,188,"Chọn chế độ",29)
	for j in 4:
		button(751,219+j*85,408,66,["Thiết kế nhân vật","Luyện tập","Đấu bot","Huấn luyện AI"][j],["edit","practice","duel","train"][j],DARK if j==3 else MUTED,21)
	txt(107,222,"INK DUEL",96)
	line(Vector2(107,244),Vector2(575,236),DARK,5)
	line(Vector2(148,254),Vector2(552,241),DARK,2)
	hero(Vector2(222,541),2.25,1,0)
	hero(Vector2(556,541),2.25,-1,1,false,0,false,false)
	txt(347,444,"VS",35,DARK,96)
	line(Vector2(97,551),Vector2(646,551),DARK,2)
	txt(102,645,"Hồ sơ   /   "+(nick if nick else "Khách"),20)
	txt(708,645,"Kiểm tra tệp dojo.cfg" if save_error else "%d trận tự đấu đã lưu"%sum_wins(),17,RED if save_error else MUTED,490)

func sum_wins(): return stats.wins[0]+stats.wins[1]+stats.wins[2]

func who(index):
	if duel==2: return ["Bot A","Bot B"][index]
	return ("Bạn" if index==0 else "Bot B")

func duelist(f,index):
	if f.height>0:
		draw_set_transform(f.pos)
		draw_ellipse_shadow(34)
		draw_set_transform(Vector2.ZERO)
	hero(f.pos-Vector2(0,f.height),1,f.face,f.job,f.walking and f.height<=0,sin(PI*min(f.cd,.34)/.34),f.height>0,duel==1 and index==0)
	var y=max(190,f.body().y-89)
	var x=clamp(f.pos.x-42,53,1194)
	if abs(battle.player.pos.x-battle.enemy.pos.x)<110:
		var side=1 if index else -1
		if f.pos.x<175: side=1
		if f.pos.x>1100: side=-1
		x=clamp(f.pos.x-42+side*102,53,1194)
		y=max(190,f.body().y-24)
		if index and abs(battle.player.body().y-battle.enemy.body().y)<38: y-=40
		line(Vector2(x+42,y+13),f.body(),MUTED,1.2)
	box(x,y,84,28,PAPER if index else DARK,4,DARK)
	txt(x,y+19,who(index),14,DARK if index else PAPER,84)
	box(x+2,y+30,80*f.hp/R.HP[f.job],4,RED,2)

func panel(index):
	var x=72+index*651
	var f=battle.player if index==0 else battle.enemy
	var brain=brains[index]
	var human=duel==1 and index==0
	var ids=slots if human else brain.slots
	var times=hold if human else brain.hold
	card(x,22,524,161)
	txt(x+15,52,who(index)+"   /   "+R.CLASSES[f.job],19)
	txt(x+286,51,"X %d    Y %d    H %d"%[f.pos.x,f.pos.y,f.height],15,MUTED,226)
	txt(x+16,79,"HP %d / %d"%[f.hp,R.HP[f.job]],15)
	box(x+130,68,202,10,LIGHT,2)
	if f.hp>0: box(x+130,68,202*f.hp/R.HP[f.job],10,RED,2)
	if human or duel==2: txt(x+355,79,"Mực   %d / 100"%[ink if human else brain.ink],15)
	for j in 3:
		var u=x+14+j*167
		var i=ids[j]
		box(u,91,159,48,PAPER,4,BLUE if i>=0 else RULE)
		if i>=0:
			symbol(Vector2(u+17,113),i,BLUE,9,f.job)
			txt(u+34,111,R.SKILLS[f.job][i],14)
			txt(u+34,130,"%.1f s"%times[j],13,BLUE)
			box(u+84,123,64*times[j]/R.HOLD[f.job],4,BLUE,2)
		else: txt(u,121,"Ô %d   ·   Trống"%(j+1),14,MUTED,159)
	var label="Đang đấu" if duel==1 and index==1 else "Sẵn sàng"
	if not human and duel==2:
		label=brain.last_cast
		if brain.draw_id>=0:
			label="Vẽ "+R.SKILLS[f.job][brain.draw_id]+"   %.2f s"%brain.remaining
			box(x+16,173,490*(1-brain.remaining/R.BOT_DRAW[brain.draw_id]),3,BLUE,1)
	if f.cd>0 and brain.draw_id<0: label="Hồi đòn  %.2f s"%f.cd
	if f.boost>0: label="Tăng tốc  %.1f s"%f.boost
	if f.slow>0: label="Chậm  %.1f s"%f.slow
	if f.guard>0: label="Phản đòn  %.2f s"%f.guard
	if f.root>0: label="Trói  %.1f s"%f.root
	if f.charge>0: label="Giương cung  %.2f s"%f.charge
	if f.dash>0: label="Lướt  %.2f s"%f.dash
	if duel==1 and index==1 and label.begins_with("Hồi"): label="Đang đấu"
	txt(x+16,163,label,15,DARK)
	if duel==2: txt(x+323,163,"%d lần vẽ"%brain.drawings,14,MUTED,180)

func duel_hud():
	panel(0)
	panel(1)
	txt(599,59,"%02d"%ceili(max(0,60-battle.elapsed)),30,DARK,120)
	button(610,73,99,40,"Menu","home",MUTED,16)
	button(610,124,99,42,"Sổ tay","guide",MUTED,16)
	if duel==2:
		card(70,591,1184,107)
		txt(90,626,"Trận %d   /   Tự đấu"%round_no,20)
		txt(90,660,"A   %d      B   %d      Hòa   %d"%stats.wins,17)
		txt(391,624,"Q-learning   ·   %d cập nhật"%(stats.steps+(brains[0].updates+brains[1].updates if winner<0 else 0)),17)
		txt(391,660,"Gần đây",15,MUTED)
		for j in stats.history.size():
			txt(480+j*25,660,["A","B","–"][stats.history[j]],16)
		if save_error: txt(391,686,"Lỗi ghi dữ liệu học",14,RED)
		button(828,619,109,48,"× "+str(speed),"speed",MUTED)
		button(956,619,260,48,"Tiếp tục [P]" if paused else "Tạm dừng [P]","pause")
	else: button(1069,203,176,38,"Tiếp tục [P]" if paused else "Tạm dừng [P]","pause",MUTED,15)
	if winner>=0 or paused:
		card(401,237,510,139)
		txt(401,286,"Tạm dừng" if paused else ("Hòa" if winner==2 else who(winner)+" thắng"),27,DARK,510)
		if paused: button(542,308,228,44,"Tiếp tục","pause")
		elif duel==2: txt(401,337,"Đổi class sau %.1f giây"%(rest/speed),17,MUTED,510)
		else:
			button(427,308,214,44,"Đấu lại","reset")
			button(664,308,214,44,"Đổi class","back",MUTED)
