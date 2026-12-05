extends SceneTree

class Feature extends Node2D:
	var icon=load("res://assets/brand/app-icon.png")
	var title=load("res://assets/ui/font.ttf")
	var body=ThemeDB.fallback_font
	func _draw() -> void:
		draw_rect(Rect2(0,0,1024,500),Color("102b44"))
		for i in 18:
			draw_circle(Vector2(690+i*22,30+i*15),130,Color(0.21,0.64,0.65,0.04))
		draw_circle(Vector2(825,312),218,Color("6ab6c7"))
		draw_circle(Vector2(825,312),172,Color("8bd1dc"))
		for i in 12:
			var p=Vector2(650+i*29,220+(i*47)%230)
			draw_line(p,p+Vector2(55,-8),Color("d1e9ed"),3,true)
		draw_circle(Vector2(870,200),62,Color("14334c"))
		draw_circle(Vector2(870,200),56,Color("ed805e"))
		draw_circle(Vector2(870,200),40,Color("fff1d1"))
		draw_circle(Vector2(870,200),23,Color("5bb9c9"))
		draw_circle(Vector2(870,200),9,Color("14334c"))
		draw_texture_rect(icon,Rect2(655,248,190,190),false)
		draw_string(title,Vector2(58,155),"SNOWPOST",HORIZONTAL_ALIGNMENT_LEFT,-1,65,Color("fff1d1"))
		draw_string(title,Vector2(58,235),"SLIDE",HORIZONTAL_ALIGNMENT_LEFT,-1,65,Color("83dcd5"))
		draw_string(body,Vector2(62,315),"Pull back. Release. Deliver.",HORIZONTAL_ALIGNMENT_LEFT,-1,32,Color("fff1d1"))
		draw_string(body,Vector2(62,368),"Send a little warmth across the ice.",HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color("b9dce4"))
		draw_line(Vector2(62,410),Vector2(480,410),Color("ed805e"),5,true)

func _initialize() -> void:call_deferred("run")
func run() -> void:
	var viewport=SubViewport.new();viewport.size=Vector2i(1024,500);viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport);viewport.add_child(Feature.new())
	for i in 10:await process_frame
	await RenderingServer.frame_post_draw
	var img=viewport.get_texture().get_image();img.convert(Image.FORMAT_RGB8)
	var result=img.save_png("res://marketing/feature-graphic.png")
	viewport.queue_free();await process_frame
	quit(result)
