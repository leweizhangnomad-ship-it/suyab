extends Control
## Small set of drawing primitives shared by the menu, end cards and in-world HUD.
const PAPER := Color("f5e8ca")
const GOLD := Color("e2b979")
const SAND := Color("c5bba6")
const SILT := Color("917456")
const NIGHT := Color("141517")
const ASH := Color("070911")
const JADE := Color("97d4af")
const RUBY := Color("bd3d24")
const LINE := Color("ccb48c")
var book := SystemFont.new()
var title := SystemFont.new()
var plain := SystemFont.new()
var wash := ColorRect.new()
var layer := ShaderMaterial.new()


func install() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for face in [book,title,plain]:
		face.font_weight = 700 if face==title else (500 if face==plain else 400)
		face.font_names = PackedStringArray(["Songti SC","STSong","Hiragino Sans GB","Noto Serif CJK SC"]) if face!=plain else PackedStringArray(["Hiragino Sans GB","Heiti SC","Noto Sans CJK SC"])
		face.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wash.show_behind_parent = true
	add_child(wash)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.shader = preload("res://ui/shade.gdshader")
	layer.set_shader_parameter("paper",preload("res://inputs/grain.png"))
	wash.material = layer


func text_at(words:String, at:Vector2, px:int, ink:=PAPER, type:Font=null,
		anchor:=.0, tracking:=.0, shadow:=true) -> void:
	if ink.a<.01: return
	var use := book if type==null else type
	var w := use.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+tracking*(words.length()-1)
	at.x -= roundf(w*anchor)
	var parts := [words] if is_zero_approx(tracking) else Array(words.split(""))
	for glyph:String in parts:
		if shadow:
			var shade := Color(ASH,.73*ink.a)
			draw_string_outline(use,at+Vector2(0,2.),glyph,HORIZONTAL_ALIGNMENT_LEFT,-1,px,2 if px<=45 else 4,shade)
		draw_string(use,at,glyph,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink)
		at.x += use.get_string_size(glyph,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+tracking


func vertical(words:String, point:Vector2, px:int, pitch:float, ink:Color, type:Font, shadow:=true) -> void:
	for i in words.length():
		text_at(words.substr(i,1),point+Vector2(0,i*pitch),px,ink,type,.5,.0,shadow)


func diamond(at:Vector2, r:float, tone:Color, border:=.0) -> void:
	var corners := PackedVector2Array([at+Vector2(0,-r),at+Vector2(r,0),at+Vector2(0,r),at+Vector2(-r,0)])
	if border>.0:
		corners.append(corners[0])
		draw_polyline(corners,tone,border,true)
	else:
		draw_colored_polygon(corners,tone)


func flower(at:Vector2, r:float, tone:Color, turn:=.0) -> void:
	draw_arc(at,r,.0,TAU,63,tone,1.6,true)
	draw_arc(at,r*.89,.0,TAU,56,Color(tone,tone.a*.6),1.,true)
	for i in 8:
		var radial := Vector2.from_angle(TAU*i/8.+turn)
		var side := radial.orthogonal()
		var p := at+radial*r*.381
		var points := PackedVector2Array([at+radial*r*.142,p+side*r*.147,
			at+(radial*.69+side*.135)*r,at+radial*.817*r,
			at+(radial*.69-side*.135)*r,p-side*r*.147,at+radial*r*.142])
		draw_polyline(points,tone,1.54,true)
		draw_circle(at+radial*r*.561,r*.043,tone,true,-1.,true)
	draw_circle(at,r*.094,tone,true,-1.,true)


func seal(at:Vector2, words:String) -> void:
	draw_set_transform(at,-.064,Vector2.ONE)
	var box := Rect2(-23,-42,46,84)
	draw_rect(box,Color("af301e"))
	draw_rect(box.grow(-3.),Color("f3cc99"),false,1.55,true)
	vertical(words,Vector2(0,-6),29,34,Color("ffe4af"),title,false)
	for i in 17:
		var delta := Vector2(cos(i*19.)*22.,sin(i*5.6)*39.)
		draw_circle(delta,1.+.875*sin(i*2.53),Color("862617"))
	draw_set_transform(Vector2.ZERO,.0,Vector2.ONE)


func hairline(a:Vector2,b:Vector2,tone:=SILT) -> void:
	draw_line(a,b,tone,1.28,true)


func ribbon(at:Vector2, length:float, height:float, color:Color, alpha:=1.) -> void:
	var end := at+Vector2(length,0)
	var h := height*.5
	var points := PackedVector2Array([at+Vector2(-14,-h*.6),at+Vector2(0,-h),end+Vector2(21,-h*.93),
		end+Vector2(-5,-h*.52),end+Vector2(26,-h*.37),end+Vector2(2,0),
		end+Vector2(14,h*.38),end+Vector2(-6,h*.65),end+Vector2(5,h),
		at+Vector2(-20,h*.9),at+Vector2(0,h*.61),at+Vector2(-28,0)])
	draw_colored_polygon(points,Color(color,alpha))
	for i in 5:
		var y := h*(1.-float(i)*.48)
		draw_line(at+Vector2(-25.+21.*sin(11.*i),y),end+Vector2(21.+27.*cos(3.41*i),y+2.),Color(color,alpha*.72),1.6,true)


func meter(at:Vector2, width:float, h:float, value:float, previous:float, pigment:Color,
		bright:Color, alpha:=1.) -> void:
	ribbon(at,width,h+12.,ASH,.78*alpha)
	var end := Vector2(width,.0)
	var hem := Vector2(.0,h*.5+2.5)
	draw_rect(Rect2(at-hem,Vector2(width,h+5.)),Color(NIGHT,alpha*.85))
	if previous>value:
		draw_rect(Rect2(at-hem+Vector2(0,2),Vector2(width*previous,h+1.)),Color("d59b54",.93*alpha))
	if value>.0:
		var span := width*clampf(value,.0,1.)
		draw_rect(Rect2(at-Vector2(0,.5*h),Vector2(span,h)),Color(pigment,alpha))
		draw_rect(Rect2(at-Vector2(0,.386*h),Vector2(span,.355*h)),Color(bright,.52*alpha))
		draw_line(at+Vector2(0,-.468*h),at+Vector2(span,-.468*h),Color(bright,.95*alpha),1.61,true)
		draw_line(at+Vector2(span,-.52*h),at+Vector2(span,.5*h),Color(PAPER,.71*alpha),1.6,true)
	hairline(at-hem,at+end-hem,Color(LINE,.83*alpha))
	hairline(at+hem,at+end+hem,Color(LINE,.58*alpha))
	diamond(at+end+Vector2(6,0),h*.41,Color(GOLD,.88*alpha),1.7)
