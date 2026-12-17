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
const PAD=Rect2(94,164,576,409)
const BASE=Vector2(382,538)
const Rig=preload("res://rig.gd")
const ZOOM=3.05
const WIDTHS=[5,10,17]
var base_on=true
var part=-1
var history=[]
var last_part=""
var preview=0
var show_box=false
var erasing=false
var offsets=Rig.neutral()
var adjusting=false
var drag=-1
var grab=Vector2.ZERO
var focus_mode=false
var show_rig=true
const Arena=preload("res://arena.gd")
const SAVE="user://duelist.cfg"
const League=preload("res://league.gd")
const Meter=preload("res://meter.gd")
var measuring=false
var meter=null
var per_pair=20
var schedule=0
var chapter=0
var enemy_class=1
var marked=false
var screen=0
var job=0
var guide=false
var nick=""
var entry=LineEdit.new()
var strokes=[]
var bindings=[]
var stride=0.0
var walk_blend=0.0
var air_blend=0.0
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
	# Keep turns between rendered frames when drawing quickly.
	Input.use_accumulated_input=false
	bg.z_index=-1
	add_child(bg)
	add_child(entry)
	entry.position=Vector2(714,156)
	entry.size=Vector2(459,42)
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

func rest_pose():
	return Rig.pose() if base_on else Rig.adjust(Rig.pose(),offsets)

func rebind():
	bindings.clear()
	var rest=rest_pose()
	var updated=[]
	for s in strokes:
		updated.append([s[0],s[1],s[2],Rig.assign(s[0],s[4],rest),s[4]])
	strokes=updated
	last_part=""

func pick_joint(p):
	var rest=rest_pose()
	var nearest=18.0
	for i in Rig.HANDLES.size():
		var h=Rig.HANDLES[i]
		var dist=p.distance_to(BASE+rest[h[0]][h[1]]*ZOOM)
		if dist<nearest:
			drag=i
			nearest=dist
	if drag>=0:
		remember()
		grab=p-offsets[drag]*ZOOM
	else: notify("Kéo một chấm xanh để di chuyển khớp.")

func stop_drag():
	if drag>=0:
		drag=-1
		rebind()

func remember():
	bindings.clear()
	history.append([strokes.duplicate(),base_on,offsets.duplicate()])
	if history.size()>32: history.pop_front()

func commit_trace():
	var pts=PackedVector2Array()
	for p in trace: pts.append((p-BASE)/ZOOM)
	trace=[]
	var count=pts.size()
	for s in strokes: count+=s[0].size()
	if count>10000 or strokes.size()>=200:
		notify("Đã đầy bản vẽ. Hãy tẩy bớt nét.")
		return
	var j=Rig.assign(pts,part,rest_pose())
	remember()
	strokes.append([pts,COLORS[pen],WIDTHS[width_id]/ZOOM,j,part])
	last_part=Rig.NAMES[j] if part>=0 else "Tự động"

func erase_at(p):
	for i in range(strokes.size()-1,-1,-1):
		var s=strokes[i]
		if Rig.gap((p-BASE)/ZOOM,s[0])<=s[2]*.5+3:
			remember()
			strokes.remove_at(i)
			return

func load_profile():
	bindings.clear()
	base_on=true
	strokes=[]
	offsets=Rig.neutral()
	var cfg=ConfigFile.new()
	if cfg.load(SAVE)!=OK: return
	nick=cfg.get_value("player","name","")
	base_on=cfg.get_value("player","base",true)
	var saved=cfg.get_value("player","offsets",Rig.neutral())
	if saved is PackedVector2Array and saved.size()==offsets.size():
		for i in offsets.size():
			if saved[i].is_finite(): offsets[i]=Rig.bound(i,saved[i])
	for s in cfg.get_value("player","ink",[]):
		if s[0].is_empty(): continue
		var choice=s[4] if s.size()>4 else (s[3] if s.size()>3 else -1)
		strokes.append([s[0],s[1],s[2],1,choice])
	rebind()

func save_profile():
	var n=entry.text.strip_edges()
	if n=="": return notify("Nhập tên trước khi lưu.")
	if not base_on and strokes.is_empty(): return notify("Vẽ ít nhất một nét hoặc bật mẫu.")
	var cfg=ConfigFile.new()
	cfg.set_value("player","offsets",offsets)
	cfg.set_value("player","base",base_on)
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
	if s==0:
		entry.text=nick
		history=[]
		preview=0
		part=-1
		erasing=false
		last_part=""
		adjusting=false
		drag=-1
		show_rig=true
	else: entry.release_focus()
	if s==2:
		mode=0
		reset()
	queue_redraw()

func reset():
	walk_blend=0.0
	air_blend=0.0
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

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		stop_drag()
		trace=[]

func _input(e):
	if drag>=0:
		if e is InputEventMouseMotion:
			offsets[drag]=Rig.bound(drag,(e.position-grab)/ZOOM)
			return
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
			offsets[drag]=Rig.bound(drag,(e.position-grab)/ZOOM)
			stop_drag()
			return
		if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
			drag=-1
			action("undo")
		return
	if measuring and e is InputEventKey:
		if e.pressed and e.keycode==KEY_ESCAPE: measuring=false
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:
			if guide: action("guide")
			elif trace.size(): trace=[]
			else: home()
		elif not entry.has_focus():
			if e.keycode==KEY_G: action("guide")
			elif screen==2 and not guide:
				if e.keycode==KEY_F and duel!=2: action("focus")
				if e.keycode==KEY_P and duel: action("pause")
				if paused or duel==2: return
				if e.keycode==KEY_R: reset()
				if winner>=0: return
				if e.keycode==KEY_SPACE: battle.player.jump()
				if not duel and e.keycode==KEY_T: action("counter")
				if e.keycode>=KEY_1 and e.keycode<=KEY_3: slot=e.keycode-KEY_1
		return
	if e is InputEventMouseMotion and trace.size():
		if screen==0 and not PAD.has_point(e.position):
			trace.append(e.position.clamp(PAD.position,PAD.end))
			commit_trace()
			return
		if screen==0 and trace.size()>=2000:
			trace=[]
			notify("Nét quá dài. Hãy chia thành các nét nhỏ.")
			return
		if trace[-1].distance_to(e.position)>2:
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
	if guide or measuring: return
	if screen==0 and e.button_index==MOUSE_BUTTON_LEFT:
		if preview: return
		if e.pressed and PAD.has_point(p):
			entry.release_focus()
			if adjusting: pick_joint(p)
			elif erasing: erase_at(p)
			else: trace=[p]
		elif not e.pressed and trace.size():
			if trace[-1].distance_to(p)>.1: trace.append(p)
			trace[-1]=trace[-1].clamp(PAD.position,PAD.end)
			commit_trace()
		return
	if screen!=2 or duel==2 or paused or winner>=0 or pending>=0: return
	if e.button_index==MOUSE_BUTTON_RIGHT:
		if e.pressed:
			trace=[p]
			marked=false
			started=battle.elapsed
		elif trace.size():
			trace.append(p)
			var id=R.gesture(trace,job)
			if marked and id==3: notify("Nét Z bị ngắt!")
			else: draw_request(id)
			trace=[]
	elif e.pressed and not trace.size():
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: slot=posmod(slot-1,3)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: slot=(slot+1)%3
		if e.button_index==MOUSE_BUTTON_LEFT and p.y>110 and p.y<589: cast(p)

func action(a):
	beep(0)
	if a=="home" or a=="cancel": home()
	elif a=="train": launch(2)
	elif a=="enemy": enemy_class=(enemy_class+1)%3
	elif a=="paint": job=2
	elif a=="meter": measuring=true
	elif a=="return": measuring=false
	elif a=="sample": per_pair=60 if per_pair==20 else (200 if per_pair==60 else 20)
	elif a=="measure" or a=="fresh": meter=Meter.new(stats.q,sum_wins(),per_pair,a=="fresh")
	elif a=="sooner": schedule=max(0,schedule-1)
	elif a=="later": schedule=min(9999,schedule+1)
	elif a=="schedule":
		schedule=9 if schedule==0 else (45 if schedule==9 else (90 if schedule==45 else 0))
	elif a=="cancel_eval": meter=null
	elif a.begins_with("book"): chapter=int(a.right(1))
	elif a=="duel": launch(1)
	elif a=="practice": launch(0)
	elif a=="pause" and (winner<0 or duel==2):
		paused=not paused
		trace=[]
	elif a=="speed": speed=.25 if speed==4 else speed*2
	elif a.begins_with("color"):
		pen=int(a.right(1))
		erasing=false
	elif a.begins_with("size"): width_id=int(a.right(1))
	elif a.begins_with("slot"): slot=int(a.right(1))
	elif a=="guide":
		guide=not guide
		chapter=job
		trace=[]
		entry.visible=screen==0 and not guide
		timer=0
	elif a=="undo" and history.size():
		bindings.clear()
		var before=history.pop_back()
		strokes=before[0]
		base_on=before[1]
		offsets=before[2]
		last_part=""
		if base_on: adjusting=false
	elif a=="clear":
		remember()
		strokes=[]
	elif a=="base":
		remember()
		base_on=not base_on
		adjusting=false
		preview=0
		show_rig=true
		rebind()
	elif a=="joints" and not base_on:
		adjusting=not adjusting
		erasing=false
		preview=0
		part=-1
	elif a=="auto_all":
		if strokes.is_empty(): return notify("Chưa có nét để gắn lại.")
		remember()
		for i in strokes.size():
			var s=strokes[i]
			strokes[i]=[s[0],s[1],s[2],s[3],-1]
		part=-1
		rebind()
		notify("Đã gắn tự động toàn bộ nét. Chọn Hoàn tác để khôi phục.")
	elif a=="align":
		remember()
		offsets=Rig.neutral()
		rebind()
	elif a=="skeleton": show_rig=not show_rig
	elif a=="focus":
		focus_mode=not focus_mode
		notify("Focus bật · Hiện mẫu chuẩn" if focus_mode else "Focus tắt · Hiện hình tự vẽ")
	elif a=="erase":
		adjusting=false
		preview=0
		erasing=not erasing
	elif a=="hitbox": show_box=not show_box
	elif a.begins_with("bone"):
		adjusting=false
		part=int(a.right(1))-1
		preview=0
		erasing=false
	elif a.begins_with("view"):
		adjusting=false
		preview=int(a.right(1))
	elif a=="weapon": job=(job+1)%3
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
	if i<0: return notify("Thử vẽ —, ^ hoặc V, O, S hoặc Z.")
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
var stats={"version":8,"wins":[0,0,0],"q":[{},{}],"steps":0,"history":[]}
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
		if raw.get("version",7)!=8:
			if source==DATA:
				var backup=DATA+".v7-"+str(Time.get_ticks_usec())+".bak"
				if DirAccess.copy_absolute(DATA,backup)!=OK:
					blocked_save=true
					save_error=true
					return
			persist()
			return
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
	var pair=League.ROTATION[(round_no-1)%9]
	if duel==2: job=pair[0]
	battle=Arena.new(job,-1,pair[1] if duel==2 else enemy_class)
	brains=[Brain.new(stats.q[0],duel==2),Brain.new(stats.q[1],duel==2)]
	winner=-1
	rest=0
	paused=false

func finish_round():
	var f=battle.player
	var b=battle.enemy
	winner=2 if f.hp==b.hp else (0 if f.hp>b.hp else 1)
	rest=1.7
	if duel!=2: return
	League.finish(battle,brains[0],brains[1])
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
	if duel==2:
		League.step(battle,brains[0],brains[1],dt)
	else:
		brains[1].step(dt,battle,b,f,League.obs(f,slots,hold))
		battle.tick(dt,d,brains[1].direction)
		brains[1].sync(b)
	if f.hp<=0 or b.hp<=0 or battle.elapsed>=60:
		finish_round()
		if duel==2 and schedule>0 and sum_wins()%schedule==0:
			meter=Meter.new(stats.q,sum_wins(),per_pair)
			measuring=true

func sync_player():
	var f=battle.player
	if f.interrupt>0:
		if trace.size()>0:
			marked=true
			if f.interrupt==2:
				trace=[]
				notify("Nét vẽ bị ngắt!")
		if pending>=0 and (pending==3 or f.interrupt==2):
			pending=-1
			notify("Nét vẽ bị ngắt!")
		f.interrupt=0
	if f.copied>=0:
		var j=slots.find(-1)
		if j<0: j=hold.find(hold.min())
		slots[j]=f.copied
		hold[j]=R.HOLD[job]
		notify("Đã chép "+R.title(job,f.copied)+" vào ô "+str(j+1))
		f.copied=-1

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
	if duel!=2: sync_player()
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
		if measuring or (winner>=0 and duel!=2): break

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
	if screen==2 and not guide and not paused and not measuring: tick(dt)

func _process(dt):
	if measuring:
		if meter!=null and meter.running: meter.pump()
		queue_redraw()
		return
	if not guide:
		clock+=dt
		if screen==2 and battle!=null and not paused:
			var f=battle.player
			var running=f.walking and f.height<=0
			walk_blend=move_toward(walk_blend,1.0 if running else 0.0,dt*8.5)
			air_blend=move_toward(air_blend,1.0 if f.height>0 else 0.0,dt*12.0)
			stride=fmod(stride+dt*15*walk_blend,TAU)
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
	i=R.skill(i)
	if i==4:
		txt(p.x-sz,p.y+sz*.66,"S",int(sz*2.1),c,sz*2)
		return
	if k<0: k=job
	if i==0: line(p-Vector2(sz,0),p+Vector2(sz,0),c,3)
	elif i==1:
		var y=-sz*.73
		line(p-Vector2(sz,y),p+Vector2(0,y),c,3)
		line(p+Vector2(0,y),p+Vector2(sz,-y),c,3)
	elif i==2: draw_arc(p,sz*.86,0,TAU,42,c,3,true)
	elif i==3:
		var a=Vector2(sz*.85,sz*.73)
		var b=Vector2(a.x,-a.y)
		draw_polyline([p-a,p+b,p-b,p+a],c,3,true)

func paint(pts,c,w):
	if pts.is_empty(): return
	if pts.size()>1: draw_polyline(pts,c,w,true)
	draw_circle(pts[0],w*.5,c,true,-1,true)
	if pts.size()>1: draw_circle(pts[-1],w*.5,c,true,-1,true)
	for i in range(1,pts.size()-1):
		var a=pts[i]-pts[i-1]
		var b=pts[i+1]-pts[i]
		if a.dot(b)<.985*sqrt(a.length_squared()*b.length_squared()):
			draw_circle(pts[i],w*.5,c,true,-1,true)

func hero(at,sc,dir,k,moving=false,attacking=0.0,airborne=false,custom=true):
	draw_set_transform(at,0,Vector2(dir*sc,sc))
	if not airborne: draw_ellipse_shadow(34)
	var step=sin(clock*15) if moving else 0.0
	var player_view=screen==2 and custom
	if player_view: step=sin(stride)*smoothstep(0.0,1.0,walk_blend)
	var sway=0 if k<0 else sin(clock*3)*1.4-abs(step)*3
	if screen==2 and focus_mode: custom=false
	var rest=rest_pose() if custom else Rig.pose()
	var bones=Rig.pose(k,step,sway,attacking,airborne)
	if player_view or (screen==0 and preview==2):
		var blend=smoothstep(0.0,1.0,air_blend) if player_view else smoothstep(0.0,.45,abs(sin(clock*3)))
		var ground=Rig.pose(k,step,sway,attacking,false)
		var air=Rig.pose(k,step,sway,attacking,true)
		for j in [4,5]:
			for i in [1,2]: bones[j][i]=ground[j][i].lerp(air[j][i],blend)
	if custom and not base_on: Rig.adjust(bones,offsets)
	var original=not custom or base_on
	var editing=screen==0 and k<0
	if original or (editing and show_rig):
		var c=DARK if original else Color("c3c3c3")
		for j in [4,5,1,2,3]:
			var limb=bones[j]
			for i in range(1,limb.size()):
				var thickness=10 if j==1 else (7 if j>=4 and i==1 else 6)
				line(limb[i-1],limb[i],c,thickness if original else 1.4)
			if j>=4 and original: line(limb[-1],limb[-1]+Vector2(5,0),c,6)
		draw_circle(bones[0][0],16,c,original,-1 if original else 1.4,true)
		if original: line(bones[0][0]+Vector2(5,0),bones[0][0]+Vector2(11,-1),PAPER,2.5)
		if k>=0:
			var flap=sin(clock*7)*4
			var a=bones[2][0]
			draw_colored_polygon([a,a+Vector2(-24,-6),a+Vector2(-48,flap),a+Vector2(-36,flap+3),a+Vector2(-41,flap+9),a+Vector2(-23,3),a+Vector2(0,8)],MUTED)
	if custom:
		var frame=Rig.transforms(rest,bones)
		if not editing and bindings.size()!=strokes.size():
			bindings.clear()
			for s in strokes: bindings.append(Rig.bind_stroke(s[0],s[4],rest))
		for i in strokes.size():
			var s=strokes[i]
			var points=s[0] if editing else Rig.deform(bindings[i],frame)
			var shade=s[1].get_luminance()
			paint(points,Color(shade,shade,shade),s[2])
	if editing:
		if adjusting:
			for limb in bones:
				if limb.size()>1: draw_polyline(limb,BLUE,.75,true)
			draw_circle(bones[0][0],16,BLUE,false,.6,true)
			for i in Rig.HANDLES.size():
				var h=Rig.HANDLES[i]
				var q=bones[h[0]][h[1]]
				if drag==i:
					draw_circle(q-offsets[i],Rig.RADII[i],Color(.15,.35,.95,.12))
					draw_circle(q-offsets[i],Rig.RADII[i],BLUE,false,.45)
				draw_circle(q,3.4,PAPER)
				draw_circle(q,2.6,BLUE)
				draw_circle(q,1,PAPER)
		elif part>=0:
			var chain=bones[part]
			if part==0: draw_arc(chain[0],16,0,TAU,60,BLUE,.55,true)
			else: draw_polyline(chain,BLUE,.7,true)
		if show_box: draw_rect(Rect2(-19,-94,38,94),BLUE,false,.55)
	draw_set_transform(at+Vector2(0,sway*sc),0,Vector2(dir*sc,sc))
	if k==0:
		var pull=bones[2][-1]-Vector2(0,sway)
		var shift=bones[3][-1]-Vector2(38,-59+sway)
		draw_set_transform(at+Vector2(dir*shift.x,(sway+shift.y))*sc,0,Vector2(dir*sc,sc))
		pull-=shift
		draw_arc(Vector2(4,-59),34,-1.14,1.14,32,DARK,4,true)
		draw_polyline([Vector2(18,-90),pull,Vector2(18,-28)],DARK,1.5,true)
		line(pull,Vector2(52,-60),DARK,1.8)
		draw_colored_polygon([Vector2(56,-60),Vector2(46,-64),Vector2(46,-56)],DARK)
	elif k==2:
		var u=Vector2.from_angle(-1.2+attacking*1.5)
		var h=bones[3][-1]-Vector2(0,sway)
		var n=u.orthogonal()
		line(h-u*23,h+u*36,DARK,5)
		line(h+u*29,h+u*34,BLUE,9)
		draw_colored_polygon([h+u*35+n*6,h+u*35-n*6,h+u*55+n*3],DARK)
		var hat=bones[0][0]-Rig.HEAD-Vector2(0,sway)
		line(hat+Vector2(-19,-91),hat+Vector2(19,-91),DARK,5)
		draw_colored_polygon([hat+Vector2(-15,-92),hat+Vector2(14,-92),hat+Vector2(-6,-109)],DARK)
		draw_circle(h+u*56+n*3,3,BLUE)
	elif k==1:
		var hand=bones[3][-1]-Vector2(0,sway)
		var u=Vector2.from_angle(-1.02+attacking*1.62)
		var n=u.orthogonal()
		line(hand-u*10,hand+u*54,DARK,6)
		line(hand+u*9,hand+u*54,PAPER,2)
		line(hand+u*7+n*8,hand+u*7-n*8,MUTED,4)
	draw_set_transform(Vector2.ZERO)

func draw_ellipse_shadow(sz):
	var pts=PackedVector2Array()
	for i in 32: pts.append(Vector2.from_angle(TAU*i/32)*Vector2(sz,sz*.18))
	draw_colored_polygon(pts,Color("00000027"))

func _draw():
	hot=[]
	if measuring:
		meter_ui()
		return
	if screen in [0,1]:
		button(75,29,154,44,"Sổ tay   [G]","guide")
		txt(250,60,"INK  /  DUEL",25,DARK)
		button(1040,30,160,42,"Menu   [Esc]","home",MUTED)
	if screen==3: menu()
	elif screen==0: editor()
	elif screen==1: select_job()
	else: field()
	if trace.size():
		if screen==0:
			paint(trace,COLORS[pen],WIDTHS[width_id])
		else: paint(trace,BLUE,6)
	if screen==2 and pending>=0 and winner<0:
		box(466,537,348,39,DARK)
		txt(466,563,"Đang vẽ  ·  %s   %.1f s"%[R.SKILLS[job][pending],wait_draw],17,PAPER,348)
	elif timer>0 and (screen!=2 or winner<0):
		var y=539 if screen==2 else 659
		box(270,y,740,40,DARK)
		txt(270,y+27,note,17,PAPER,740)
	if guide:
		hot=[]
		manual()

func editor():
	card(74,98,1124,545)
	Page.grid(self,PAD)
	draw_rect(PAD,DARK,false,2)
	var span=146 if base_on else 117
	for i in 4:
		button(94+i*span,114,span-8,36,["Vẽ","Chạy","Nhảy","Ra đòn"][i],"view"+str(i),DARK if preview==i and not adjusting else MUTED,16)
	if not base_on: button(562,114,108,36,"Chỉnh khớp","joints",DARK if adjusting else MUTED,15)
	if preview:
		var jump=abs(sin(clock*3)) if preview==2 else 0.0
		var atk=(sin(clock*6)+1)*.5 if preview==3 else 0.0
		var origin=Vector2(382,520-jump*65)
		hero(origin,2.5,1,job,preview==1,atk,jump>.05)
		if show_box: draw_rect(Rect2(origin-Vector2(47.5,235),Vector2(95,235)),BLUE,false,1.6)
		txt(94,555,"Xem thử   /   "+R.CLASSES[job]+"   ·   Chọn Vẽ để chỉnh nét",16,MUTED,576)
	else:
		hero(BASE,ZOOM,1,-1)
		var label="Bấm vào một nét để tẩy" if erasing else "Vẽ tự do trên giấy · Chọn bộ phận nếu muốn gắn nét thủ công"
		if adjusting: label="Kéo chấm xanh để đặt khớp · Nét vẽ giữ nguyên vị trí"
		txt(94,562,label,15,MUTED,576)
		txt(110,192,"%d nét"%strokes.size(),15,MUTED)
		if not adjusting and last_part!="": txt(482,192,"Vừa vẽ  /  "+last_part,14,MUTED,175)
	button(94,586,181,39,"Mẫu  /  "+("Bật" if base_on else "Tắt"),"base",DARK if base_on else MUTED,16)
	button(284,586,156,39,"Hitbox","hitbox",DARK if show_box else MUTED,16)
	button(450,586,220,39,R.CLASSES[job]+"   →","weapon",MUTED,16)
	txt(714,137,"Thiết kế nhân vật",25)
	txt(714,231,"Gắn nét vào",17)
	button(841,207,162,33,"Gắn lại tất cả","auto_all",MUTED,15)
	button(1012,207,161,33,"Tự động","bone0",DARK if part==-1 else MUTED,15)
	for j in 6:
		button(714+(j%3)*155,250+int(j/3)*43,149,36,Rig.NAMES[j],"bone"+str(j+1),DARK if part==j else MUTED,15)
	txt(714,364,"Màu mực",17)
	for i in COLORS.size():
		var p=Vector2(737+i*68,398)
		draw_circle(p,21,DARK if pen==i and not erasing else RULE,true,-1,true)
		draw_circle(p,18,PAPER,true,-1,true)
		draw_circle(p,15,COLORS[i],true,-1,true)
		hot.append([Rect2(p-Vector2(22,22),Vector2(44,44)),"color"+str(i)])
	txt(714,459,"Cỡ nét",17)
	for i in 3:
		var p=Vector2(845+i*77,452)
		box(p.x-34,433,68,38,DARK if i==width_id else LIGHT)
		line(p-Vector2(11,0),p+Vector2(11,0),PAPER if i==width_id else DARK,WIDTHS[i])
		hot.append([Rect2(p-Vector2(34,19),Vector2(68,38)),"size"+str(i)])
	button(1049,433,124,38,"Tẩy nét","erase",DARK if erasing else MUTED,16)
	button(714,485,223,39,"Hoàn tác","undo",MUTED,16)
	button(950,485,223,39,"Xóa nét vẽ","clear",MUTED,16)
	if base_on:
		txt(714,554,"Tắt mẫu để tự chỉnh khớp. Vẽ tự do ở cả hai chế độ.",16,MUTED)
	elif adjusting:
		button(714,535,220,33,"Đặt lại khung","align",MUTED,15)
		button(948,535,225,33,"Xong","joints",DARK,15)
	else:
		button(714,535,220,33,"Ẩn khung mờ" if show_rig else "Hiện khung mờ","skeleton",MUTED,15)
		button(948,535,225,33,"Đặt lại khung","align",MUTED,15)
	button(714,577,124,48,"Hủy","cancel",MUTED,17)
	button(850,577,323,48,"Lưu nhân vật   →","save",DARK,18)

func select_job():
	txt(0,126,"Chọn hệ chiến đấu",36,DARK,1280)
	for i in 3:
		var x=88+i*390
		var key=["archer","sword","paint"][i]
		card(x,157,365,373,i==job)
		hot.append([Rect2(x,157,365,373),key])
		txt(x+19,200,R.CLASSES[i],28)
		txt(x+20,230,["Tầm xa","Cận chiến","Kiểm soát"][i]+"   /   Giữ %d giây"%R.HOLD[i],16,MUTED)
		draw_circle(Vector2(x+88,328),72,LIGHT)
		hero(Vector2(x+79,396),1.36,1,i)
		for j in 3:
			var v=[R.HP[i],R.SPEED[i],R.ARMOR[i]][j]
			txt(x+172,282+46*j,["Máu","Tốc độ","Giáp"][j],15)
			txt(x+265,282+46*j,str(v)+[""," px/s","%"][j],15)
			box(x+172,291+46*j,165,5,LIGHT)
			box(x+172,291+46*j,165.0*v/[550,330,35][j],5,RED if j==0 else DARK)
		for j in 5: symbol(Vector2(x+46+68*j,432),R.ORDER[j],BLUE,11,i)
		button(x+16,465,333,46,"Đã chọn" if i==job else "Chọn "+R.CLASSES[i],key,DARK if i==job else MUTED)
	card(88,557,1145,89)
	txt(115,609,nick if nick else "Khách",19)
	if duel: button(422,575,338,51,"Đối thủ   /   "+R.CLASSES[enemy_class]+"    →","enemy",MUTED)
	else: txt(422,610,"LUYỆN TẬP",16,MUTED,338)
	button(834,575,366,51,"Đấu bot   →" if duel else "Vào sân tập   →","start",DARK,21)

func paint_objects():
	for post in Arena.POSTS:
		line(post-Vector2(24,0),post+Vector2(24,0),DARK,4)
		draw_circle(post,8,PAPER)
		draw_circle(post,8,DARK,false,2,true)
		for i in 4: line(post+Vector2(-20+i*12,3),post+Vector2(-24+i*12,9),MUTED,1)
	for o in battle.objects:
		var p=o.p
		match o.kind:
			"wall":
				box(p.x-10,p.y-185,20,208,DARK,4)
				for j in 8: line(p-Vector2(12,170-j*24),p+Vector2(13,-176+j*24),BLUE,3)
			"clone":
				draw_circle(p-Vector2(0,75),15,Color("65235deb"))
				var c=Color("235deb88")
				line(p-Vector2(0,63),p-Vector2(0,32),c,8)
				for j in [-1,1]:
					line(p-Vector2(0,32),p+Vector2(j*18,0),c,6)
					line(p-Vector2(0,55),p+Vector2(j*26,-39),c,5)
			"well":
				draw_circle(p,175,Color("235deb12"))
				for j in 5:
					var a=clock*3+1.256*j
					var pts=PackedVector2Array()
					for n in 30: pts.append(p+Vector2.from_angle(a+n*.087)*(4+5.6*n))
					draw_polyline(pts,Color("235deb88"),3,true)
			"bomb":
				draw_circle(p,R.RADIUS,Color("de354526"))
				draw_arc(p,R.RADIUS,0,TAU,80,RED,3,true)
				draw_arc(p,R.RADIUS*o.life/.6,0,TAU,80,RED,4,true)
		txt(p.x-30,p.y-12,"%.1f"%o.life,15,RED if o.kind=="bomb" else BLUE,60)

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
	if f.slow>0: label="Chậm 35%% · %.1f"%f.slow
	if f.root>0: label="Trói · %.1f"%f.root
	if label!="":
		var x=clamp(f.pos.x-68,59,1130)
		box(x,f.pos.y+6,136,25,BLUE,3)
		txt(x,f.pos.y+24,label,14,PAPER,136)

func field():
	var f=battle.player
	var b=battle.enemy
	paint_objects()
	for t in battle.traps:
		if t.src!=f and duel!=2: continue
		draw_circle(t.p,48,Color("235deb12"))
		draw_arc(t.p,48,0,TAU*t.life/6,60,Color("235deb90"),2,true)
		txt(t.p.x-40,t.p.y+6,"%.1f"%t.life,15,BLUE,80)
	if R.owner(job,slots[slot])==1 and R.skill(slots[slot])==3:
		draw_arc(f.body(),380,0,TAU,128,Color("235deb55"),2,true)
		if f.body().distance_to(b.body())<=380: draw_circle(b.body(),68,BLUE,false,2,true)
	if R.skill(slots[slot])==2 and R.owner(job,slots[slot])!=1:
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
		if a.kind in ["orb","mimic"]:
			draw_circle(a.p,9 if a.kind=="orb" else 14,BLUE)
			line(a.p,a.p-u*24,Color("235deb66"),7)
			if a.kind=="mimic": symbol(a.p,4,PAPER,9)
		elif a.kind=="hook":
			line(a.src.body(),a.p,DARK,2)
			draw_arc(a.p,9,0,PI*1.45,18,BLUE,4,true)
		elif a.kind=="wave":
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
			"bomb":
				draw_circle(e[1],v,Color(RED,.32*t))
				draw_arc(e[1],v*(1-t),0,TAU,60,RED,5,true)
			"wind":
				for j in 3: draw_arc(e[1],(1-t)*175+18*j,v-1.55,v+1.55,44,c,4,true)
			"rope": line(e[1],v,c,3)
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
	button(217,127,154,40,"Focus [F]","focus",DARK if focus_mode else MUTED,16)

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
		txt(x+12,659,"Đánh thường" if id<0 else R.title(job,id),15,fg)
	for n in 5:
		var j=R.ORDER[n]
		var x=577+n*133
		symbol(Vector2(x+13,626),j,BLUE,9)
		txt(x+28,632,R.SKILLS[job][j],13)
		txt(x+28,655,"%d mực · %.1fs"%[R.COST[j],R.DRAW[j]],12,MUTED)
	txt(573,685,"Giữ phải vẽ   /   Cuộn đổi ô   /   Trái dùng chiêu   /   WASD di chuyển   /   Space nhảy",14,MUTED,670)

func manual():
	draw_rect(Rect2(0,0,1280,720),Color("111111aa"))
	card(85,32,1110,650)
	txt(125,87,"Sổ tay võ đường",30)
	button(997,52,159,44,"Đóng   [G]","guide")
	for k in 3: button(125+k*348,118,328,47,R.CLASSES[k],"book"+str(k),DARK if chapter==k else MUTED)
	txt(125,201,R.BASIC[chapter]+"   /   Giữ chiêu %d giây"%R.HOLD[chapter],18)
	for n in 5:
		var j=R.ORDER[n]
		var y=242+n*64
		symbol(Vector2(143,y+4),j,BLUE,13)
		txt(178,y,"%s    ·    %d mực    /    %.1f s"%[R.SKILLS[chapter][j],R.COST[j],R.DRAW[j]],17)
		txt(178,y+23,R.INFO[chapter][j],16,MUTED)
	txt(125,572,"Giữ phải vẽ một nét. V và ^ cùng chiêu. Cuộn hoặc nhấn 1–3 chọn ô. Nhấp trái dùng chiêu. Ô trống đánh thường.",16)
	txt(125,604,"Đòn thường và nét ngang ở gần ngắt Z. Đòn Z xuyên phòng thủ. Bot vẽ lâu hơn 0,1 s.",16)
	txt(125,636,"WASD di chuyển, Space nhảy. T đổi bài tập, R đặt lại, P tạm dừng, Esc về menu.",16)

func menu():
	txt(93,81,"VÕ ĐƯỜNG   /   11",17,MUTED)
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
			txt(u+34,111,R.title(f.job,i),14)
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
		button(741,618,147,48,"Đo tỷ lệ","meter",MUTED,17)
		button(901,618,92,48,"× "+str(speed),"speed",MUTED)
		button(1005,619,226,48,"Tiếp tục [P]" if paused else "Tạm dừng [P]","pause")
	else:
		button(910,203,146,38,"Focus [F]","focus",DARK if focus_mode else MUTED,15)
		button(1069,203,176,38,"Tiếp tục [P]" if paused else "Tạm dừng [P]","pause",MUTED,15)
	if winner>=0 or paused:
		card(401,237,510,139)
		txt(401,286,"Tạm dừng" if paused else ("Hòa" if winner==2 else who(winner)+" thắng"),27,DARK,510)
		if paused: button(542,308,228,44,"Tiếp tục","pause")
		elif duel==2: txt(401,337,"Đổi class sau %.1f giây"%(rest/speed),17,MUTED,510)
		else:
			button(427,308,214,44,"Đấu lại","reset")
			button(664,308,214,44,"Đổi class","back",MUTED)

func meter_ui():
	card(102,54,1094,606)
	txt(143,111,"Đo tỷ lệ thắng",32)
	button(992,79,166,44,"Trở lại   Esc","return",MUTED)
	txt(144,149,"Đã học %d trận   /   3 cặp khác hệ   /   Đổi bên mỗi trận   /   Không cập nhật bảng học khi đo"%sum_wins(),16,MUTED)
	if meter==null or not meter.running:
		button(144,180,192,48,"%d trận / cặp"%per_pair,"sample",MUTED)
		button(350,180,220,48,"Đo bot mới","fresh",MUTED)
		button(585,180,247,48,"Đo sau %d trận"%sum_wins(),"measure")
		button(849,180,45,48,"−","sooner",MUTED)
		button(900,180,204,48,"Mỗi %d trận"%schedule if schedule else "Tự đo   /   Tắt","schedule",MUTED)
		button(1110,180,45,48,"+","later",MUTED)
	else:
		button(977,180,180,48,"Hủy phép đo","cancel_eval")
		txt(144,212,"Đang mô phỏng   %d / %d trận"%[meter.done,3*meter.count],20)
		box(144,226,800,6,LIGHT)
		if meter.done: box(144,226,800.0*meter.done/(3*meter.count),6,BLUE)
	if meter==null:
		txt(144,318,"Chọn một phép đo để bắt đầu",25)
		txt(144,369,"Đo bot mới dùng hai bảng trống. Đo sau huấn luyện dùng bản sao bảng Q của Bot A và Bot B.",17)
		txt(144,411,"Bấm số trận để chọn 20, 60 hoặc 200 trận mỗi cặp. Chọn chu kỳ 9, 45, 90 hoặc dùng − / +.",17)
		txt(144,453,"Bấm Trở lại để tiếp tục tự đấu. Khi đến mốc, trò chơi tạm dừng và đo tự động.",17)
	else:
		txt(144,277,("Bot mới" if meter.fresh else "Sau %d trận học"%meter.at_round)+"   /   %d trận đã đo"%meter.done,20)
		for j in 3:
			var y=318+j*49
			var share=100.0*meter.wins[j]/max(1,meter.done)
			txt(144,y,R.CLASSES[j],18)
			box(295,y-14,610,16,LIGHT,3)
			if share>0: box(295,y-14,6.1*share,16,BLUE,3)
			draw_line(Vector2(498,y-21),Vector2(498,y+6),DARK,2)
			txt(935,y,"%d thắng    %.1f%%"%[meter.wins[j],share],17)
		for j in 3:
			var pair=League.PAIRS[j]
			txt(144,474+j*35,R.CLASSES[pair[0]]+"   /   "+R.CLASSES[pair[1]],16)
			txt(456,474+j*35,"%d   –   %d       Hòa  %d"%meter.pairs[j],17)
		txt(812,495,"Thời lượng trung bình",15,MUTED)
		txt(812,532,"%.1f giây"%(meter.mean/max(1,meter.done)),24)
	txt(144,606,"Tỷ lệ = số lần class thắng / tổng số trận cả ba cặp. Vạch đen ở 33,3%. Hòa được tính riêng.",16,MUTED)
