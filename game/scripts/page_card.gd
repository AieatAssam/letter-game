class_name PageCard extends PaperButton
## One world on the map, as a page of the book. Robbed pages are pale until they are saved.
func setup(w: String, c: Dictionary, open: bool, done: bool, port: bool, i: int) -> void:
	face.size = size; face.pivot_offset = size * .5; sound = "button" if open else "nope"
	var clip := Control.new(); clip.clip_contents = true; clip.position = Vector2(12, 10); clip.size = size - Vector2(24, 24); clip.mouse_filter = MOUSE_FILTER_IGNORE
	var fr := NinePatchRect.new(); fr.texture = UI.tx("panel"); fr.mouse_filter = MOUSE_FILTER_IGNORE; for k in 4: fr.set_patch_margin(k, 80)
	fr.scale = Vector2(.7, .7); fr.size = size / .7; face.add_child(fr); face.add_child(clip); clip.position = Vector2(26, 24); clip.size = size - Vector2(52, 54)
	var t := TextureRect.new(); t.texture = Data.tex(w, "backdrop"); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.size = clip.size; t.mouse_filter = MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = "shader_type canvas_item; uniform float k; void fragment(){ vec4 c = texture(TEXTURE, UV); float l = dot(c.rgb, vec3(.3,.59,.11)); COLOR = vec4(mix(mix(vec3(.72,.69,.68), vec3(.98,.96,.92), smoothstep(.0,.7,l)), c.rgb, k), 1.0); }"
	m.set_shader_parameter("k", 1.0 if done else (.45 if open else .0)); t.material = m; clip.add_child(t)
	var bs := minf(clip.size.y * 1.02, clip.size.x * .5) if port else clip.size.x * .92
	var b := UI.pic(Data.tex(w, "boss"), Vector2(bs, bs)); b.position = Vector2(clip.size.x - bs - 6, clip.size.y - bs * .98) if port else Vector2((clip.size.x - bs) * .5, clip.size.y - bs - 10); b.modulate = Color.WHITE if open else Color(.35, .28, .36, .55); clip.add_child(b)
	var tw := (clip.size.x - bs - 120 if port else clip.size.x * .92)
	var l := UI.label(c.title, 54 if port else 40, UI.INK, UI.bold(), 22); var s := UI.label(c.boss if open else "Save the page before this one", 36 if port else 32, UI.INK, UI.body(), 16)
	if port:
		l.position = Vector2(14, 12); l.size = Vector2(tw, 80); s.position = Vector2(14, 86); s.size = Vector2(tw, 50); UI.fit(l, tw); UI.fit(s, tw)
		for x in [l, s]: x.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	else:
		for x in [l, s]: x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; x.vertical_alignment = VERTICAL_ALIGNMENT_TOP; x.add_theme_constant_override("line_spacing", -4)
		l.position = Vector2(clip.size.x * .04, 14); l.size = Vector2(tw, 136); s.position = Vector2(clip.size.x * .04, 150); s.size = Vector2(tw, 100)
	clip.add_child(l); clip.add_child(s)
	var ic := UI.icon("star" if done else ("i_play" if open else "i_lock"), 96); ic.position = Vector2(clip.size.x - bs - 88, (clip.size.y - 96) * .5) if port else Vector2((clip.size.x - 96) * .5, 250); clip.add_child(ic)
