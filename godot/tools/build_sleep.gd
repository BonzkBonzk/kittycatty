extends SceneTree
## Builds one scene per sleeping pose (res://sleep*.tscn) from the pose pictures in res://art/.
## Same recipe for every pose, only the landmarks differ (POSES below, in each picture's pixels):
##  - breathing: the body rises from the floor line up (floor line never moves), head rides a little
##  - parts (ears, paws, tail) bend from a fixed base: weight 0 at the base, 1 near the tip,
##    so the line where a part meets the body never kinks
##  - closed-eye face + bubble drawn in code under the Head bone (rotated to the head's angle),
##    Zzz drawn upright above the head
## Run: godot --headless --path godot --script res://tools/build_sleep.gd

const CELL := 12
const BREATH := 2.6      # s per breath (sleeping cat ~23/min)
const LOOP := BREATH * 6.0
const FPS := 20
const RISE := 18.0       # px the top of the body rises on an in-breath (~6 px on a phone)

# the curled-up cat's ears and tail, also for the other bodies
const EV_L := [[4.5, 0.34, -0.15], [12.2, 0.32, -0.15], [12.55, 0.3, -0.105]]
const EV_R := [[1.6, 0.32, 0.17], [1.95, 0.3, 0.12], [7.3, 0.34, 0.17]]
const EV_TAIL := [[9.0, 0.8, 10.0], [9.9, 0.7, 6.0]]
# events: [start s, duration s, amount]; amount = radians for "rot", px for "slide"
const POSES := [
	{
		"name": "sleep", "tex": "res://art/cat_sleep.png",
		"back_y": 150.0, "body_x": [-INF, INF],
		"head_c": Vector2(785, 370), "head_r": 262.0, "neck": Vector2(560, 575),
		"face": Vector2(792, 400), "face_rot": 0.0, "zzz": Vector2(812, 30),
		"parts": [
			{"name": "EarL", "parent": "Head", "base": Vector2(662, 170), "tip": Vector2(625, 25),
			 "poly": [Vector2(560, 210), Vector2(600, 0), Vector2(660, 0), Vector2(760, 160)],
			 "ev": [[4.5, 0.34, -0.15], [12.2, 0.32, -0.15], [12.55, 0.3, -0.105]]},
			{"name": "EarR", "parent": "Head", "base": Vector2(948, 172), "tip": Vector2(1000, 48),
			 "poly": [Vector2(860, 150), Vector2(990, 20), Vector2(1045, 30), Vector2(1045, 230)],
			 "ev": [[1.6, 0.32, 0.17], [1.95, 0.3, 0.12], [7.3, 0.34, 0.17]]},
			# tail end lies across the front: it slides back along the floor instead of lifting
			{"name": "Tail", "parent": "Base", "base": Vector2(440, 640), "tip": Vector2(590, 640),
			 "poly": [Vector2(430, 585), Vector2(560, 600), Vector2(640, 630), Vector2(640, 730), Vector2(430, 730)],
			 "band": 30.0, "along": [0.0, 1.0], "type": "slide", "dir": Vector2(-1, 0),
			 "ev": [[9.0, 0.8, 10.0], [9.9, 0.7, 6.0]]},
		],
	},
	{
		"name": "sleep_belly", "tex": "res://art/cat_belly.png",
		"back_y": 120.0, "body_x": [700.0, INF],
		"head_c": Vector2(450, 400), "head_r": 285.0, "neck": Vector2(700, 600),
		"face": Vector2(500, 400), "face_rot": -PI / 2.0, "zzz": Vector2(470, 40),
		"parts": [
			{"name": "EarT", "parent": "Head", "base": Vector2(240, 205), "tip": Vector2(110, 125),
			 "poly": [Vector2(90, 100), Vector2(280, 90), Vector2(290, 250), Vector2(170, 270)],
			 "ev": [[3.1, 0.34, -0.15], [10.6, 0.32, -0.15]]},
			{"name": "EarB", "parent": "Head", "base": Vector2(260, 565), "tip": Vector2(25, 600),
			 "poly": [Vector2(0, 600), Vector2(220, 460), Vector2(350, 560), Vector2(350, 690), Vector2(60, 660)],
			 "ev": [[6.4, 0.34, 0.15], [6.75, 0.3, 0.1]]},
			{"name": "PawF", "parent": "Breath", "base": Vector2(760, 250), "tip": Vector2(860, 50),
			 "poly": [Vector2(720, 260), Vector2(740, 40), Vector2(960, 30), Vector2(960, 230)],
			 "ev": [[2.0, 0.6, 0.12], [8.3, 0.5, 0.1]]},
			{"name": "PawH", "parent": "Breath", "base": Vector2(1190, 200), "tip": Vector2(1195, 25),
			 "poly": [Vector2(1120, 200), Vector2(1120, 10), Vector2(1270, 10), Vector2(1270, 200)],
			 "ev": [[5.2, 0.5, 0.14], [13.4, 0.6, 0.12]]},
			{"name": "Tail", "parent": "Base", "base": Vector2(1380, 640), "tip": Vector2(1600, 650),
			 "poly": [Vector2(1330, 540), Vector2(1610, 540), Vector2(1610, 730), Vector2(1330, 730)],
			 "ev": [[9.0, 0.9, -0.08], [11.2, 0.8, -0.06]]},
		],
	},
	{
		"name": "sleep_side", "tex": "res://art/cat_side.png",
		"back_y": 180.0, "body_x": [650.0, INF],
		"head_c": Vector2(405, 430), "head_r": 275.0, "neck": Vector2(640, 600),
		"face": Vector2(430, 470), "face_rot": -0.66, "zzz": Vector2(580, 130),
		"parts": [
			{"name": "EarT", "parent": "Head", "base": Vector2(410, 165), "tip": Vector2(370, 20),
			 "poly": [Vector2(320, 180), Vector2(340, 0), Vector2(420, 0), Vector2(520, 170)],
			 "ev": [[1.6, 0.32, 0.17], [1.95, 0.3, 0.12], [7.3, 0.34, 0.17]]},
			{"name": "EarL", "parent": "Head", "base": Vector2(180, 335), "tip": Vector2(20, 295),
			 "poly": [Vector2(0, 270), Vector2(200, 270), Vector2(190, 420), Vector2(130, 500), Vector2(0, 330)],
			 "ev": [[4.5, 0.34, -0.15], [12.2, 0.32, -0.15]]},
			{"name": "PawH", "parent": "Base", "base": Vector2(1090, 600), "tip": Vector2(1130, 730),
			 "poly": [Vector2(1060, 590), Vector2(1180, 590), Vector2(1180, 750), Vector2(1060, 750)],
			 "ev": [[5.6, 0.5, -0.12], [13.6, 0.5, -0.1]]},
			{"name": "Tail", "parent": "Base", "base": Vector2(1150, 590), "tip": Vector2(1330, 610),
			 "poly": [Vector2(1140, 480), Vector2(1340, 480), Vector2(1340, 700), Vector2(1140, 700)],
			 "ev": [[9.0, 0.9, -0.09], [11.0, 0.8, -0.06]]},
		],
	},
	{
		"name": "sleep_flat", "tex": "res://art/cat_flat.png",
		"back_y": 175.0, "body_x": [560.0, INF],
		"head_c": Vector2(310, 400), "head_r": 265.0, "neck": Vector2(560, 560),
		"face": Vector2(330, 440), "face_rot": -0.35, "zzz": Vector2(540, 140),
		"parts": [
			{"name": "EarT", "parent": "Head", "base": Vector2(400, 158), "tip": Vector2(370, 20),
			 "poly": [Vector2(310, 170), Vector2(340, 0), Vector2(420, 0), Vector2(530, 180)],
			 "ev": [[1.6, 0.32, 0.17], [1.95, 0.3, 0.12], [7.3, 0.34, 0.17]]},
			{"name": "EarL", "parent": "Head", "base": Vector2(150, 245), "tip": Vector2(25, 190),
			 "poly": [Vector2(0, 170), Vector2(180, 170), Vector2(180, 300), Vector2(60, 360), Vector2(0, 260)],
			 "ev": [[4.5, 0.34, -0.15], [12.2, 0.32, -0.15]]},
			{"name": "Tail", "parent": "Base", "base": Vector2(1000, 470), "tip": Vector2(1160, 470),
			 "poly": [Vector2(990, 360), Vector2(1194, 360), Vector2(1194, 600), Vector2(990, 600)],
			 "ev": [[9.0, 0.9, -0.07], [11.0, 0.8, -0.05]]},
		],
	},
	{
		"name": "sleep_paws", "tex": "res://art/cat_paws.png",
		"back_y": 170.0, "body_x": [-INF, 690.0],
		"head_c": Vector2(940, 350), "head_r": 280.0, "neck": Vector2(700, 520),
		"face": Vector2(950, 410), "face_rot": 0.0, "zzz": Vector2(960, 60),
		"parts": [
			{"name": "EarL", "parent": "Head", "base": Vector2(810, 160), "tip": Vector2(780, 20),
			 "poly": [Vector2(700, 230), Vector2(740, 0), Vector2(830, 0), Vector2(910, 150)],
			 "ev": [[4.5, 0.34, -0.15], [12.2, 0.32, -0.15], [12.55, 0.3, -0.105]]},
			{"name": "EarR", "parent": "Head", "base": Vector2(1120, 185), "tip": Vector2(1180, 60),
			 "poly": [Vector2(1040, 150), Vector2(1170, 40), Vector2(1230, 50), Vector2(1230, 270)],
			 "ev": [[1.6, 0.32, 0.17], [1.95, 0.3, 0.12], [7.3, 0.34, 0.17]]},
			{"name": "Tail", "parent": "Base", "base": Vector2(250, 560), "tip": Vector2(20, 560),
			 "poly": [Vector2(0, 450), Vector2(260, 450), Vector2(260, 640), Vector2(0, 640)],
			 "ev": [[9.0, 0.9, 0.08], [11.0, 0.8, 0.06]]},
		],
	},
	# sitting, dozing off: not a sleep pose, but the same rig (breath, head, ears, tail) plus a
	# head nod and an animated face (sit_face.gd: eyelids + yawn), see doze() below
	{
		"name": "sit_doze", "tex": "res://art/cat_sit.png", "mode": "doze", "anim": "doze",
		"rise": 10.0, "back_y": 420.0, "body_x": [-INF, 860.0],
		"head_c": Vector2(700, 315), "head_r": 300.0, "head_back_band": 170.0, "head_floor": 525.0, "neck": Vector2(700, 530),
		"face": Vector2(712, 312), "face_rot": 0.0, "face_scale": 0.93, "face_script": "res://sit_face.gd",
		"parts": [
			{"name": "EarL", "parent": "Head", "base": Vector2(545, 195), "tip": Vector2(505, 60),
			 "poly": [Vector2(440, 240), Vector2(470, 30), Vector2(570, 30), Vector2(630, 150), Vector2(560, 240)],
			 "ev": [[2.2, 0.34, -0.15], [11.0, 0.32, -0.15]]},
			{"name": "EarR", "parent": "Head", "base": Vector2(805, 165), "tip": Vector2(830, 25),
			 "poly": [Vector2(730, 150), Vector2(790, 0), Vector2(880, 0), Vector2(910, 200), Vector2(820, 210)],
			 "ev": [[3.4, 0.32, 0.17], [3.75, 0.3, 0.12], [12.4, 0.34, 0.17]]},
			# tail lies along the floor round the front paws: the tip slides back like the curled cat's
			{"name": "Tail", "parent": "Base", "base": Vector2(300, 900), "tip": Vector2(500, 900),
			 "poly": [Vector2(320, 845), Vector2(470, 840), Vector2(535, 880), Vector2(535, 960), Vector2(320, 960)],
			 "band": 30.0, "along": [0.0, 1.0], "type": "slide", "dir": Vector2(-1, 0),
			 "ev": [[2.6, 0.8, 16.0], [10.2, 0.7, 12.0]]},
		],
	},
	# stretch, part 1 (front legs forward, rear up): plays once after dozing, then part 2
	{
		"name": "stretch", "tex": "res://art/cat_stretch.png", "mode": "stretch", "anim": "stretch",
		"length": 4.4, "loop": false,
		"rise": 6.0, "back_y": 300.0, "body_x": [-INF, 560.0],
		"head_c": Vector2(900, 610), "head_r": 260.0, "head_back_band": 170.0, "head_floor": 795.0,
		"neck": Vector2(700, 720),
		"face": Vector2(915, 625), "face_rot": 0.0, "face_scale": 0.95, "face_script": "res://sit_face.gd",
		"parts": [
			{"name": "EarL", "parent": "Head", "base": Vector2(745, 480), "tip": Vector2(700, 385),
			 "poly": [Vector2(650, 560), Vector2(655, 365), Vector2(760, 365), Vector2(825, 460), Vector2(720, 560)],
			 "ev": [[0.3, 0.32, -0.12]]},
			{"name": "EarR", "parent": "Head", "base": Vector2(1060, 470), "tip": Vector2(1110, 395),
			 "poly": [Vector2(990, 470), Vector2(1090, 375), Vector2(1155, 385), Vector2(1155, 560), Vector2(1050, 505)],
			 "ev": [[3.2, 0.32, 0.14]]},
			{"name": "Tail", "parent": "Breath", "base": Vector2(190, 330), "tip": Vector2(100, 40),
			 "poly": [Vector2(0, 0), Vector2(230, 0), Vector2(250, 300), Vector2(170, 380), Vector2(20, 330)],
			 "ev": [[0.6, 1.2, 0.08], [2.4, 1.2, -0.06]]},
			# both front paws: slide along the floor (pulled back at the start, reach out, come back)
			{"name": "Paws", "parent": "Base", "base": Vector2(850, 880), "tip": Vector2(1250, 880),
			 "poly": [Vector2(985, 805), Vector2(1306, 805), Vector2(1306, 962), Vector2(985, 962)],
			 "band": 40.0, "along": [0.0, 1.0], "type": "slide", "dir": Vector2(1, 0), "ev": []},
		],
	},
	# stretch, part 2 (weight forward, one hind leg pushed back): plays once, then the cat walks
	{
		"name": "stretch2", "tex": "res://art/cat_stretch2.png", "mode": "stretch", "anim": "stretch2",
		"table": "STRETCH2", "lunge": Vector2(-100, 0), "lunge_t": 0.35, "shake": [0.7, 1.0, 1.8, 2.1], "leg_shake": 0.012, "tears": false,
		"length": 2.6, "loop": false,
		"rise": 6.0, "back_y": 414.0, "body_x": [-INF, 700.0],
		"head_c": Vector2(930, 375), "head_r": 265.0, "head_back_band": 170.0, "head_floor": 610.0,
		"neck": Vector2(820, 580),
		"face": Vector2(942, 385), "face_rot": 0.0, "face_scale": 0.97, "face_script": "res://sit_face.gd",
		"parts": [
			{"name": "EarL", "parent": "Head", "base": Vector2(790, 160), "tip": Vector2(765, 25),
			 "poly": [Vector2(690, 230), Vector2(730, 10), Vector2(820, 10), Vector2(880, 140), Vector2(790, 230)],
			 "ev": [[0.4, 0.32, -0.1]]},
			{"name": "EarR", "parent": "Head", "base": Vector2(1075, 150), "tip": Vector2(1115, 25),
			 "poly": [Vector2(1000, 140), Vector2(1090, 5), Vector2(1160, 15), Vector2(1170, 230), Vector2(1080, 190)],
			 "ev": [[1.6, 0.32, 0.12]]},
			{"name": "Tail", "parent": "Breath", "base": Vector2(285, 615), "tip": Vector2(30, 640),
			 "poly": [Vector2(0, 560), Vector2(285, 575), Vector2(270, 625), Vector2(200, 675), Vector2(0, 725)],
			 "ev": [[0.4, 1.6, 0.06]]},
			# stretched hind leg: turns at the hip (lifts a little and holds, trembling, then sets down)
			{"name": "Leg", "parent": "Base", "base": Vector2(330, 650), "tip": Vector2(120, 910),
			 "poly": [Vector2(290, 600), Vector2(340, 640), Vector2(440, 705), Vector2(300, 830), Vector2(170, 945),
					  Vector2(90, 935), Vector2(100, 870), Vector2(215, 705)],
			 "band": 35.0, "along": [0.1, 0.55], "ev": []},
		],
	},
	# 另外四只蜷着睡（tools/curve/sleep_bodies/）：同一副骨架，只有位置照它们的图量。小猫的尾巴在后面翘着，用转的；其他三只收在前面，用滑的
	{
		"name": "soft_sleep_thin", "tex": "res://art/curve_thin/sleep.png", "rise": 15.0,
		"back_y": 155.0, "body_x": [-INF, INF],
		"head_c": Vector2(815, 335), "head_r": 262.0, "neck": Vector2(595, 540),
		"face": Vector2(819.3, 372), "face_rot": 0.075, "face_scale": 0.963, "zzz": Vector2(842, 35),
		"parts": [
			{"name": "EarL", "parent": "Head", "base": Vector2(722, 175), "tip": Vector2(690, 30),
			 "poly": [Vector2(610, 215), Vector2(650, 0), Vector2(720, 0), Vector2(810, 160)],
			 "ev": EV_L},
			{"name": "EarR", "parent": "Head", "base": Vector2(966, 175), "tip": Vector2(1018, 50),
			 "poly": [Vector2(880, 150), Vector2(1008, 20), Vector2(1063, 30), Vector2(1063, 235)],
			 "ev": EV_R},
			{"name": "Tail", "parent": "Base", "base": Vector2(425, 625), "tip": Vector2(575, 625),
			 "poly": [Vector2(415, 575), Vector2(545, 585), Vector2(615, 605), Vector2(615, 690), Vector2(415, 690)],
			 "band": 30.0, "along": [0.0, 1.0], "type": "slide", "dir": Vector2(-1, 0), "ev": EV_TAIL},
		],
	},
	{
		"name": "soft_sleep_fat", "tex": "res://art/curve_fat/sleep.png", "rise": 20.0,
		"back_y": 50.0, "body_x": [-INF, INF],
		"head_c": Vector2(888, 370), "head_r": 288.0, "neck": Vector2(650, 590),
		"face": Vector2(889.3, 420.1), "face_rot": 0.122, "face_scale": 1.075, "zzz": Vector2(925, 45),
		"parts": [
			{"name": "EarL", "parent": "Head", "base": Vector2(795, 185), "tip": Vector2(765, 35),
			 "poly": [Vector2(680, 230), Vector2(720, 0), Vector2(800, 0), Vector2(895, 165)],
			 "ev": EV_L},
			{"name": "EarR", "parent": "Head", "base": Vector2(1070, 200), "tip": Vector2(1125, 78),
			 "poly": [Vector2(975, 175), Vector2(1110, 45), Vector2(1172, 55), Vector2(1172, 265)],
			 "ev": EV_R},
			{"name": "Tail", "parent": "Base", "base": Vector2(205, 690), "tip": Vector2(345, 690),
			 "poly": [Vector2(195, 625), Vector2(300, 640), Vector2(385, 675), Vector2(385, 754), Vector2(195, 754)],
			 "band": 30.0, "along": [0.0, 1.0], "type": "slide", "dir": Vector2(-1, 0), "ev": EV_TAIL},
		],
	},
	{
		"name": "soft_sleep_kitten", "tex": "res://art/curve_kitten/sleep.png", "rise": 11.0,
		"back_y": 170.0, "body_x": [-INF, INF],
		"head_c": Vector2(645, 275), "head_r": 212.0, "neck": Vector2(480, 430),
		"face": Vector2(652.8, 306.6), "face_rot": -0.115, "face_scale": 0.726, "zzz": Vector2(650, 25),
		"parts": [
			{"name": "EarL", "parent": "Head", "base": Vector2(490, 165), "tip": Vector2(430, 70),
			 "poly": [Vector2(400, 240), Vector2(400, 40), Vector2(450, 40), Vector2(565, 125)],
			 "ev": EV_L},
			{"name": "EarR", "parent": "Head", "base": Vector2(755, 135), "tip": Vector2(788, 30),
			 "poly": [Vector2(685, 115), Vector2(770, 0), Vector2(835, 5), Vector2(840, 190)],
			 "ev": EV_R},
			{"name": "Tail", "parent": "Base", "base": Vector2(125, 455), "tip": Vector2(45, 360),
			 "poly": [Vector2(0, 330), Vector2(85, 330), Vector2(85, 405), Vector2(125, 412), Vector2(125, 500), Vector2(0, 500)],
			 "ev": [[9.0, 0.9, 0.07], [9.9, 0.8, 0.05]]},
		],
	},
	# 小猫另外几种睡姿（12-28，图照它自己画的，头跟蜷着那张一样大）
	{
		"name": "soft_sleep_paws_kitten", "tex": "res://art/curve_kitten/sleep_paws.png", "rise": 17.0, "tells": "yawn", "quiet": Vector2(5.8, 7.8),
		"back_y": 150.0, "body_x": [-INF, INF],
		"head_c": Vector2(735, 235), "head_r": 212.0, "neck": Vector2(560, 370),
		"face": Vector2(735, 294), "face_rot": 0.0, "face_scale": 0.726, "zzz": Vector2(740, 5),
		"parts": [
			{"name": "EarL", "parent": "Head", "base": Vector2(604, 100), "tip": Vector2(560, 18),
			 "poly": [Vector2(520, 200), Vector2(525, 0), Vector2(600, 0), Vector2(690, 90)],
			 "ev": EV_L},
			{"name": "EarR", "parent": "Head", "base": Vector2(872, 100), "tip": Vector2(914, 21),
			 "poly": [Vector2(785, 90), Vector2(880, 0), Vector2(950, 0), Vector2(955, 200)],
			 "ev": EV_R},
			{"name": "Tail", "parent": "Base", "base": Vector2(200, 400), "tip": Vector2(27, 415),
			 "poly": [Vector2(0, 340), Vector2(190, 340), Vector2(190, 470), Vector2(0, 470)],
			 "ev": [[9.0, 0.9, 0.07], [11.0, 0.8, 0.05]]},
		],
	},
	{
		"name": "soft_sleep_flat_kitten", "tex": "res://art/curve_kitten/sleep_flat.png", "rise": 18.0, "tells": "sigh",
		"back_y": 165.0, "body_x": [-INF, INF],
		"head_c": Vector2(645, 262), "head_r": 212.0, "neck": Vector2(470, 400),
		"face": Vector2(645, 316), "face_rot": 0.0, "face_scale": 0.726, "zzz": Vector2(650, 5),
		"parts": [
			{"name": "EarL", "parent": "Head", "base": Vector2(495, 105), "tip": Vector2(445, 25),
			 "poly": [Vector2(415, 215), Vector2(415, 5), Vector2(490, 5), Vector2(580, 95)],
			 "ev": EV_L},
			{"name": "EarR", "parent": "Head", "base": Vector2(790, 100), "tip": Vector2(828, 20),
			 "poly": [Vector2(705, 85), Vector2(790, 0), Vector2(860, 0), Vector2(865, 200)],
			 "ev": EV_R},
			{"name": "Tail", "parent": "Base", "base": Vector2(125, 380), "tip": Vector2(45, 310),
			 "poly": [Vector2(0, 280), Vector2(85, 280), Vector2(85, 345), Vector2(120, 350), Vector2(110, 420), Vector2(0, 420)],
			 "ev": [[9.0, 0.9, 0.07], [11.0, 0.8, 0.05]]},
		],
	},
	{
		"name": "soft_sleep_side_kitten", "tex": "res://art/curve_kitten/sleep_side.png", "rise": 17.0, "tells": "murmur",
		"back_y": 175.0, "body_x": [-INF, INF],
		"head_c": Vector2(635, 272), "head_r": 210.0, "neck": Vector2(460, 410),
		"face": Vector2(622, 312), "face_rot": 0.30, "face_scale": 0.726, "zzz": Vector2(690, 20),
		"parts": [
			{"name": "EarL", "parent": "Head", "base": Vector2(545, 115), "tip": Vector2(525, 15),
			 "poly": [Vector2(465, 175), Vector2(480, 0), Vector2(560, 0), Vector2(625, 100)],
			 "ev": EV_L},
			{"name": "EarR", "parent": "Head", "base": Vector2(800, 195), "tip": Vector2(880, 130),
			 "poly": [Vector2(760, 145), Vector2(870, 115), Vector2(900, 125), Vector2(895, 200), Vector2(830, 290)],
			 "ev": EV_R},
			{"name": "PawH", "parent": "Base", "base": Vector2(195, 385), "tip": Vector2(195, 462),
			 "poly": [Vector2(150, 400), Vector2(238, 400), Vector2(238, 475), Vector2(150, 475)],
			 "ev": [[5.6, 0.5, -0.10], [6.3, 0.4, -0.07], [13.6, 0.5, -0.09]]},
			{"name": "Tail", "parent": "Base", "base": Vector2(150, 390), "tip": Vector2(20, 395),
			 "poly": [Vector2(0, 340), Vector2(135, 340), Vector2(135, 440), Vector2(0, 440)],
			 "ev": [[9.0, 0.9, 0.07], [11.0, 0.8, 0.05]]},
		],
	},
	{
		"name": "soft_sleep_belly_kitten", "tex": "res://art/curve_kitten/sleep_belly.png", "rise": 17.0, "tells": "limp", "quiet": Vector2(8.1, 10.2),
		"back_y": 90.0, "body_x": [-INF, 560.0],
		"head_c": Vector2(765, 245), "head_r": 212.0, "neck": Vector2(585, 400),
		"face": Vector2(708, 245), "face_rot": 1.48, "face_scale": 0.726, "zzz": Vector2(740, -10),
		"parts": [
			{"name": "EarT", "parent": "Head", "base": Vector2(880, 130), "tip": Vector2(990, 70),
			 "poly": [Vector2(850, 45), Vector2(1010, 45), Vector2(1000, 130), Vector2(935, 200), Vector2(890, 140)],
			 "ev": [[3.1, 0.34, 0.15], [10.6, 0.32, 0.15]]},
			{"name": "EarB", "parent": "Head", "base": Vector2(900, 375), "tip": Vector2(1030, 405),
			 "poly": [Vector2(935, 295), Vector2(1046, 390), Vector2(1046, 445), Vector2(860, 445), Vector2(900, 380)],
			 "ev": [[6.4, 0.34, -0.10], [6.75, 0.3, -0.07]]},
			{"name": "PawF", "parent": "Breath", "base": Vector2(530, 110), "tip": Vector2(512, 20),
			 "poly": [Vector2(462, 85), Vector2(462, 5), Vector2(560, 5), Vector2(580, 100)],
			 "ev": [[2.0, 0.6, -0.12], [8.3, 0.5, -0.1]]},
			{"name": "PawH", "parent": "Breath", "base": Vector2(290, 110), "tip": Vector2(295, 15),
			 "poly": [Vector2(245, 100), Vector2(245, 5), Vector2(345, 5), Vector2(345, 85)],
			 "ev": [[5.2, 0.5, -0.14], [13.4, 0.6, -0.12]]},
			{"name": "PawN", "parent": "Base", "base": Vector2(180, 170), "tip": Vector2(185, 75),
			 "poly": [Vector2(135, 155), Vector2(135, 60), Vector2(230, 60), Vector2(230, 150)],
			 "ev": [[5.45, 0.5, -0.10], [11.7, 0.5, 0.08]]},
			{"name": "Tail", "parent": "Base", "base": Vector2(180, 390), "tip": Vector2(20, 380),
			 "poly": [Vector2(0, 325), Vector2(155, 325), Vector2(155, 440), Vector2(0, 440)],
			 "ev": [[9.0, 0.9, 0.08], [11.2, 0.8, 0.06]]},
		],
	},
	# 醒着趴着：脸、耳朵、尾巴、头都由动作（lie_down.gd）摆，这里只有呼吸
	{
		"name": "soft_lie_kitten", "tex": "res://art/curve_kitten/lie.png", "rise": 8.0,
		"back_y": 235.0, "body_x": [-INF, INF],
		"head_c": Vector2(742, 240), "head_r": 250.0, "head_back_band": 70.0, "head_floor": 455.0, "neck": Vector2(590, 425),
		"face": Vector2(740, 292), "face_rot": 0.0, "face_scale": 0.726, "face_script": "res://awake_face.gd",
		"parts": [
			{"name": "EarL", "parent": "Head", "base": Vector2(616, 100), "tip": Vector2(582, 16),
			 "poly": [Vector2(535, 200), Vector2(540, 0), Vector2(610, 0), Vector2(700, 90)], "ev": []},
			{"name": "EarR", "parent": "Head", "base": Vector2(868, 100), "tip": Vector2(905, 18),
			 "poly": [Vector2(785, 90), Vector2(870, 0), Vector2(945, 0), Vector2(945, 200)], "ev": []},
			{"name": "Tail", "parent": "Base", "base": Vector2(205, 455), "tip": Vector2(28, 448),
			 "poly": [Vector2(0, 370), Vector2(195, 370), Vector2(195, 520), Vector2(0, 520)], "ev": []},
		],
	},
	{
		"name": "soft_sleep_old", "tex": "res://art/curve_old/sleep.png", "rise": 15.0,
		"back_y": 95.0, "body_x": [-INF, INF],
		"head_c": Vector2(820, 310), "head_r": 265.0, "neck": Vector2(600, 495),
		"face": Vector2(820, 374), "face_rot": 0.078, "face_scale": 1.165, "zzz": Vector2(850, 30),
		"parts": [
			{"name": "EarL", "parent": "Head", "base": Vector2(692, 175), "tip": Vector2(657, 32),
			 "poly": [Vector2(585, 225), Vector2(620, 0), Vector2(695, 0), Vector2(790, 160)],
			 "ev": EV_L},
			{"name": "EarR", "parent": "Head", "base": Vector2(1000, 185), "tip": Vector2(1055, 62),
			 "poly": [Vector2(905, 160), Vector2(1045, 35), Vector2(1097, 45), Vector2(1097, 245)],
			 "ev": EV_R},
			{"name": "Tail", "parent": "Base", "base": Vector2(395, 585), "tip": Vector2(530, 585),
			 "poly": [Vector2(385, 535), Vector2(480, 550), Vector2(575, 570), Vector2(575, 647), Vector2(385, 647)],
			 "band": 30.0, "along": [0.0, 1.0], "type": "slide", "dir": Vector2(-1, 0), "ev": EV_TAIL},
		],
	},
]
# the same poses in the soft style (new picture on the old rig): only what differs from POSES.
# pictures: tools/curve/prep_pose.py puts them on the exact place of the old ones -> soft_sleep*.tscn
const SOFT := {
	"sleep": {"tex": "res://art/soft/sleep.png", "face": Vector2(771, 422), "face_rot": 0.09, "face_scale": 1.12, "story": "bubble", "sink": [12.9, 13.7, 14.4, 15.5, 7.0]},
	"sleep_paws": {"tex": "res://art/soft/sleep_paws.png", "face": Vector2(927, 429), "face_rot": 0.09, "face_scale": 1.12, "story": "yawn", "quiet": Vector2(5.8, 7.8), "sink": [7.7, 8.6, 9.8, 11.2, 6.0]},
	"sleep_side": {"tex": "res://art/soft/sleep_side.png", "face": Vector2(428, 501), "face_rot": -0.57, "face_scale": 1.12, "story": "murmur", "sink": [12.3, 13.1, 14.0, 15.3, 7.0]},
	"sleep_belly": {"tex": "res://art/soft/sleep_belly.png", "face": Vector2(522, 421), "face_rot": -1.48, "face_scale": 1.12, "story": "limp", "quiet": Vector2(8.1, 10.2), "sink": [10.1, 10.8, 11.4, 12.6, 6.0]},
	"sleep_flat": {"tex": "res://art/soft/sleep_flat.png", "face": Vector2(318, 469), "face_rot": -0.33, "face_scale": 1.12, "story": "sigh", "sink": [9.6, 10.6, 11.6, 13.0, 8.0]},
}
## 醒着翻肚子（cat_actions/belly.gd）：跟睡姿同一张图、同一副骨架，换成醒着的脸，耳朵、脚、尾巴都不自己动，听动作的
const AWAKE := {
	"soft_tip_kitten": ["soft_sleep_side_kitten", {}, []],
	"soft_tummy_kitten": ["soft_sleep_belly_kitten", {"EarT": "EarL", "EarB": "EarR"}, [
		{"name": "PawM", "parent": "Base", "base": Vector2(535, 345), "tip": Vector2(485, 180), "band": 26.0,
		 "poly": [Vector2(425, 160), Vector2(550, 160), Vector2(576, 260), Vector2(560, 335), Vector2(440, 340)], "ev": []}]]}
func awake(name: String) -> Dictionary:
	var A: Array = AWAKE[name]
	var P: Dictionary = POSES.filter(func(q: Dictionary) -> bool: return q.name == A[0])[0].duplicate(true)
	P.erase("quiet")
	P.erase("tells")
	P.erase("zzz")
	P.merge({"name": name, "face_script": "res://awake_face.gd", "rise": 9.0}, true)
	for q in P.parts:
		q.name = A[1].get(q.name, q.name)
		q.ev = []
	P.parts.append_array(A[2])
	P.head_r += 26.0                       # 动作会把头放大一点：整条外框线都要跟着头走
	return P
const SOFT_INK := Color("d39a78")

func sstep(a: float, b: float, v: float) -> float:
	var t: float = clamp((v - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func region_w(poly: PackedVector2Array, p: Vector2, band: float) -> float:
	if Geometry2D.is_point_in_polygon(p, poly):
		return 1.0
	var d := INF
	for i in poly.size():
		var q := Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])
		d = min(d, p.distance_to(q))
	return 1.0 - sstep(0.0, band, d)

# 0 at/behind the part's base, rising to 1 two-thirds of the way to its tip
func along(p: Vector2, base: Vector2, tip: Vector2, r: Array) -> float:
	var d := tip - base
	return sstep(r[0], r[1], (p - base).dot(d) / d.length_squared())

func part_path(P: Dictionary, part: Dictionary) -> String:
	return {"Head": "Base/Head/", "Breath": "Base/Breath/", "Base": "Base/"}[part.parent] + part.name

func weights(P: Dictionary, p: Vector2, ground: float) -> Dictionary:
	var w := {}
	var head: float = 1.0 - sstep(P.head_r - 40.0, P.head_r + 10.0, p.distance_to(P.head_c))
	if P.has("head_back_band"):
		# back of the head (the side away from the face): hand over to the body slowly, so the fur
		# strokes there bend a little over a wide area instead of being sheared in a thin band
		var soft: float = 1.0 - sstep(P.head_r - P.head_back_band, P.head_r + 20.0, p.distance_to(P.head_c))
		head = lerp(soft, head, sstep(P.head_c.x - 140.0, P.head_c.x + 20.0, p.x))
	if P.has("head_floor"):
		# upright head: nothing under the chin line follows it (the chest stays with the body)
		head *= 1.0 - sstep(P.head_floor - 30.0, P.head_floor + 30.0, p.y)
	var on_head := 0.0
	var on_body := 0.0
	for part in P.parts:
		var pw := region_w(PackedVector2Array(part.poly), p, part.get("band", 20.0)) * along(p, part.base, part.tip, part.get("along", [0.12, 0.7]))
		w[part_path(P, part)] = pw
		if part.parent == "Head":
			on_head += pw
			# the whole ear region belongs to the head (near its base the Head bone carries it);
			# needed when the head turns a lot (dozing nod), the sleep poses keep the old weights
			var ear: float = region_w(PackedVector2Array(part.poly), p, 90.0) if P.has("head_floor") else pw
			head = max(head, ear)
	for part in P.parts:
		if part.parent != "Head":
			w[part_path(P, part)] *= (1.0 - head)
			on_body += w[part_path(P, part)]
	var rest: float = max(0.0, 1.0 - head - on_body)
	var in_body := 1.0
	if P.body_x[0] > -INF:
		in_body *= sstep(P.body_x[0] - 60.0, P.body_x[0] + 60.0, p.x)
	if P.body_x[1] < INF:
		in_body *= 1.0 - sstep(P.body_x[1] - 60.0, P.body_x[1] + 60.0, p.x)
	var lift: float = sstep(ground, P.back_y, p.y) * in_body
	w["Base"] = rest * (1.0 - lift)
	w["Base/Breath"] = rest * lift
	w["Base/Head"] = max(0.0, head - on_head)
	return w

func bone(name: String, pos: Vector2, length: float, angle: float) -> Bone2D:
	var b := Bone2D.new()
	b.name = name
	b.position = pos
	b.set_autocalculate_length_and_angle(false)
	b.set_length(length)
	b.set_bone_angle(angle)
	b.rest = b.transform
	return b

func attach(parent: Node, child: Node, owner_node: Node) -> void:
	parent.add_child(child)
	child.owner = owner_node

# breath 0..1: quicker in-breath, slower out-breath, short pause at the bottom
func breath(t: float) -> float:
	var u := fposmod(t, BREATH) / BREATH
	if u < 0.38:
		return 0.5 - 0.5 * cos(PI * u / 0.38)
	if u < 0.88:
		return 0.5 + 0.5 * cos(PI * (u - 0.38) / 0.5)
	return 0.0

# quick twitch: out fast, back slower (0 outside [t0, t0+dur])
func twitch(t: float, t0: float, dur: float) -> float:
	var u := (t - t0) / dur
	if u <= 0.0 or u >= 1.0:
		return 0.0
	if u < 0.2:
		return sin(PI * 0.5 * u / 0.2)
	return 0.5 + 0.5 * cos(PI * (u - 0.2) / 0.8)

# dozing off while sitting, one loop: [time s, head rot, head drop px, lid, yawn, ears back]
# sleepy eyes -> lids sink and the head nods down -> jerks awake (eyes wide, ears up) ->
# big yawn (head tips back, ears back, eyes squeezed) -> nods off again, softer -> lifts back
const DOZE := [
	[0.0, 0, 0.0, 0.35, 0.0, 0.0],
	[1.6, 0, 0.0, 0.42, 0.0, 0.0],
	[4.6, 0.094, 14.0, 1.0, 0.0, 0.05],
	[5.4, 0.105, 16.0, 1.0, 0.0, 0.05],
	[5.62, -0.022, -4.0, 0.0, 0.0, -0.1],
	[6.0, 0, 0.0, 0.08, 0.0, 0.0],
	[6.7, 0, 0.0, 0.25, 0.0, 0.0],
	[7.4, -0.072, -6.0, 0.6, 0.95, 0.14],
	[8.3, -0.082, -7.0, 0.6, 1.0, 0.16],
	[8.9, 0, 0.0, 0.45, 0.0, 0.0],
	[9.3, 0, 0.0, 0.45, 0.0, 0.0],
	[13.6, 0.066, 9.0, 0.92, 0.0, 0.03],
	[14.6, 0.066, 9.0, 0.92, 0.0, 0.03],
	[15.6, 0, 0.0, 0.35, 0.0, 0.0],
]
const BLINKS := [0.9, 6.35, 9.6]

func doze(t: float) -> Array:
	for i in DOZE.size() - 1:
		var a: Array = DOZE[i]
		var b: Array = DOZE[i + 1]
		if t >= a[0] and t <= b[0]:
			var u := sstep(a[0], b[0], t)
			var o := []
			for k in range(1, 6):
				o.append(lerp(float(a[k]), float(b[k]), u))
			for bt in BLINKS:
				var v: float = (t - float(bt)) / 0.22
				if v > 0.0 and v < 1.0:
					o[2] = max(o[2], 1.0 - abs(v * 2.0 - 1.0))
			return o
	return [0.0, 0.0, 0.35, 0.0, 0.0]

# stretch part 1, once: [time s, head rot, head dy, lid, yawn, ears back, rear dy, paws dx]
# starts gathered (rear low, paws pulled in, head high) -> reaches out -> squints, big yawn while
# trembling at full stretch -> relaxes -> weight shifts forward (paws in, head up) for part 2
const STRETCH := [
	[0.0, -0.05, -40.0, 0.3, 0.0, 0.0, 70.0, -110.0],
	[0.7, 0.0, 0.0, 0.45, 0.0, 0.08, 0.0, 0.0],
	[1.1, 0.0, 0.0, 0.7, 0.4, 0.12, -6.0, 6.0],
	[1.5, -0.06, -6.0, 0.7, 1.0, 0.18, -8.0, 8.0],
	[2.6, -0.06, -6.0, 0.7, 1.0, 0.18, -8.0, 8.0],
	[3.0, 0.0, 0.0, 0.4, 0.0, 0.0, 0.0, 0.0],
	[3.5, 0.0, 0.0, 0.35, 0.0, 0.0, 0.0, 0.0],
	[4.4, -0.05, -55.0, 0.3, 0.0, 0.0, 12.0, -45.0],
]

# stretch part 2, once: [time s, head rot, head dy, lid, yawn, ears back, rear dy, leg rot]
# head comes up from low (matches the end of part 1) -> hind leg pushes back and up, content
# squint, trembles -> leg sets down, eyes open: ready to walk
const STRETCH2 := [
	[0.0, 0.03, 45.0, 0.35, 0.0, 0.0, 0.0, 0.0],
	[0.35, 0.0, 0.0, 0.4, 0.0, 0.0, 0.0, 0.05],
	[0.8, 0.0, 0.0, 0.52, 0.0, 0.05, 0.0, 0.1],
	[1.9, 0.0, 0.0, 0.52, 0.0, 0.05, 0.0, 0.1],
	[2.3, 0.0, 0.0, 0.3, 0.0, 0.0, 0.0, 0.0],
	[2.6, 0.0, 0.0, 0.3, 0.0, 0.0, 0.0, 0.0],
]

func keyed(table: Array, t: float, n: int) -> Array:
	for i in table.size() - 1:
		var a: Array = table[i]
		var b: Array = table[i + 1]
		if t >= a[0] and t <= b[0]:
			var u := sstep(a[0], b[0], t)
			var o := []
			for k in range(1, n + 1):
				o.append(lerp(float(a[k]), float(b[k]), u))
			return o
	var last: Array = table[table.size() - 1]
	return last.slice(1, n + 1)

func pose(P: Dictionary, t: float) -> Dictionary:
	var b := breath(t)
	var o := {}
	var rise: float = P.get("rise", RISE)
	var d := [0.0, 0.0, 0.0, 0.0, 0.0]
	if P.get("mode", "") == "doze":
		d = doze(t)
		o["Base/Head/Face:lid"] = d[2]
		o["Base/Head/Face:yawn"] = d[3]
		# yawning tears: well up during the yawn, stay a moment, then dry
		o["Base/Head/Face:tear"] = sstep(7.2, 7.8, t) * (1.0 - sstep(9.2, 9.9, t))
	var hip := 0.0
	var paw := 0.0
	if P.get("mode", "") == "stretch":
		var s: Array = keyed(STRETCH2 if P.get("table", "") == "STRETCH2" else STRETCH, t, 7)
		d = [s[0], s[1], s[2], s[3], s[4]]
		# trembling at full stretch
		var w: Array = P.get("shake", [0.8, 1.2, 2.5, 2.9])
		var shake := sstep(w[0], w[1], t) * (1.0 - sstep(w[2], w[3], t)) * sin(TAU * 9.0 * t)
		hip = s[5] + 3.0 * shake
		paw = s[6] + P.get("leg_shake", 2.0) * shake
		o["Base/Head/Face:lid"] = d[2]
		o["Base/Head/Face:yawn"] = d[3]
		if P.get("tears", true):
			o["Base/Head/Face:tear"] = sstep(1.4, 1.9, t) * (1.0 - sstep(3.2, 3.8, t))
	if P.has("lunge"):
		# starts back where the previous picture left the cat, lunges forward into this pose
		o["Base:position"] = P.lunge * (1.0 - sstep(0.0, P.lunge_t, t))
	o["Base/Breath:position"] = Vector2(0, -rise * b + hip)
	# a nod is mostly the head sinking and sliding forward, only a little tilt (tilt shears the fur)
	o["Base/Head:position"] = P.neck + Vector2(d[0] * 60.0, -rise * 0.3 * b + d[1])
	if P.has("sink"):          # a sigh in its sleep: [start, down, start back, back, px] the head settles a little deeper
		var k: Array = P.sink
		o["Base/Head:position"] += Vector2(0, k[4] * sstep(k[0], k[1], t) * (1.0 - sstep(k[2], k[3], t)))
	o["Base/Head:rotation"] = -0.006 * b + d[0]
	for part in P.parts:
		var s := 0.0
		for e in part.ev:
			s += e[2] * twitch(t, e[0], e[1])
		var rel: Vector2 = part.base - (P.neck if part.parent == "Head" else Vector2.ZERO)
		if part.get("type", "rot") == "slide":
			if part.name == "Paws":
				s += paw
			o[part_path(P, part) + ":position"] = rel + part.dir * s
		else:
			# ears fold back (tips toward the tail) when yawning, perk up when startled
			var back: float = -d[4] if part.parent == "Head" else 0.0
			if part.name == "Leg":
				back = paw
			o[part_path(P, part) + ":rotation"] = s + back
	return o

func build(P: Dictionary) -> void:
	var img := Image.load_from_file(P.tex)
	var W := img.get_width()
	var H := img.get_height()
	# floor line = lowest row with paint
	var ground := 0.0
	for y in range(H - 1, 0, -1):
		var hit := false
		for x in range(0, W, 3):
			if img.get_pixel(x, y).a > 0.5:
				hit = true
				break
		if hit:
			ground = y
			break
	var nx := int(ceil(float(W) / CELL))
	var ny := int(ceil(float(H) / CELL))
	var vid := {}
	var verts := PackedVector2Array()
	var wts := []
	var tris := []
	for j in ny:
		for i in nx:
			var found := false
			for y in range(max(0, j * CELL - 2), min(H, j * CELL + CELL + 2), 2):
				for x in range(max(0, i * CELL - 2), min(W, i * CELL + CELL + 2), 2):
					if img.get_pixel(x, y).a > 0.03:
						found = true
						break
				if found:
					break
			if not found:
				continue
			var ids := []
			for c in [[i, j], [i + 1, j], [i, j + 1], [i + 1, j + 1]]:
				var key: int = c[1] * (nx + 1) + c[0]
				if not vid.has(key):
					vid[key] = verts.size()
					var p := Vector2(min(c[0] * CELL, W), min(c[1] * CELL, H))
					verts.append(p)
					wts.append(weights(P, p, ground))
				ids.append(vid[key])
			tris.append(PackedInt32Array([ids[0], ids[1], ids[2]]))
			tris.append(PackedInt32Array([ids[1], ids[3], ids[2]]))
	var root := Node2D.new()
	root.name = "SleepCat"
	root.set_meta("ground", ground)
	root.set_meta("width", W)
	# room the camera must leave beside the picture (the lunge moves the cat sideways)
	root.set_meta("pad", 2.0 * abs(P.get("lunge", Vector2.ZERO).x))
	var skel := Skeleton2D.new()
	skel.name = "Skeleton"
	attach(root, skel, root)
	var base := bone("Base", Vector2.ZERO, 100.0, 0.0)
	attach(skel, base, root)
	attach(base, bone("Breath", Vector2.ZERO, 40.0, -PI / 2.0), root)
	var head := bone("Head", P.neck, (P.head_c - P.neck).length(), (P.head_c - P.neck).angle())
	attach(base, head, root)
	for part in P.parts:
		var par: Node = head if part.parent == "Head" else (base.get_node("Breath") if part.parent == "Breath" else base)
		var rel: Vector2 = part.base - (P.neck if part.parent == "Head" else Vector2.ZERO)
		attach(par, bone(part.name, rel, (part.tip - part.base).length(), (part.tip - part.base).angle()), root)
	var poly := Polygon2D.new()
	poly.name = "Body"
	poly.texture = load(P.tex)
	poly.polygon = verts
	poly.uv = verts
	poly.polygons = tris
	attach(root, poly, root)
	poly.skeleton = poly.get_path_to(skel)
	for path in wts[0].keys():
		var arr := PackedFloat32Array()
		for w in wts:
			arr.append(w[path])
		poly.add_bone(NodePath(path), arr)
	var face := Node2D.new()
	face.name = "Face"
	face.set_script(load(P.get("face_script", "res://sleep_face.gd")))
	face.position = P.face - P.neck
	face.rotation = P.face_rot
	face.scale = Vector2.ONE * P.get("face_scale", 1.0)
	face.z_index = 1
	if P.has("story"):
		face.story = P.story
	attach(head, face, root)
	if P.has("zzz"):
		var zzz := Node2D.new()
		zzz.name = "Zzz"
		zzz.set_script(load("res://sleep_zzz.gd"))
		zzz.position = P.zzz
		zzz.color = P.get("zzz_color", zzz.color)
		zzz.z_index = 1
		if P.has("quiet"):
			zzz.quiet = P.quiet
		attach(root, zzz, root)
	# ---- animation ----
	var a := Animation.new()
	var length: float = P.get("length", LOOP)
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if P.get("loop", true) else Animation.LOOP_NONE
	var tr := {}
	var keys := int(length * FPS)
	for k in keys:
		var time := length * k / keys
		var Q := pose(P, time)
		for prop in Q.keys():
			if not tr.has(prop):
				var i := a.add_track(Animation.TYPE_VALUE)
				a.track_set_path(i, NodePath("Skeleton/" + prop))
				a.track_set_interpolation_type(i, Animation.INTERPOLATION_LINEAR)
				a.track_set_interpolation_loop_wrap(i, true)
				tr[prop] = i
			a.track_insert_key(tr[prop], time, Q[prop])
	var lib := AnimationLibrary.new()
	var an: String = P.get("anim", "sleep")
	root.set_meta("anim", an)
	lib.add_animation(an, a)
	var ap := AnimationPlayer.new()
	ap.name = "Anim"
	attach(root, ap, root)
	ap.add_animation_library("", lib)
	ap.autoplay = an
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, "res://%s.tscn" % P.name)
	print("%s.tscn saved err=%d size=%dx%d ground=%d verts=%d" % [P.name, err, W, H, ground, verts.size()])

func _init() -> void:
	var only := OS.get_environment("ONLY")          # e.g. ONLY=soft_sleep: build just that scene
	for P in POSES + AWAKE.keys().map(awake):
		if P.name.begins_with("soft_sleep_"):
			P = P.merged({"face_script": "res://soft_sleep_face.gd", "zzz_color": SOFT_INK, "story": P.get("tells", "bubble"), "sink": [12.9, 13.7, 14.4, 15.5, P.rise * 0.4]})
		if only in ["", P.name]:
			build(P)
		if SOFT.has(P.name) and only in ["", "soft_" + P.name]:
			var S: Dictionary = P.duplicate()
			S.merge(SOFT[P.name], true)
			S.merge({"name": "soft_" + P.name, "face_script": "res://soft_sleep_face.gd", "zzz_color": SOFT_INK}, true)
			build(S)
	quit()
