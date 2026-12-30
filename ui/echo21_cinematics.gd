extends CanvasLayer
## Echo-21 — bağımsız prosedürel sinematik sistemi.
## Standalone CanvasLayer: 10 atmospheric clip, hepsi özel Control._draw ile
## geometrik sci-fi siluet olarak çizilir; tween'li zamanlı hareket, fade,
## Türkçe altyazı ve (varsa) assets/audio altından dinamik ses.
## Bu çizimler artık 3B sahnelerdeki ekranların görüntüsünü oluşturur.
##
## Kullanım:
##   var cine := load("res://ui/echo21_cinematics.gd").new()
##   add_child(cine)
##   cine.finished.connect(_on_cine_finished)
##   cine.play("launch", player_camera, focus_point)
##
## API: play(id, camera=null, focal=ZERO) / is_playing() / skip() / signal finished(id)
## skip(): "launch" clipi ilk 3 saniye boyunca atlanamaz. Sonrasında da kalkış kesilmez.

signal finished(id: String)

const Stage := preload("res://ui/echo21_stage.gd")
const Kit := preload("res://ui/kit.gd")
const FADE_IN := .38
const FADE_OUT := .43
const SUB_HOLD := 2.6 # bir altyazının ekranda kalma süresi

const CLIPS := {
	"distress":{"duration":4., "slate":"USV-04   /   KÖPRÜ", "monitor":"approach"},
	"lights_on":{"duration":3., "slate":"USV-04   /   GÜÇ HATTI"},
	"evacuation":{"duration":3.5, "slate":"USV-04   /   KARANTİNA", "monitor":"arrival"},
	"ghost_sacrifice":{"duration":6., "slate":"USV-04   /   TAHLİYE"},
	"approach":{"duration":5., "slate":"KAPSÜL   /   04"},
	"arrival":{"duration":4., "slate":"KIYI   /   09"},
	"first_breath":{"duration":3.5, "slate":"KIYI   /   YAŞAM DESTEĞİ"},
	"human_departure":{"duration":6., "slate":"KIYI   /   HAVA KİLİDİ"},
	"lab_reveal":{"duration":6.5, "slate":"SARNIÇ   /   12", "monitor":"lab_reveal"},
	"knock":{"duration":4., "slate":"SARNIÇ   /   UYKU ODASI"},
	"warp":{"duration":4.5, "slate":"KORO   /   13"},
	"silence":{"duration":3.5, "slate":"KORO   /   ÇEKİRDEK"},
	"tunnel":{"duration":5., "slate":"YÜZEY HATTI   /   TÜNEL"},
	"hangar_reveal":{"duration":5., "slate":"TAHLİYE   /   HANGAR"},
	"bait":{"duration":3.5, "slate":"TAHLİYE   /   SES YEMİ"},
	"boss_fall":{"duration":4.5, "slate":"TAHLİYE   /   MEKİK ALTI"},
	"launch":{"duration":7., "slate":""},
}

## Kısa Türkçe altyazılar: [başlangıç_saniyesi, metin]
const SUBTITLES := {
	"distress":[{"t":.42,"text":"Telsizde tek bir ses var. “Mavi ışığın peşinden gel.”"}],
	"lights_on":[{"t":.35,"text":"“İlk jeneratör çalışıyor. Üç tane kaldı.”"}],
	"evacuation":[{"t":.33,"text":"“Kilit açıldı. Kapsüle koş!”"}],
	"ghost_sacrifice":[
		{"t":.37,"text":"“Kapıyı içeriden tutmam gerek.”"},
		{"t":2.78,"text":"“Arkana bakma. Git.”"},{"t":4.23,"text":"“İçerideyim. Hâlâ seni duyuyorum.”"}],
	"approach":[
		{"t":.36,"text":"USV-04 ile bağlantı kesildi."},
		{"t":2.43,"text":"Rehberin sinyali gemide kaldı."}],
	"arrival":[{"t":.56,"text":"On yedi dakika sonra, Kıyı’dan bir çağrı geldi."}],
	"first_breath":[{"t":.4,"text":"Derya   “Hava geliyor. Seni duyuyorum.”"}],
	"human_departure":[
		{"t":.42,"text":"Derya   “Hasta hattı açılana kadar buradayım.”"},
		{"t":3.04,"text":"“Dışarıda sesimi duyarsan cevap verme.”"}],
	"lab_reveal":[
		{"t":.45,"text":"Cem   “Kıyı’ya tek kapsül düştü.”"},
		{"t":3.12,"text":"“Peki neden iki ayrı kaçış anın var?”"}],
	"knock":[{"t":1.96,"text":"Ali   “Abla?”"}],
	"warp":[
		{"t":.39,"text":"“O sesi duyuyor musun?”"},
		{"t":2.02,"text":"“Bükücü duvarları yerinden söküyor.”"}],
	"silence":[{"t":.43,"text":"Koro sustu. Hasta hattı açıldı."}],
	"tunnel":[
		{"t":.34,"text":"Cem   “Hasta hattı mekiğe çıktı.”"},
		{"t":2.53,"text":"“Sen tünelden gel. Kapıyı tutuyoruz.”"}],
	"hangar_reveal":[
		{"t":.4,"text":"“Hangarı ele geçirmişler.”"},
		{"t":2.44,"text":"“Dikkat et. Biri mekiğin altında.”"}],
	"bait":[{"t":.38,"text":"“Sesi takip ediyor. Şimdi!”"}],
	"boss_fall":[{"t":2.02,"text":"“Yol açık. Seni bekliyoruz.”"}],
	"launch":[],
}

## Opsiyonel sesler — dosya yoksa sessizce geçilir (dinamik yükme).
# Cue time in seconds, sample name, gain in dB, pitch ratio.
const CLIP_AUDIO := {
	"distress":[[.13,"radio_static",-25,.86],[.42,"guide_0",-2,1.],[1.15,"watcher_ping",-14,1.2],[2.4,"hull_scrape",-15,.66]],
	"lights_on":[[.11,"generator_start",-12,.91],[.35,"guide_1",-2,1.],[1.28,"surge_on",-11,.87]],
	"evacuation":[[.09,"radio_beep",-17,.91],[.33,"guide_3",-2,1.],[.53,"p2_door",-8,.81],[2.06,"radio_static",-15,.7]],
	"ghost_sacrifice":[[.23,"door_heavy",-13,.74],[.37,"guide_4",-1,.89],[1.45,"hull_scrape",-9,.64],[2.47,"p2_pulse",-13,.63],[2.78,"guide_5",-1,.89],[3.48,"surge_off",-9,.78],[3.94,"p2_thud",-7,.76]],
	"approach":[[.12,"generator_loop",-14,.68],[1.84,"radio_static",-12,.62],[3.44,"p2_radio",-12,.68]],
	"arrival":[[.09,"generator_start",-11,.6],[2.14,"p2_thud",-5,.83],[3.07,"radio_beep",-11,1.03]],
	"first_breath":[[.03,"p2_machine",-7,.89],[.84,"p2_breath",-9,1.04]],
	"human_departure":[[.15,"p2_bed1_loop",-18,.78],[1.92,"door_heavy",-7,.84],[3.61,"p2_thud",-9,.86],[4.35,"surge_off",-10,.66]],
	"lab_reveal":[[.05,"p2_machine",-9,.7],[1.68,"p2_radio",-10,.92],[3.92,"p2_pulse",-12,.77],[4.62,"p2_whisper0",-15,.9]],
	"knock":[[.72,"breacher_step",-12,1.13],[1.26,"breacher_step",-12,1.16],[1.8,"breacher_step",-12,1.1],[2.07,"p2_breath",-9,.9]],
	"warp":[[.03,"hull_scrape",-8,.53],[1.14,"surge_on",-10,.83],[2.33,"p2_dinleyici",-10,.83]],
	"silence":[[.04,"p2_koro",-11,1.36],[1.05,"surge_off",-8,.82],[2.27,"p2_door",-10,1.16]],
	"tunnel":[[.02,"ambience_loop",-12,.68],[.33,"radio_static",-13,.83],[3.84,"radio_beep",-14,.87]],
	"hangar_reveal":[[.1,"generator_start",-8,.71],[1.84,"p2_thud",-9,.83],[3.22,"breacher_roar",-10,.89]],
	"bait":[[.02,"p2_pulse",-7,1.07],[.68,"brute_bellow",-10,.79],[2.36,"crank",-10,.75]],
	"boss_fall":[[.02,"rupture",-7,.65],[.42,"creature_hit",-8,.52],[1.56,"p2_thud",-4,.65],[2.91,"p2_door",-12,1.15]],
	"launch":[[.03,"generator_start",-11,.52],[.87,"surge_on",-12,.7],[1.15,"generator_loop",-8,.54],[1.49,"p2_thud",-9,.47],[2.05,"p2_ending",-8,.83]],
}

# --- Tween'lenen clip durumu (çizim bunu okur) ---
class ClipState extends RefCounted:
	var shutter := 0.0   # ghost: kapak kapanma 0..1
	var guide_a := 1.0   # ghost: mavi rehber alfa
	var pod_run := 0.0   # ghost: pod kaçış ilerlemesi
	var approach := 0.0  # pod gezegene yaklaşma
	var land := 0.0      # iniş
	var door := 0.0      # çıkış: kapı kapanma
	var warmth := 1.0    # 1 sıcak -> 0 ürkütücü
	var fold := 0.0      # warp katlanma
	var reveal := 0.0    # lab: nöral açılım
	var scan := 0.0      # tunnel: pencere kaydırma
	var lights := 0.0    # hangar: ışıklar
	var fall := 0.0      # boss düşüş
	var lift := 0.0      # launch tırmanış

# --- Tüm görseller: prosedürel _draw, viewport'a göreli koordinatlar ---
class SceneCanvas extends Control:
	var clip_id := ""
	var t_now := 0.0
	var s: ClipState
	var parallax := Vector2.ZERO
	var _off := Vector2.ZERO

	const INK := Color("05070a")
	const GUIDE := Color(0.36, 0.66, 1.0)
	const BLUE := Color("62e1ff")
	const RUST := Color("8a3b1d")
	const RUST_D := Color("3a160c")
	const AMBER := Color("ffab3f")
	const CRIMSON := Color("ff475a")
	const EMERALD := Color("41e09c")

	func _draw() -> void:
		if s == null or clip_id == "":
			return
		var vp := size
		if vp.x < 8.0 or vp.y < 8.0:
			return
		_off = parallax
		var t := t_now
		match clip_id:
			"ghost_sacrifice": _draw_ghost(vp, t)
			"approach": _draw_approach(vp, t)
			"arrival": _draw_arrival(vp, t)
			"human_departure": _draw_departure(vp, t)
			"warp": _draw_warp(vp, t)
			"lab_reveal": _draw_lab(vp, t)
			"tunnel": _draw_tunnel(vp, t)
			"hangar_reveal": _draw_hangar(vp, t)
			"boss_fall": _draw_boss(vp, t)
			"launch": _draw_launch(vp, t)

	# --- yardımcılar (tümü normalize koordinat; _pt viewport'a ölçekler) ---
	func _pt(vp: Vector2, nx: float, ny: float) -> Vector2:
		return Vector2(nx * vp.x, ny * vp.y) + _off

	func _h(x: float) -> float:
		return fposmod(absf(sin(x * 12.9898) * 43758.5453), 1.0)

	func _poly(pts: Array, col: Color) -> void:
		var arr := PackedVector2Array()
		for p in pts:
			arr.append(Vector2(p[0], p[1]))
		draw_colored_polygon(arr, col)

	func _glow(pos: Vector2, r: float, col: Color) -> void:
		draw_circle(pos, r * 1.7, Color(col.r, col.g, col.b, col.a * 0.22))
		draw_circle(pos, r * 1.0, Color(col.r, col.g, col.b, col.a * 0.45))
		draw_circle(pos, r * 0.5, Color(col.r, col.g, col.b, col.a * 0.85))

	func _bands(vp: Vector2, top: Color, bot: Color, n: int = 20) -> void:
		for i in n:
			var f0 := float(i) / n
			var f1 := float(i + 1) / n
			draw_rect(Rect2(Vector2(0.0, f0 * vp.y - 0.5), Vector2(vp.x, (f1 - f0) * vp.y + 1.0)), top.lerp(bot, f0))

	func _stars(vp: Vector2, t: float, n: int, sd: float) -> void:
		for i in n:
			var rx := _h(i * 1.71 + sd)
			var ry := _h(i * 3.13 + sd + 7.7) * 0.7
			var tw := 0.5 + 0.5 * sin(t * (0.7 + rx * 2.2) + i * 1.3)
			var r := maxf(1.0, vp.x * 0.0011 * (0.6 + tw * 0.8))
			draw_circle(Vector2(rx * vp.x, ry * vp.y), r, Color(0.85, 0.9, 1.0, 0.15 + 0.4 * tw))

	func _bez(a: Vector2, b: Vector2, c: Vector2, u: float) -> Vector2:
		return a * (1.0 - u) * (1.0 - u) + b * 2.0 * (1.0 - u) * u + c * u * u

	func _vignette(vp: Vector2, a: float) -> void:
		var e := vp * 0.06
		draw_rect(Rect2(Vector2.ZERO, Vector2(vp.x, e.y)), Color(0, 0, 0, a))
		draw_rect(Rect2(Vector2(0, vp.y - e.y), Vector2(vp.x, e.y)), Color(0, 0, 0, a))
		draw_rect(Rect2(Vector2.ZERO, Vector2(e.x, vp.y)), Color(0, 0, 0, a))
		draw_rect(Rect2(Vector2(vp.x - e.x, 0), Vector2(e.x, vp.y)), Color(0, 0, 0, a))

	## Yan görünüşü gemi silueti (burun sağa), c = merkez (piksel)
	func _ship_side(vp: Vector2, c: Vector2, w: float, body: Color, glow_col: Color, glow_a: float, t: float) -> void:
		var W := w * vp.x
		var H := W * 0.30
		_poly([
			c + Vector2(-0.50 * W, 0.00 * H),
			c + Vector2(-0.30 * W, -0.18 * H),
			c + Vector2(0.26 * W, -0.18 * H),
			c + Vector2(0.50 * W, 0.00 * H),
			c + Vector2(0.26 * W, 0.18 * H),
			c + Vector2(-0.30 * W, 0.18 * H),
		], body)
		_poly([
			c + Vector2(-0.16 * W, -0.18 * H),
			c + Vector2(-0.02 * W, -0.46 * H),
			c + Vector2(0.10 * W, -0.18 * H),
		], body)
		if glow_a > 0.01:
			_glow(c + Vector2(-0.54 * W, 0.0), W * 0.14, Color(glow_col.r, glow_col.g, glow_col.b, glow_a))
		var bl := 0.5 + 0.5 * sin(t * 6.0)
		draw_circle(c + Vector2(0.30 * W, -0.10 * H), maxf(1.5, W * 0.02), Color(1.0, 0.3, 0.35, 0.25 + 0.7 * bl))

	## Dikey görünüşü gemi (burun yukarı), launch için. plume: egzoz uzunluğu 0..~1.5
	func _ship_up(vp: Vector2, c: Vector2, H: float, body: Color, t: float, plume: float) -> void:
		var W := H * 0.34
		_poly([
			c + Vector2(0.00 * W, -0.50 * H),
			c + Vector2(0.18 * W, -0.14 * H),
			c + Vector2(0.18 * W, 0.30 * H),
			c + Vector2(0.46 * W, 0.50 * H),
			c + Vector2(0.46 * W, 0.56 * H),
			c + Vector2(-0.46 * W, 0.56 * H),
			c + Vector2(-0.46 * W, 0.50 * H),
			c + Vector2(-0.18 * W, 0.30 * H),
			c + Vector2(-0.18 * W, -0.14 * H),
		], body)
		draw_circle(c + Vector2(0.0, -0.18 * H), W * 0.11, Color(0.5, 0.85, 1.0, 0.65))
		if plume > 0.01:
			var base := c + Vector2(0.0, 0.56 * H)
			var flick := 0.75 + 0.25 * sin(t * 41.0) + 0.12 * sin(t * 67.0)
			var L := plume * H * 1.6 * flick
			_poly([
				base + Vector2(-0.17 * W, 0.0),
				base + Vector2(0.17 * W, 0.0),
				base + Vector2(0.0, L),
			], Color(1.0, 0.45, 0.15, 0.55))
			_poly([
				base + Vector2(-0.08 * W, 0.0),
				base + Vector2(0.08 * W, 0.0),
				base + Vector2(0.0, L * 0.6),
			], Color(1.0, 0.85, 0.5, 0.85))
			_glow(base + Vector2(0.0, L * 0.2), W * 0.55, Color(1.0, 0.6, 0.25, 0.28 * minf(plume, 1.0)))

	## Basit geometrik insan silueti, feet = ayak noktası
	func _figure(feet: Vector2, h: float, col: Color) -> void:
		draw_circle(feet + Vector2(0.0, -0.90 * h), 0.10 * h, col)
		_poly([
			feet + Vector2(-0.13 * h, -0.78 * h),
			feet + Vector2(0.13 * h, -0.78 * h),
			feet + Vector2(0.09 * h, -0.38 * h),
			feet + Vector2(-0.09 * h, -0.38 * h),
		], col)
		var lw := maxf(2.0, h * 0.08)
		draw_line(feet + Vector2(-0.05 * h, -0.40 * h), feet + Vector2(-0.11 * h, 0.0), col, lw)
		draw_line(feet + Vector2(0.05 * h, -0.40 * h), feet + Vector2(0.11 * h, 0.0), col, lw)

	# ------------------------- 1) GHOST_SACRIFICE -------------------------
	# Mavi rehber kapanan panjikareyi fiziksel tutar, solar; pilot pod kaçarcasına çıkar.
	func _draw_ghost(vp: Vector2, t: float) -> void:
		_bands(vp, Color("04060b"), Color("0a0e18"))
		# kırmızı alarm nabzı
		var alarm := 0.5 + 0.5 * sin(t * 4.2)
		for nx in [0.12, 0.88]:
			var p := _pt(vp, nx, 0.07)
			_glow(p, vp.y * 0.05, Color(CRIMSON.r, CRIMSON.g, CRIMSON.b, 0.10 + 0.14 * alarm))
		# zemin
		draw_rect(Rect2(_pt(vp, 0.0, 0.86), Vector2(vp.x, 0.14 * vp.y)), Color("0d1119"))
		draw_line(_pt(vp, 0.0, 0.86), _pt(vp, 1.0, 0.86), Color("1d2733"), 2.0)
		# kapak (shutter)
		var sy := lerpf(-0.2, 0.62, s.shutter) # alt kenar (normalize)
		var x0 := 0.18
		var ww := 0.64
		draw_rect(Rect2(_pt(vp, x0, -0.25), Vector2(ww * vp.x, (sy + 0.25) * vp.y)), Color("121924"))
		for i in 6: # panel çizgileri
			var ly := -0.25 + (sy + 0.25) * float(i) / 6.0
			if ly < sy:
				draw_line(_pt(vp, x0, ly), _pt(vp, x0 + ww, ly), Color("1e2937"), 2.0)
		# tehlike bandı (chevron) alt kenarda
		var edge_y := sy * vp.y + _off.y
		var cx := (x0 + ww * 0.5) * vp.x + _off.x
		var cw := ww * vp.x
		var step := vp.x * 0.045
		var k := 0
		var xx := cx - cw * 0.5
		while xx < cx + cw * 0.5:
			_poly([
				Vector2(xx, edge_y),
				Vector2(xx + step * 0.5, edge_y + vp.y * 0.022),
				Vector2(xx + step, edge_y),
			], Color(0.13, 0.16, 0.2, 0.9) if k % 2 == 0 else Color(0.75, 0.62, 0.2, 0.55))
			xx += step
			k += 1
		draw_rect(Rect2(Vector2(cx - cw * 0.5, edge_y - 3.0), Vector2(cw, 4.0)), Color(0.35, 0.7, 1.0, 0.5))
		# mavi rehber: kaputa yapışmış, strained duruş
		if s.guide_a > 0.01:
			var strain := 0.006 * sin(t * 11.0)
			var a := s.guide_a
			var feet := _pt(vp, 0.5 + strain, 0.86)
			var hh := vp.y * 0.30
			var hand_y := minf(feet.y - hh * 0.95, edge_y + 2.0)
			var col := Color(GUIDE.r, GUIDE.g, GUIDE.b, a)
			_glow(feet + Vector2(0.0, -hh * 0.5), hh * 0.55, Color(GUIDE.r, GUIDE.g, GUIDE.b, a * 0.30))
			# bacaklar
			var lw := maxf(2.5, hh * 0.09)
			draw_line(feet + Vector2(-hh * 0.16, 0.0), feet + Vector2(0.0, -hh * 0.45), col, lw)
			draw_line(feet + Vector2(hh * 0.18, 0.0), feet + Vector2(0.0, -hh * 0.45), col, lw)
			# gövde
			_poly([
				feet + Vector2(-hh * 0.11, -hh * 0.45),
				feet + Vector2(hh * 0.11, -hh * 0.45),
				feet + Vector2(hh * 0.14, -hh * 0.78),
				feet + Vector2(-hh * 0.14, -hh * 0.78),
			], col)
			# kollar kaputa dayanıyor
			draw_line(feet + Vector2(-hh * 0.13, -hh * 0.72), Vector2(feet.x - hh * 0.2, hand_y), col, lw * 0.8)
			draw_line(feet + Vector2(hh * 0.13, -hh * 0.72), Vector2(feet.x + hh * 0.2, hand_y), col, lw * 0.8)
			# kafa
			draw_circle(feet + Vector2(strain * vp.x, -hh * 0.88), hh * 0.09, Color(0.7, 0.88, 1.0, a))
		# pilot pod: Bézier yayıyla sağ üstten kaçar
		if s.pod_run > 0.001:
			var u := s.pod_run
			var pos := _bez(_pt(vp, 0.50, 0.80), _pt(vp, 0.66, 0.40), _pt(vp, 1.14, 0.08), u)
			var trail := _bez(_pt(vp, 0.50, 0.80), _pt(vp, 0.66, 0.40), _pt(vp, 1.14, 0.08), maxf(0.0, u - 0.12))
			draw_line(trail, pos, Color(0.5, 0.8, 1.0, 0.35), 3.0)
			_ship_side(vp, pos, 0.075, Color("1c242e"), BLUE, 0.7, t)
		_vignette(vp, 0.35)

	# --------------------------- 2) APPROACH ---------------------------
	# Pod, paslı kayalık gezegene yaklaşır.
	func _draw_approach(vp: Vector2, t: float) -> void:
		_bands(vp, Color("03040a"), Color("160b07"))
		_stars(vp, t, 90, 3.0)
		# gezegen
		var pc := _pt(vp, 0.70, 1.02)
		var pr := vp.y * 0.66
		draw_circle(pc, pr, RUST_D)
		for i in 7: # kraterler
			var ang := _h(i * 5.3) * TAU
			var rr := pr * (0.25 + 0.55 * _h(i * 9.1))
			var cp := pc + Vector2(cos(ang), sin(ang)) * rr * 0.8
			if cp.y < vp.y + pr:
				draw_circle(cp, pr * (0.05 + 0.07 * _h(i * 2.7)), Color("2a0f07"))
		draw_arc(pc, pr, PI * 1.02, PI * 1.85, 56, Color(RUST.r, RUST.g, RUST.b, 0.85), maxf(3.0, vp.y * 0.006))
		draw_arc(pc, pr * 1.03, PI * 1.05, PI * 1.8, 56, Color(RUST.r, RUST.g, RUST.b, 0.18), maxf(6.0, vp.y * 0.014))
		# toz zerreleri
		for i in 14:
			var dx := fposmod(_h(i * 4.7) + t * 0.015 * (0.4 + _h(i)), 1.0)
			var dy := 0.35 + _h(i * 8.3) * 0.6
			draw_circle(_pt(vp, dx, dy), maxf(1.0, vp.y * 0.0022), Color(0.7, 0.45, 0.3, 0.25))
		# pod yaklaşırken büyür
		var u := s.approach
		var pos := _pt(vp, lerpf(0.10, 0.40, u), lerpf(0.22, 0.44, u))
		var w := lerpf(0.085, 0.16, u)
		_ship_side(vp, pos, w, Color("1a222c"), BLUE, 0.55, t)
		draw_line(pos + Vector2(-w * vp.x * 0.9, 0.0), pos + Vector2(-w * vp.x * 0.35, 0.0), Color(0.5, 0.8, 1.0, 0.2), 2.0)
		_vignette(vp, 0.3)

	# --------------------------- 3) ARRIVAL ---------------------------
	# İniş: landerconar, toz kalkar, ufukta yapı ışıkları.
	func _draw_arrival(vp: Vector2, t: float) -> void:
		_bands(vp, Color("0a0508"), Color("2c1008"))
		_stars(vp, t, 45, 7.0)
		# uzak yapılar + ışıklar
		for i in 4:
			var bx := 0.08 + i * 0.24 + _h(i * 3.3) * 0.08
			var bh := 0.05 + _h(i * 6.1) * 0.09
			draw_rect(Rect2(_pt(vp, bx, 0.68 - bh), Vector2(0.035 * vp.x, bh * vp.y)), Color("160a08"))
			var bl := 0.5 + 0.5 * sin(t * (2.0 + _h(i) * 3.0) + i * 2.0)
			draw_circle(_pt(vp, bx + 0.017, 0.68 - bh * 0.7), maxf(1.5, vp.y * 0.004), Color(AMBER.r, AMBER.g, AMBER.b, 0.3 + 0.6 * bl))
		# zemin
		draw_rect(Rect2(_pt(vp, 0.0, 0.68), Vector2(vp.x, 0.32 * vp.y)), Color("22100a"))
		draw_line(_pt(vp, 0.0, 0.68), _pt(vp, 1.0, 0.68), Color("4a2413"), 2.0)
		# lander
		var u := s.land
		var cy := lerpf(0.08, 0.555, u)
		var c := _pt(vp, 0.5, cy)
		_ship_side(vp, c, 0.22, Color("1b222c"), EMERALD, 0.5 * (1.0 - u) + 0.15, t)
		if u > 0.55: # iniş ayakları
			var ext := clampf((u - 0.55) / 0.45, 0.0, 1.0)
			var gy := 0.68 * vp.y + _off.y
			var lw := maxf(3.0, vp.y * 0.006)
			draw_line(c + Vector2(-0.06 * vp.x, 0.03 * vp.y), Vector2(c.x - 0.10 * vp.x, lerpf(c.y + 0.05 * vp.y, gy, ext)), Color("2a333f"), lw)
			draw_line(c + Vector2(0.06 * vp.x, 0.03 * vp.y), Vector2(c.x + 0.10 * vp.x, lerpf(c.y + 0.05 * vp.y, gy, ext)), Color("2a333f"), lw)
		# temas tozu
		var dt := t - 2.2
		if dt > 0.0 and dt < 1.4:
			var k := dt / 1.4
			var cp2 := _pt(vp, 0.5, 0.68)
			for i in 8:
				var dir := (float(i) / 8.0 - 0.5) * 2.0
				var rp := cp2 + Vector2(dir * k * vp.x * 0.22, -k * vp.y * 0.02 * _h(i * 2.2))
				draw_circle(rp, vp.y * (0.015 + k * 0.05) * (0.6 + _h(i) * 0.8), Color(0.55, 0.35, 0.22, 0.30 * (1.0 - k)))
		# beacon
		var bc := 0.5 + 0.5 * sin(t * 9.0)
		_glow(c + Vector2(0.0, -0.045 * vp.y), vp.y * 0.012, Color(CRIMSON.r, CRIMSON.g, CRIMSON.b, 0.3 + 0.6 * bc))
		_vignette(vp, 0.3)

	# ----------------------- 4) HUMAN_DEPARTURE -----------------------
	# Kapı kapanır, ışıklar sıcakta ürkütücü mavime döner.
	func _draw_departure(vp: Vector2, t: float) -> void:
		_bands(vp, Color("0b0d10"), Color("06070b"))
		# koridor perspektifi
		var dl := _pt(vp, 0.44, 0.32)
		var dr := _pt(vp, 0.56, 0.32)
		var dbl := _pt(vp, 0.44, 0.74)
		var dbr := _pt(vp, 0.56, 0.74)
		for corner in [Vector2(0.0, 0.06), Vector2(1.0, 0.06), Vector2(0.0, 0.94), Vector2(1.0, 0.94)]:
			var target := dl if corner.x < 0.5 and corner.y < 0.5 else (dr if corner.y < 0.5 else (dbl if corner.x < 0.5 else dbr))
			draw_line(_pt(vp, corner.x, corner.y), target, Color("161c24"), 2.0)
		for i in 5: # duvar dikişleri
			var fx := lerpf(0.04, 0.40, float(i) / 5.0)
			draw_line(_pt(vp, fx, lerpf(0.10, 0.30, float(i) / 5.0)), _pt(vp, fx, lerpf(0.90, 0.76, float(i) / 5.0)), Color("12161d"), 2.0)
			draw_line(_pt(vp, 1.0 - fx, lerpf(0.10, 0.30, float(i) / 5.0)), _pt(vp, 1.0 - fx, lerpf(0.90, 0.76, float(i) / 5.0)), Color("12161d"), 2.0)
		# uzakta çıkan figür (kapı kapanmadan önce)
		if t < 3.2:
			var fx2 := lerpf(0.52, 0.22, clampf(t / 2.6, 0.0, 1.0))
			var fa := clampf(1.0 - (t - 2.2) / 1.0, 0.0, 1.0)
			_figure(_pt(vp, fx2, 0.74), vp.y * 0.16, Color(0.05, 0.05, 0.06, fa))
			draw_line(_pt(vp, fx2 - 0.01, 0.74 - 0.14), _pt(vp, fx2 - 0.012, 0.74 - 0.02), Color(AMBER.r, AMBER.g, AMBER.b, 0.25 * fa), 2.0)
		# kapı çerçevesi
		draw_rect(Rect2(dl, Vector2(dr.x - dl.x, dbl.y - dl.y)), Color("232a33"), false, maxf(4.0, vp.x * 0.004))
		# kapak panelleri
		var pw := lerpf(0.008, 0.06, s.door)
		draw_rect(Rect2(_pt(vp, 0.44, 0.32), Vector2(pw * vp.x, 0.42 * vp.y)), Color("1a2028"))
		draw_rect(Rect2(_pt(vp, 0.56 - pw, 0.32), Vector2(pw * vp.x, 0.42 * vp.y)), Color("1a2028"))
		draw_line(_pt(vp, 0.44 + pw, 0.32), _pt(vp, 0.44 + pw, 0.74), Color("2c3540"), 2.0)
		draw_line(_pt(vp, 0.56 - pw, 0.32), _pt(vp, 0.56 - pw, 0.74), Color("2c3540"), 2.0)
		# ışık şeridi: sıcak -> ürkütücü
		var warm := AMBER
		var eerie := Color("9df0e2")
		var mix := 1.0 - s.warmth
		var flick := 1.0 - mix * 0.55 * maxf(0.0, sin(t * 27.0) * sin(t * 13.3))
		var lc := warm.lerp(eerie, mix)
		var seam_x := 0.5
		var strip_a := 0.85 * flick
		draw_rect(Rect2(_pt(vp, seam_x - 0.004, 0.33), Vector2(0.008 * vp.x, 0.40 * vp.y)), Color(lc.r, lc.g, lc.b, strip_a))
		_glow(_pt(vp, seam_x, 0.53), vp.y * 0.10, Color(lc.r, lc.g, lc.b, 0.16 * flick))
		# zemine ışık birikintisi
		draw_rect(Rect2(_pt(vp, 0.40, 0.74), Vector2(0.20 * vp.x, 0.05 * vp.y)), Color(lc.r, lc.g, lc.b, 0.07 * flick))
		_vignette(vp, 0.4)

	# ----------------------------- 5) WARP -----------------------------
	# Katlanan ışık halkaları koridoru.
	func _draw_warp(vp: Vector2, t: float) -> void:
		_bands(vp, Color("02030a"), Color("0a0616"))
		var c := _pt(vp, 0.5, 0.5)
		# radyal hız çizgileri
		for i in 26:
			var ang := float(i) / 26.0 * TAU + s.fold * 0.7
			var r0 := (0.10 + 0.06 * _h(i * 3.7)) * vp.y
			var r1 := r0 + (0.20 + 0.25 * _h(i * 7.1)) * vp.y
			var col := BLUE.lerp(CRIMSON, _h(i * 1.9))
			draw_line(c + Vector2(cos(ang), sin(ang)) * r0, c + Vector2(cos(ang), sin(ang)) * r1, Color(col.r, col.g, col.b, 0.20 + 0.25 * s.fold), 2.0)
		# halkalar
		for k in 10:
			var d := fposmod(float(k) / 10.0 + s.fold * 1.25, 1.0)
			var sc := pow(d, 2.2)
			var half := sc * vp.y * 0.62
			var rot := (s.fold * 1.4 + float(k) * 0.35) * (0.35 if k % 2 == 0 else -0.35)
			var a := sin(d * PI) * 0.85
			var col2 := BLUE.lerp(CRIMSON, d)
			var pts := PackedVector2Array()
			for q in 4:
				var qa := float(q) / 4.0 * TAU + PI * 0.25 + rot
				pts.append(c + Vector2(cos(qa), sin(qa)) * half)
			pts.append(pts[0])
			draw_polyline(pts, Color(col2.r, col2.g, col2.b, a), 2.0 + sc * 7.0)
			# köşe vurguları
			for q in 4:
				draw_circle(pts[q], 2.0 + sc * 4.0, Color(col2.r, col2.g, col2.b, a * 0.8))
		# final flaşı
		var fl := clampf((s.fold - 0.82) / 0.18, 0.0, 1.0)
		if fl > 0.0:
			_glow(c, vp.y * (0.1 + 0.5 * fl), Color(0.9, 0.95, 1.0, fl * 0.9))
		_vignette(vp, 0.25)

	# --------------------------- 6) LAB_REVEAL ---------------------------
	# Nöral bellek: düğüm-ağ, gezilen darbeler, açılan anı siluetleri.
	const LAB_NODES := [
		[0.20, 0.30], [0.35, 0.55], [0.50, 0.34], [0.63, 0.60], [0.78, 0.40],
		[0.50, 0.76], [0.30, 0.18], [0.70, 0.20], [0.14, 0.66], [0.86, 0.66],
	]
	const LAB_EDGES := [
		[0, 1], [1, 2], [2, 3], [3, 4], [2, 5], [5, 3], [6, 0], [7, 4], [8, 1], [9, 3], [6, 2], [7, 3],
	]

	func _draw_lab(vp: Vector2, t: float) -> void:
		_bands(vp, Color("04070c"), Color("070b12"))
		# ızgara
		for i in 15:
			draw_line(_pt(vp, float(i) / 15.0, 0.0), _pt(vp, float(i) / 15.0, 1.0), Color(BLUE.r, BLUE.g, BLUE.b, 0.045), 1.0)
		for i in 9:
			draw_line(_pt(vp, 0.0, float(i) / 9.0), _pt(vp, 1.0, float(i) / 9.0), Color(BLUE.r, BLUE.g, BLUE.b, 0.045), 1.0)
		# merkez komora
		var cc := _pt(vp, 0.5, 0.47)
		draw_arc(cc, vp.y * 0.30, t * 0.4, t * 0.4 + TAU * 0.30, 40, Color(EMERALD.r, EMERALD.g, EMERALD.b, 0.20), 2.0)
		draw_arc(cc, vp.y * 0.34, -t * 0.3, -t * 0.3 + TAU * 0.22, 40, Color(BLUE.r, BLUE.g, BLUE.b, 0.14), 2.0)
		_glow(cc, vp.y * 0.10, Color(EMERALD.r, EMERALD.g, EMERALD.b, 0.10 + 0.06 * sin(t * 2.4)))
		# kenarlar + gezinen darbeler
		var lit := int(floor(s.reveal * LAB_NODES.size() + 0.001))
		for e in LAB_EDGES:
			var a: Vector2 = _pt(vp, LAB_NODES[e[0]][0], LAB_NODES[e[0]][1])
			var b: Vector2 = _pt(vp, LAB_NODES[e[1]][0], LAB_NODES[e[1]][1])
			draw_line(a, b, Color(BLUE.r, BLUE.g, BLUE.b, 0.16), 1.5)
			var p := fposmod(t * 0.45 + e[0] * 0.173 + e[1] * 0.091, 1.0)
			draw_circle(a.lerp(b, p), maxf(2.0, vp.y * 0.004), Color(EMERALD.r, EMERALD.g, EMERALD.b, 0.75))
		# düğümler + anı siluetleri
		for i in LAB_NODES.size():
			var n: Vector2 = _pt(vp, LAB_NODES[i][0], LAB_NODES[i][1])
			var on := i < lit
			if on:
				_glow(n, vp.y * 0.035, Color(EMERALD.r, EMERALD.g, EMERALD.b, 0.35))
				draw_circle(n, maxf(3.0, vp.y * 0.008), Color(0.8, 1.0, 0.9, 0.9))
				_memory_icon(n + Vector2(0.0, -vp.y * 0.075), vp.y * 0.05, i % 4, t)
			else:
				draw_circle(n, maxf(2.5, vp.y * 0.006), Color(BLUE.r, BLUE.g, BLUE.b, 0.25))
		_vignette(vp, 0.35)

	func _memory_icon(c: Vector2, sz: float, kind: int, t: float) -> void:
		var col := Color(0.6, 0.95, 0.85, 0.55 + 0.2 * sin(t * 3.0))
		match kind:
			0: # gezegen
				draw_circle(c, sz * 0.5, col)
				draw_arc(c, sz * 0.75, 0.3, 2.6, 20, Color(col.r, col.g, col.b, 0.5), 1.5)
			1: # pod
				_poly([
					c + Vector2(-sz * 0.6, 0.0), c + Vector2(-sz * 0.3, -sz * 0.28),
					c + Vector2(sz * 0.3, -sz * 0.28), c + Vector2(sz * 0.6, 0.0),
					c + Vector2(sz * 0.3, sz * 0.2), c + Vector2(-sz * 0.3, sz * 0.2),
				], col)
			2: # figür
				_figure(c + Vector2(0.0, sz * 0.5), sz * 1.1, col)
			3: # yaratık dikenleri
				_poly([
					c + Vector2(-sz * 0.5, sz * 0.3), c + Vector2(-sz * 0.2, -sz * 0.5),
					c + Vector2(0.0, sz * 0.0), c + Vector2(sz * 0.25, -sz * 0.4),
					c + Vector2(sz * 0.5, sz * 0.3),
				], col)

	# ----------------------------- 7) TUNNEL -----------------------------
	# Koridor pencerelerinden kayan kızıl gezegen yüzeyi.
	func _draw_tunnel(vp: Vector2, t: float) -> void:
		_bands(vp, Color("060708"), Color("0b0d11"))
		# tavan/zemin konsol ışıkları
		for i in 10:
			var lx := fposmod(float(i) / 10.0 - s.scan * 0.8, 1.0)
			var bl := 0.5 + 0.5 * sin(t * 5.0 + i * 1.7)
			draw_circle(_pt(vp, lx, 0.12), maxf(1.5, vp.y * 0.003), Color(AMBER.r, AMBER.g, AMBER.b, 0.2 + 0.4 * bl))
			draw_circle(_pt(vp, lx, 0.90), maxf(1.5, vp.y * 0.003), Color(BLUE.r, BLUE.g, BLUE.b, 0.15 + 0.3 * bl))
		# pencereler
		for i in 3:
			var wx := fposmod(float(i) * 0.46 - s.scan * 1.35 + 0.9, 1.45) - 0.22
			if wx > 1.02 or wx + 0.24 < -0.02:
				continue
			var r := Rect2(wx * vp.x + _off.x, 0.22 * vp.y + _off.y, 0.24 * vp.x, 0.42 * vp.y)
			draw_rect(r, Color("1e0c06")) # gökyüzü
			draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.4)), Color("2c1208"))
			for k in 5: # içeride yıldız
				draw_circle(Vector2(r.position.x + _h(k * 3.1 + i) * r.size.x, r.position.y + _h(k * 7.7 + i) * r.size.y * 0.35), 1.2, Color(0.9, 0.8, 0.7, 0.4))
			_ridge(r, s.scan * 2.2 + float(i) * 1.7, Color("3a160c"), 0.52)
			_ridge(r, s.scan * 3.6 + float(i) * 2.9, Color("200a05"), 0.74)
			# çerçeve + perçinler
			draw_rect(r, Color("2a3138"), false, maxf(3.0, vp.x * 0.004))
			var inset := maxf(4.0, vp.x * 0.006)
			var corners := [
				r.position + Vector2(inset, inset),
				Vector2(r.end.x - inset, r.position.y + inset),
				Vector2(r.position.x + inset, r.end.y - inset),
				r.end - Vector2(inset, inset),
			]
			for cp in corners:
				draw_circle(cp, maxf(1.5, vp.x * 0.0022), Color("454f58"))
			# zemine ışık yansıması
			draw_rect(Rect2(Vector2(r.position.x - 8, 0.86 * vp.y), Vector2(r.size.x + 16, 0.03 * vp.y)), Color(RUST.r, RUST.g, RUST.b, 0.06))
		# ön konsol silueti
		draw_rect(Rect2(Vector2(0.0, 0.94 * vp.y + _off.y), Vector2(vp.x, 0.06 * vp.y + 2.0)), Color("0a0c0f"))
		_vignette(vp, 0.4)

	func _ridge(r: Rect2, scroll: float, col: Color, base: float) -> void:
		var pts := PackedVector2Array()
		pts.append(Vector2(r.position.x, r.end.y))
		var n := 18
		for i in n + 1:
			var fx := float(i) / n
			var y := r.position.y + r.size.y * base \
				+ sin((fx + scroll) * TAU * 1.5) * r.size.y * 0.09 \
				+ (_h(fx * 13.7 + floor(scroll)) - 0.5) * r.size.y * 0.05
			pts.append(Vector2(r.position.x + fx * r.size.x, y))
		pts.append(Vector2(r.end.x, r.end.y))
		draw_colored_polygon(pts, col)

	# -------------------------- 8) HANGAR_REVEAL --------------------------
	# Karanlık hangar, spotlar yanar, shuttle silueti görünür.
	func _draw_hangar(vp: Vector2, t: float) -> void:
		_bands(vp, Color("050608"), Color("0a0c10"))
		# arka duvar dikişleri
		for i in 8:
			draw_line(_pt(vp, 0.06 + i * 0.12, 0.14), _pt(vp, 0.06 + i * 0.12, 0.80), Color("11151b"), 1.5)
		# travma (çelik kafes)
		draw_line(_pt(vp, 0.0, 0.07), _pt(vp, 1.0, 0.07), Color("1a2027"), 3.0)
		draw_line(_pt(vp, 0.0, 0.13), _pt(vp, 1.0, 0.13), Color("1a2027"), 3.0)
		for i in 12:
			draw_line(_pt(vp, float(i) / 12.0, 0.07), _pt(vp, (float(i) + 0.5) / 12.0, 0.13), Color("151b22"), 2.0)
			draw_line(_pt(vp, (float(i) + 0.5) / 12.0, 0.13), _pt(vp, (float(i) + 1.0) / 12.0, 0.07), Color("151b22"), 2.0)
		# zemin + kılavuz şerit
		draw_rect(Rect2(_pt(vp, 0.0, 0.80), Vector2(vp.x, 0.20 * vp.y)), Color("0c0f13"))
		draw_line(_pt(vp, 0.0, 0.80), _pt(vp, 1.0, 0.80), Color("1c242c"), 2.0)
		draw_line(_pt(vp, 0.30, 0.86), _pt(vp, 0.70, 0.86), Color(AMBER.r, AMBER.g, AMBER.b, 0.25), 3.0)
		# spot konileri (sıralı yanma)
		for i in 3:
			var lx := 0.30 + i * 0.20
			var li := clampf(s.lights * 3.2 - float(i) * 0.85, 0.0, 1.0)
			var flick := 0.85 + 0.15 * sin(t * 19.0 + i * 4.0)
			var top := _pt(vp, lx, 0.13)
			_poly([
				top,
				top + Vector2(-0.13 * vp.x, 0.67 * vp.y),
				top + Vector2(0.13 * vp.x, 0.67 * vp.y),
			], Color(AMBER.r, AMBER.g, AMBER.b, 0.05 * li * flick))
			_glow(top, vp.y * 0.02, Color(AMBER.r, AMBER.g, AMBER.b, 0.5 * li * flick))
		# gantry kulesi
		draw_rect(Rect2(_pt(vp, 0.24, 0.30), Vector2(0.03 * vp.x, 0.50 * vp.y)), Color("12161c"))
		for i in 5:
			draw_line(_pt(vp, 0.24, 0.34 + i * 0.09), _pt(vp, 0.27, 0.38 + i * 0.09), Color("1a2027"), 2.0)
		# shuttle silueti
		var sc := _pt(vp, 0.52, 0.60)
		_ship_side(vp, sc, 0.36, Color("151a21"), BLUE, 0.25 + 0.15 * sin(t * 2.6), t)
		draw_line(sc + Vector2(-0.16 * vp.x, -0.011 * vp.y), sc + Vector2(0.16 * vp.x, -0.011 * vp.y), Color(BLUE.r, BLUE.g, BLUE.b, 0.10 + 0.15 * s.lights), 1.5)
		# iki işçi silueti (ölçek için)
		_figure(_pt(vp, 0.40, 0.80), vp.y * 0.055, Color("0a0d11"))
		_figure(_pt(vp, 0.63, 0.80), vp.y * 0.055, Color("0a0d11"))
		_vignette(vp, 0.4)

	# ---------------------------- 9) BOSS_FALL ----------------------------
	# Dev yaratık geminin önünde yere çakılır; göz iki kez yanar.
	func _draw_boss(vp: Vector2, t: float) -> void:
		var impact_t := 1.7
		var shake := 0.0
		if t > impact_t:
			shake = maxf(0.0, 1.0 - (t - impact_t) * 1.6)
		_off += Vector2(sin(t * 61.0), cos(t * 53.0)) * shake * vp * 0.012
		_bands(vp, Color("050407"), Color("0d0a10"))
		# mağara: sarkıtlar + kayalar
		for i in 9:
			var sx := float(i) / 9.0 + 0.03
			var sw := 0.02 + _h(i * 3.3) * 0.03
			var sh := 0.06 + _h(i * 7.7) * 0.14
			_poly([
				_pt(vp, sx, 0.0), _pt(vp, sx + sw, 0.0), _pt(vp, sx + sw * 0.5, sh),
			], Color("0b0910"))
		draw_rect(Rect2(_pt(vp, 0.0, 0.82), Vector2(vp.x, 0.18 * vp.y)), Color("0e0b10"))
		draw_line(_pt(vp, 0.0, 0.82), _pt(vp, 1.0, 0.82), Color("241a20"), 2.0)
		for i in 6:
			draw_circle(_pt(vp, _h(i * 9.1), 0.82 + _h(i * 4.3) * 0.05), vp.y * (0.008 + _h(i * 2.9) * 0.02), Color("151018"))
		# arama gemisi + koni
		var craft := _pt(vp, 0.16, 0.70)
		_ship_side(vp, craft, 0.10, Color("1a222c"), EMERALD, 0.6, t)
		var aim := _pt(vp, lerpf(0.45, 0.55, clampf(t / impact_t, 0.0, 1.0)), 0.55)
		_poly([craft, aim + Vector2(-0.09 * vp.x, 0.16 * vp.y), aim + Vector2(0.09 * vp.x, 0.16 * vp.y)], Color(0.8, 0.9, 1.0, 0.05))
		# yaratık
		var fall_e := s.fall
		var cc := _pt(vp, 0.55, lerpf(-0.40, 0.60, fall_e))
		var S := vp.y * 0.52
		var ang := (1.0 - fall_e) * 0.9 - 0.15 + sin(t * 2.0) * 0.02 * (1.0 - fall_e)
		var ca := cos(ang)
		var sa := sin(ang)
		var body := [
			[0.00, -0.50], [0.16, -0.36], [0.30, -0.44], [0.26, -0.22], [0.44, -0.10], [0.24, 0.00],
			[0.34, 0.22], [0.12, 0.16], [0.16, 0.44], [0.00, 0.24],
			[-0.14, 0.46], [-0.16, 0.18], [-0.36, 0.26], [-0.26, 0.02], [-0.46, -0.08], [-0.24, -0.18],
			[-0.30, -0.42], [-0.12, -0.32],
		]
		var rpts := PackedVector2Array()
		for p in body:
			var rx := float(p[0]) * S
			var ry := float(p[1]) * S
			rpts.append(cc + Vector2(rx * ca - ry * sa, rx * sa + ry * ca))
		draw_colored_polygon(rpts, Color("0a0709"))
		var rim := PackedVector2Array(rpts)
		rim.append(rim[0])
		draw_polyline(rim, Color(0.35, 0.10, 0.12, 0.55), 2.0)
		# çarpma tozu /enkaz
		var dt := t - impact_t
		if dt > 0.0 and dt < 1.6:
			var k := dt / 1.6
			var gp := _pt(vp, 0.55, 0.82)
			for i in 10:
				var dir := (float(i) / 10.0 - 0.5) * 2.0
				draw_circle(gp + Vector2(dir * k * vp.x * 0.25, -absf(dir) * k * vp.y * 0.03), vp.y * (0.012 + k * 0.045), Color(0.4, 0.3, 0.28, 0.28 * (1.0 - k)))
		# göz: çarpma sonrası iki kez yanıp söner
		if dt > 0.3:
			var blink := 0.0
			var bp := fposmod(dt - 0.3, 1.6)
			if bp < 0.35:
				blink = sin(bp / 0.35 * PI)
			if blink > 0.01:
				var ep := cc + Vector2((0.06 * ca + 0.10 * sa) * S, (0.06 * sa - 0.10 * ca) * S)
				_glow(ep, vp.y * 0.02, Color(CRIMSON.r, CRIMSON.g, CRIMSON.b, 0.8 * blink))
		_vignette(vp, 0.45)

	# ----------------------------- 10) LAUNCH -----------------------------
	# Shuttle egzozla yükselir, hangardan çıkar, gökyüzünde kaybolur, kararır.
	# 5.8s'den sonra kare tamamen siyah — afterward NOTHING.
	func _draw_launch(vp: Vector2, t: float) -> void:
		_bands(vp, Color("010208"), Color("101a2c"))
		_stars(vp, t, 120, 11.0)
		# ufuk parıltısı
		draw_rect(Rect2(Vector2(0.0, 0.74 * vp.y + _off.y), Vector2(vp.x, 0.10 * vp.y)), Color(AMBER.r, AMBER.g, AMBER.b, 0.05))
		# fıslatma rampası + kule
		draw_rect(Rect2(_pt(vp, 0.34, 0.80), Vector2(0.32 * vp.x, 0.05 * vp.y)), Color("0b0e13"))
		draw_rect(Rect2(_pt(vp, 0.68, 0.40), Vector2(0.025 * vp.x, 0.45 * vp.y)), Color("0b0e13"))
		draw_line(_pt(vp, 0.68, 0.40), _pt(vp, 0.705, 0.44), Color("161c24"), 2.0)
		# alev dumanı
		if t > 0.9:
			var k := clampf((t - 0.9) / 3.0, 0.0, 1.0)
			var pp := _pt(vp, 0.5, 0.80)
			for i in 9:
				var dir := (float(i) / 9.0 - 0.5) * 2.0
				draw_circle(pp + Vector2(dir * (0.03 + k * 0.20) * vp.x, -k * 0.03 * vp.y * _h(i * 3.1)), vp.y * (0.02 + k * 0.06) * (0.6 + _h(i * 5.7) * 0.8), Color(0.5, 0.45, 0.42, 0.22 * (1.0 - k * 0.7)))
		# shuttle: pad -> gökyüzü
		var ig := clampf(t / 1.0, 0.0, 1.0) # tutuşma
		var H := lerpf(0.20, 0.05, s.lift) * vp.y
		var cy := lerpf(0.80 - 0.10, -0.18, s.lift)
		var sc := _pt(vp, 0.5, cy)
		var plume := ig * (0.55 + 0.35 * sin(t * 33.0) * 0.3 + 0.25) * (1.0 + s.lift * 1.2)
		_ship_up(vp, sc, H, Color("1c242e"), t, plume)
		# ön plan: hangar çerçevesi (karanlık sütunlar + üst kiriş)
		draw_rect(Rect2(Vector2(-2.0, -2.0), Vector2(0.13 * vp.x + 2.0, vp.y + 4.0)), Color("04060a"))
		draw_rect(Rect2(Vector2(0.87 * vp.x, -2.0), Vector2(0.13 * vp.x + 4.0, vp.y + 4.0)), Color("04060a"))
		draw_rect(Rect2(Vector2(-2.0, -2.0), Vector2(vp.x + 4.0, 0.08 * vp.y + 2.0)), Color("04060a"))
		draw_line(_pt(vp, 0.13, 0.0), _pt(vp, 0.13, 1.0), Color("131a24"), 2.0)
		draw_line(_pt(vp, 0.87, 0.0), _pt(vp, 0.87, 1.0), Color("131a24"), 2.0)
		# final: tam kararma (5.8 -> 6.6), afterwards NOTHING
		var pf := clampf((t - 5.8) / 0.8, 0.0, 1.0)
		if pf > 0.0:
			draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, pf))


# ------------------------------ düğüm durumu ------------------------------
var _active := false
var _clip_id := ""
var _elapsed := 0.
var _cue := 0
var _skipping := false
var _length := 0.
var _stage: Stage
var _viewport: SubViewport
var _monitor: SubViewport
var _canvas: SceneCanvas
var _screen: TextureRect
var _subtitle: Label
var _slate: Label
var _fade: ColorRect
var _players: Array[AudioStreamPlayer] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 104
	set_process(false)
	hide()
	var bg := Kit.box(self,Rect2(0,0,1440,810),Color.BLACK)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen = TextureRect.new()
	add_child(_screen)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var grade := ShaderMaterial.new()
	grade.shader = Shader.new()
	grade.shader.code = """
shader_type canvas_item;
void fragment(){
	vec2 p=UV-.5;
	vec3 col=texture(TEXTURE,UV).rgb;
	float vignette=1.-.5*smoothstep(.12,.63,length(p));
	float grain=fract(sin(dot(floor(FRAGCOORD.xy),vec2(12.9898,78.233))+floor(TIME*24.))*43758.54);
	COLOR=vec4(max(vec3(0.),col*vignette+(grain-.5)*.023),1.);
}
"""
	_screen.material = grade
	# sinema perdesi + açılış kararması
	Kit.box(self,Rect2(0,0,1440,70),Color.BLACK)
	Kit.box(self,Rect2(0,740,1440,70),Color.BLACK)
	_slate = Kit.label(self,Rect2(57,16,1290,39),"",Kit.MONO,19,Color("9cc7cb"))
	_subtitle = Kit.label(self,Rect2(50,743,1340,58),"",Kit.HEAD,32,Color("f4f1e9"),HORIZONTAL_ALIGNMENT_CENTER)
	_fade = Kit.box(self,Rect2(0,0,1440,810),Color.BLACK)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _build_set(id: String) -> void:
	if DisplayServer.get_name() == "headless" and "--cine-sets" not in OS.get_cmdline_user_args():
		return
	var feed: Texture2D
	if CLIPS[id].has("monitor"):
		_monitor = SubViewport.new()
		_monitor.size = Vector2i(512,288)
		_monitor.disable_3d = true
		_monitor.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(_monitor)
		_canvas = SceneCanvas.new()
		_canvas.size = _monitor.size
		_canvas.clip_id = CLIPS[id].monitor
		_canvas.s = ClipState.new()
		_monitor.add_child(_canvas)
		feed = _monitor.get_texture()
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.size = Vector2i(896,504) if OS.has_feature("mobile") else Vector2i(1440,810)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	add_child(_viewport)
	_stage = Stage.new()
	_viewport.add_child(_stage)
	_stage.setup(id,_length,feed)
	_screen.texture = _viewport.get_texture()

# --------------------------------- API ---------------------------------

func play(id: String, _camera: Camera3D = null, _focal: Vector3 = Vector3.ZERO) -> void:
	if not CLIPS.has(id) or _active or _skipping or not is_inside_tree():
		return
	_clip_id = id
	_length = CLIPS[id].duration
	_elapsed = 0.
	_cue = 0
	_active = true
	_fade.modulate.a = 1.
	_subtitle.text = ""
	_slate.text = Kit.t(CLIPS[id].slate)
	_build_set(id)
	show()
	set_process(true)

func is_playing() -> bool:
	return _active

func skip() -> void:
	# launch: ilk 3 saniye atlanamaz. Kullanıcı isteğiyle sonuna kadar korunur.
	if not _active or _clip_id == "launch":
		return
	_active = false
	_skipping = true
	set_process(false)
	_subtitle.text = ""
	_stop_audio()
	var fade := create_tween()
	fade.tween_property(_fade,"modulate:a",1.,.15)
	fade.tween_callback(_emit_finished)

# ------------------------------ internals ------------------------------

func _stop_audio() -> void:
	for player in _players:
		player.stop()
		player.queue_free()
	_players.clear()

func _audio_beat() -> void:
	var cues: Array = CLIP_AUDIO[_clip_id]
	while _cue < cues.size() and _elapsed >= cues[_cue][0]:
		var event: Array = cues[_cue]
		_cue += 1
		if DisplayServer.get_name() == "headless":
			continue
		var sample := "res://assets/audio/%s.wav" % event[1]
		if not ResourceLoader.exists(sample): continue
		var player := AudioStreamPlayer.new()
		player.stream = load(sample)
		player.volume_db = event[2]
		player.pitch_scale = event[3]
		add_child(player)
		player.play()
		_players.append(player)
	if _elapsed > _length-.54:
		for player in _players:
			player.volume_db = lerpf(player.volume_db,-64.,.14)

func _process(delta: float) -> void:
	if not _active: return
	_elapsed += delta
	if _elapsed >= _length:
		_emit_finished()
		return
	if _stage: _stage.beat(_elapsed)
	if _canvas:
		_canvas.t_now = _elapsed
		var u := _elapsed/_length
		_canvas.s.approach = u
		_canvas.s.land = minf(1.,u*1.52)
		_canvas.s.reveal = u
		_canvas.queue_redraw()
	# letterbox
	var fade := .85 if _clip_id=="launch" else FADE_OUT
	_fade.modulate.a = maxf(1.-smoothstep(0.,FADE_IN,_elapsed),smoothstep(_length-fade,_length-.08,_elapsed))
	_subtitle.text = ""
	for line: Dictionary in SUBTITLES[_clip_id]:
		var age: float = _elapsed - line.t
		if age >= 0. and age < SUB_HOLD:
			_subtitle.text = Kit.t(line.text)
			_subtitle.modulate.a = smoothstep(0.,.13,age)*(1.-smoothstep(SUB_HOLD-.18,SUB_HOLD,age))
	_audio_beat()

func _emit_finished() -> void:
	_active = false
	_skipping = false
	set_process(false)
	_subtitle.text = ""
	_slate.text = ""
	_fade.modulate.a = 1.
	_stop_audio()
	_screen.texture = null
	if _viewport: _viewport.queue_free()
	if _monitor: _monitor.queue_free()
	_stage = null
	_viewport = null
	_canvas = null
	_monitor = null
	# Keep the last frame black even if the host tears the session down later.
	visible = _clip_id == "launch"
	finished.emit(_clip_id)

func _input(event: InputEvent) -> void:
	if not _active and not _skipping: return
	var key: bool = event is InputEventKey and event.pressed and not event.echo and (
		event.physical_keycode in [KEY_SPACE,KEY_ESCAPE,KEY_ENTER] or event.keycode in [KEY_SPACE,KEY_ESCAPE,KEY_ENTER])
	var touch: bool = event is InputEventScreenTouch and event.pressed
	if key or touch or event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		skip()

