class_name Catalog
## Static data for everything that can be placed on the casino floor.
##
## Coordinates in "parts" and "seats" are local to the footprint center.
## Local +Z is the "front" of an item; seat access cells sit in front of it.
## "name" and "desc" are translation keys (see res://locale/translations.csv).

const ASSET_DIR := "res://assets/Casino_Free_glb/Casino_Free_Assets_glb/"
const CHAR_DIR := "res://assets/Casino_Free_glb/Casino_Free_Characters_glb/"
## Poly Pizza models recolored to the palette with tools/recolor_glb.py ("pp" parts).
const PP_DIR := "res://assets/polypizza/"

## Hall themes: [id, name key]. A hall's theme pays off once it holds
## Main.THEME_MIN_ITEMS items tagged with it (see "tags").
const THEMES := [["", "THEME_NONE"], ["vip", "THEME_VIP"], ["retro", "THEME_RETRO"], ["oriental", "THEME_ORIENTAL"]]

## Game types that are services, not gambling: guests use them when they need to.
const SERVICES := ["atm", "bar", "toilet", "watch"]

## Payout rates before they were lowered (games paid back too much for a big casino's
## upkeep): a save from before that still at these moves to the new ones (see Main).
const RTP_BEFORE := {
	"slot_classic": 0.82,
	"slot_deluxe": 0.85,
	"slot_aqua": 0.85,
	"card_table": 0.87,
	"money_wheel": 0.85,
	"dice_table": 0.87,
	"roulette": 0.89,
	"slot_progressive": 0.84,
	"baccarat": 0.9,
	"grand_wheel": 0.88,
	"arcade_machine": 0.82,
	"fortune_teller": 0.81,
	"dart_game": 0.85,
	"pool_table": 0.85,
}
## Items no longer sold -> what a save that still has one gets back for it.
const REMOVED_ITEMS := {"gold_safe": 1500, "stone_lantern": 350, "vases": 300}
const CATEGORIES := [["game", "CAT_GAME"], ["decor", "CAT_DECOR"], ["service", "CAT_SERVICE"], ["sports", "CAT_SPORTS"]]

const ITEMS := {
	"slot_classic": {
		"name": "ITEM_SLOT_CLASSIC", "category": "game", "price": 600, "upkeep": 15, "attract": 2,
		"desc": "ITEM_SLOT_CLASSIC_DESC",
		"size": Vector2i(1, 2),
		"parts": [
			{"m": "Slot_Machine_01", "pos": Vector3(0, 0, -0.7), "reels": true},
			{"m": "Chair_06", "pos": Vector3(0, 0, 0.2), "yaw": PI},
		],
		"seats": [{"pos": Vector3(0, 0, 0.2), "yaw": PI, "access": Vector2i(0, 2), "anim": "_Slot_Sitting"}],
		"game": {"type": "slot", "bet": [15, 50], "time": 3.5, "rtp": 0.80},
	},
	"slot_deluxe": {
		"name": "ITEM_SLOT_DELUXE", "category": "game", "price": 1500, "upkeep": 40, "attract": 4,
		"desc": "ITEM_SLOT_DELUXE_DESC",
		"size": Vector2i(1, 2),
		"parts": [
			{"m": "Slot_Machine_02", "pos": Vector3(0, 0, -0.7), "reels": true},
			{"m": "Chair_06", "pos": Vector3(0, 0, 0.2), "yaw": PI},
		],
		"seats": [{"pos": Vector3(0, 0, 0.2), "yaw": PI, "access": Vector2i(0, 2), "anim": "_Slot_Sitting"}],
		"game": {"type": "slot", "bet": [60, 200], "time": 3.5, "rtp": 0.82},
	},
	"slot_aqua": {
		"name": "ITEM_SLOT_AQUA", "category": "game", "price": 3000, "upkeep": 60, "attract": 7, "license": 2,
		"desc": "ITEM_SLOT_AQUA_DESC",
		"size": Vector2i(1, 2),
		"parts": [
			{"m": "Slot_Machine_Aquarium_01", "pos": Vector3(0, 0, -0.7)},
			{"m": "Chair_06", "pos": Vector3(0, 0, 0.2), "yaw": PI},
		],
		"seats": [{"pos": Vector3(0, 0, 0.2), "yaw": PI, "access": Vector2i(0, 2), "anim": "_Slot_Sitting"}],
		"game": {"type": "slot", "bet": [140, 460], "time": 3.5, "rtp": 0.82},
	},
	"card_table": {
		"name": "ITEM_CARD_TABLE", "category": "game", "price": 5000, "upkeep": 110, "attract": 9, "license": 2,
		"desc": "ITEM_CARD_TABLE_DESC",
		"size": Vector2i(3, 4),
		"dealer": {"pos": Vector3(0, 0, -1.45)},
		"parts": [
			{"m": "Table_06", "pos": Vector3(0, 0, -0.2)},
			{"m": "Chair_06", "pos": Vector3(-0.95, 0, 1.05), "yaw": PI},
			{"m": "Chair_06", "pos": Vector3(0, 0, 1.05), "yaw": PI},
			{"m": "Chair_06", "pos": Vector3(0.95, 0, 1.05), "yaw": PI},
			{"m": "Card_39", "pos": Vector3(-0.95, 0.8, 0.3), "yaw": 0.2},
			{"m": "Card_44", "pos": Vector3(0, 0.8, 0.3), "yaw": -0.1},
			{"m": "Card_48", "pos": Vector3(0.95, 0.8, 0.3), "yaw": 0.15},
			{"m": "Card_53", "pos": Vector3(0.35, 0.8, -0.5), "yaw": 1.2},
			{"m": "Cash_02", "pos": Vector3(-0.5, 0.8, -0.55), "yaw": 1.4},
			{"m": "Cash_10", "pos": Vector3(0.8, 0.8, -0.55), "yaw": 0.3},
		],
		"seats": [
			{"pos": Vector3(-0.95, 0, 1.05), "yaw": PI, "access": Vector2i(0, 4), "anim": "_Slot_Sitting"},
			{"pos": Vector3(0, 0, 1.05), "yaw": PI, "access": Vector2i(1, 4), "anim": "_Slot_Sitting"},
			{"pos": Vector3(0.95, 0, 1.05), "yaw": PI, "access": Vector2i(2, 4), "anim": "_Slot_Sitting"},
		],
		"game": {"type": "cards", "bet": [80, 280], "time": 6.0, "rtp": 0.84},
	},
	# Tables with a "dealer" (where the dealer stands) need one hired (see Main.DEALER_WAGE).
	# Table games built in GameModels ("g" parts). "pays" is a list of
	# [chance, multiplier]; chances are rescaled so the table returns "rtp".
	# "fx" picks the round animation, "reveal" delays the win popup.
	"money_wheel": {
		"name": "ITEM_MONEY_WHEEL", "category": "game", "price": 2000, "upkeep": 25, "attract": 5, "license": 2,
		"desc": "ITEM_MONEY_WHEEL_DESC",
		"size": Vector2i(2, 2),
		"dealer": {"pos": Vector3(0.78, 0, -0.45), "yaw": -0.5},
		"parts": [
			{"g": "money_wheel"},
			{"m": "Chair_06", "pos": Vector3(-0.5, 0, 0.55), "yaw": PI},
			{"m": "Chair_06", "pos": Vector3(0.5, 0, 0.55), "yaw": PI},
		],
		"seats": [
			{"pos": Vector3(-0.5, 0, 0.55), "yaw": PI, "access": Vector2i(0, 2), "anim": "_Slot_Sitting"},
			{"pos": Vector3(0.5, 0, 0.55), "yaw": PI, "access": Vector2i(1, 2), "anim": "_Slot_Sitting"},
		],
		"game": {"type": "table", "bet": [40, 160], "time": 5.0, "rtp": 0.82,
			"pays": [[0.40, 2], [0.08, 4], [0.01, 20]], "fx": "wheel_z", "reveal": 2.6},
	},
	"dice_table": {
		"name": "ITEM_DICE_TABLE", "category": "game", "price": 3500, "upkeep": 60, "attract": 7, "license": 2,
		"desc": "ITEM_DICE_TABLE_DESC",
		"size": Vector2i(3, 4),
		"dealer": {"pos": Vector3(0, 0, -1.45)},
		"parts": [
			{"g": "dice_table"},
			{"m": "Chair_06", "pos": Vector3(-0.95, 0, 1.05), "yaw": PI},
			{"m": "Chair_06", "pos": Vector3(0, 0, 1.05), "yaw": PI},
			{"m": "Chair_06", "pos": Vector3(0.95, 0, 1.05), "yaw": PI},
		],
		"seats": [
			{"pos": Vector3(-0.95, 0, 1.05), "yaw": PI, "access": Vector2i(0, 4), "anim": "_Slot_Sitting"},
			{"pos": Vector3(0, 0, 1.05), "yaw": PI, "access": Vector2i(1, 4), "anim": "_Slot_Sitting"},
			{"pos": Vector3(0.95, 0, 1.05), "yaw": PI, "access": Vector2i(2, 4), "anim": "_Slot_Sitting"},
		],
		"game": {"type": "table", "bet": [50, 170], "time": 5.0, "rtp": 0.84,
			"pays": [[0.44, 2], [0.03, 8]], "fx": "dice", "reveal": 1.0},
	},
	"roulette": {
		"name": "ITEM_ROULETTE", "category": "game", "price": 6000, "upkeep": 120, "attract": 10, "license": 3,
		"desc": "ITEM_ROULETTE_DESC",
		"size": Vector2i(3, 4),
		"dealer": {"pos": Vector3(0.3, 0, -1.45)},
		"parts": [
			{"g": "roulette"},
			{"m": "Chair_06", "pos": Vector3(-0.95, 0, 1.05), "yaw": PI},
			{"m": "Chair_06", "pos": Vector3(0, 0, 1.05), "yaw": PI},
			{"m": "Chair_06", "pos": Vector3(0.95, 0, 1.05), "yaw": PI},
		],
		"seats": [
			{"pos": Vector3(-0.95, 0, 1.05), "yaw": PI, "access": Vector2i(0, 4), "anim": "_Slot_Sitting"},
			{"pos": Vector3(0, 0, 1.05), "yaw": PI, "access": Vector2i(1, 4), "anim": "_Slot_Sitting"},
			{"pos": Vector3(0.95, 0, 1.05), "yaw": PI, "access": Vector2i(2, 4), "anim": "_Slot_Sitting"},
		],
		"game": {"type": "table", "bet": [100, 440], "time": 6.0, "rtp": 0.86,
			"pays": [[0.45, 2], [0.10, 3], [0.01, 12]], "fx": "roulette", "reveal": 2.2},
	},
	# Top licenses' games: table limits for high rollers (see Specials for "progressive").
	"slot_progressive": {
		"tags": ["vip"],
		"name": "ITEM_SLOT_PROGRESSIVE", "category": "game", "price": 12000, "upkeep": 180, "attract": 12, "license": 4,
		"desc": "ITEM_SLOT_PROGRESSIVE_DESC",
		"size": Vector2i(1, 2),
		"parts": [
			{"m": "Slot_Machine_02", "pos": Vector3(0, 0, -0.7), "reels": true},
			{"g": "jackpot_topper", "pos": Vector3(0, 0, -0.7)},
			{"m": "Chair_06", "pos": Vector3(0, 0, 0.2), "yaw": PI},
		],
		"seats": [{"pos": Vector3(0, 0, 0.2), "yaw": PI, "access": Vector2i(0, 2), "anim": "_Slot_Sitting"}],
		"game": {"type": "slot", "bet": [200, 800], "time": 3.5, "rtp": 0.81, "progressive": true},
	},
	"baccarat": {
		"tags": ["vip"],
		"name": "ITEM_BACCARAT", "category": "game", "price": 25000, "upkeep": 350, "attract": 16, "license": 5,
		"desc": "ITEM_BACCARAT_DESC",
		"size": Vector2i(3, 4),
		"dealer": {"pos": Vector3(0, 0, -1.45)},
		"parts": [
			{"g": "baccarat_table"},
			{"m": "Chair_06", "pos": Vector3(-0.95, 0, 1.05), "yaw": PI},
			{"m": "Chair_06", "pos": Vector3(0, 0, 1.05), "yaw": PI},
			{"m": "Chair_06", "pos": Vector3(0.95, 0, 1.05), "yaw": PI},
		],
		"seats": [
			{"pos": Vector3(-0.95, 0, 1.05), "yaw": PI, "access": Vector2i(0, 4), "anim": "_Slot_Sitting"},
			{"pos": Vector3(0, 0, 1.05), "yaw": PI, "access": Vector2i(1, 4), "anim": "_Slot_Sitting"},
			{"pos": Vector3(0.95, 0, 1.05), "yaw": PI, "access": Vector2i(2, 4), "anim": "_Slot_Sitting"},
		],
		"game": {"type": "cards", "bet": [300, 1200], "time": 6.0, "rtp": 0.87},
	},
	"grand_wheel": {
		"tags": ["vip"],
		"name": "ITEM_GRAND_WHEEL", "category": "game", "price": 50000, "upkeep": 600, "attract": 22, "license": 6,
		"desc": "ITEM_GRAND_WHEEL_DESC",
		"size": Vector2i(3, 3),
		"dealer": {"pos": Vector3(1.25, 0, -0.5), "yaw": -0.5},
		"parts": [
			{"g": "grand_wheel"},
			{"m": "Chair_06", "pos": Vector3(-0.95, 0, 0.75), "yaw": PI},
			{"m": "Chair_06", "pos": Vector3(0, 0, 0.75), "yaw": PI},
			{"m": "Chair_06", "pos": Vector3(0.95, 0, 0.75), "yaw": PI},
		],
		"seats": [
			{"pos": Vector3(-0.95, 0, 0.75), "yaw": PI, "access": Vector2i(0, 3), "anim": "_Slot_Sitting"},
			{"pos": Vector3(0, 0, 0.75), "yaw": PI, "access": Vector2i(1, 3), "anim": "_Slot_Sitting"},
			{"pos": Vector3(0.95, 0, 0.75), "yaw": PI, "access": Vector2i(2, 3), "anim": "_Slot_Sitting"},
		],
		"game": {"type": "table", "bet": [500, 2000], "time": 6.0, "rtp": 0.85,
			"pays": [[0.40, 2], [0.06, 5], [0.008, 15], [0.001, 50]], "fx": "wheel_z", "reveal": 2.6},
	},
	# Standing games from Poly Pizza (CC BY 3.0, see assets/polypizza/CREDITS.txt).
	"arcade_machine": {
		"tags": ["retro"],
		"name": "ITEM_ARCADE_MACHINE", "category": "game", "price": 800, "upkeep": 15, "attract": 3,
		"desc": "ITEM_ARCADE_MACHINE_DESC",
		"size": Vector2i(1, 2),
		"parts": [{"pp": "arcade_machine", "pos": Vector3(0, 0, -0.35), "yaw": -PI * 0.5, "scale": Vector3.ONE * 0.8}],
		"seats": [{"pos": Vector3(0, 0, 0.55), "yaw": PI, "access": Vector2i(0, 2), "anim": "_TalkGestureActive"}],
		"game": {"type": "table", "bet": [15, 80], "time": 4.0, "rtp": 0.80, "pays": [[0.30, 2], [0.04, 5]]},
	},
	"fortune_teller": {
		"tags": ["retro"],
		"name": "ITEM_FORTUNE_TELLER", "category": "game", "price": 1600, "upkeep": 20, "attract": 6, "license": 2,
		"desc": "ITEM_FORTUNE_TELLER_DESC",
		"size": Vector2i(1, 2),
		"parts": [{"pp": "fortune_teller", "pos": Vector3(0, 1.7, -0.5), "scale": Vector3.ONE * 2.0}],
		"seats": [{"pos": Vector3(0, 0, 0.55), "yaw": PI, "access": Vector2i(0, 2), "anim": "_TalkGestureListen"}],
		"game": {"type": "table", "bet": [40, 240], "time": 5.0, "rtp": 0.80, "pays": [[0.25, 2], [0.05, 6]], "reveal": 1.0},
	},
	"dart_game": {
		"tags": ["retro"],
		"name": "ITEM_DART_GAME", "category": "game", "price": 1200, "upkeep": 20, "attract": 4,
		"desc": "ITEM_DART_GAME_DESC",
		"size": Vector2i(2, 3),
		"parts": [{"pp": "dart_game", "pos": Vector3(0, 1.37, -1.25), "yaw": -PI * 0.5, "scale": Vector3.ONE * 0.85}],
		"seats": [
			{"pos": Vector3(-0.5, 0, 1.0), "yaw": PI, "access": Vector2i(0, 3), "anim": "_TalkGestureActive"},
			{"pos": Vector3(0.5, 0, 1.0), "yaw": PI, "access": Vector2i(1, 3), "anim": "_TalkGestureActive"},
		],
		"game": {"type": "table", "bet": [15, 110], "time": 5.0, "rtp": 0.82, "pays": [[0.40, 2], [0.02, 10]]},
	},
	"pool_table": {
		"tags": ["retro"],
		"name": "ITEM_POOL_TABLE", "category": "game", "price": 2500, "upkeep": 30, "attract": 5, "license": 2,
		"desc": "ITEM_POOL_TABLE_DESC",
		"size": Vector2i(3, 2),
		"parts": [{"pp": "pool_table", "pos": Vector3(-1.21, 0, 0.67), "scale": Vector3.ONE * 1.15}],
		"seats": [
			{"pos": Vector3(0.3, 0, 0.95), "yaw": PI, "access": Vector2i(1, 2), "anim": "_TalkGestureActive"},
			{"pos": Vector3(-0.3, 0, -0.95), "yaw": 0.0, "access": Vector2i(1, -1), "anim": "_TalkGestureListen"},
		],
		"game": {"type": "table", "bet": [50, 210], "time": 6.0, "rtp": 0.82, "pays": [[0.45, 2]]},
	},
	"plant": {
		"name": "ITEM_PLANT", "category": "decor", "price": 300, "upkeep": 0, "attract": 3,
		"desc": "ITEM_PLANT_DESC",
		"size": Vector2i(2, 2),
		"parts": [{"m": "Flower_03"}],
	},
	"couch": {
		"tags": ["vip"],
		"name": "ITEM_COUCH", "category": "decor", "price": 450, "upkeep": 0, "attract": 2,
		"desc": "ITEM_COUCH_DESC",
		"size": Vector2i(2, 1),
		"parts": [{"m": "Couch_05"}],
	},
	"armchair": {
		"tags": ["vip"],
		"name": "ITEM_ARMCHAIR", "category": "decor", "price": 250, "upkeep": 0, "attract": 1,
		"desc": "ITEM_ARMCHAIR_DESC",
		"size": Vector2i(1, 1),
		"parts": [{"m": "Armchair_02"}],
	},
	"fruit_table": {
		"tags": ["vip"],
		"name": "ITEM_FRUIT_TABLE", "category": "decor", "price": 300, "upkeep": 5, "attract": 2,
		"desc": "ITEM_FRUIT_TABLE_DESC",
		"size": Vector2i(1, 1),
		"parts": [{"m": "Table_01"}, {"m": "Tablecloth_01"}, {"m": "Fruits_01", "pos": Vector3(0, 0.865, 0)}],
	},
	"floor_lamp": {
		"tags": ["vip"],
		"name": "ITEM_FLOOR_LAMP", "category": "decor", "price": 350, "upkeep": 0, "attract": 2,
		"desc": "ITEM_FLOOR_LAMP_DESC",
		"size": Vector2i(1, 1),
		"parts": [{"pp": "floor_lamp", "fit": 1.9}],
	},
	"wine_table": {
		"tags": ["vip"],
		"name": "ITEM_WINE_TABLE", "category": "decor", "price": 1000, "upkeep": 10, "attract": 4, "license": 3,
		"desc": "ITEM_WINE_TABLE_DESC",
		"size": Vector2i(1, 1),
		"parts": [{"pp": "wine_table", "fit": 1.3}],
	},
	"horse_statue": {
		"tags": ["vip"],
		"name": "ITEM_HORSE_STATUE", "category": "decor", "price": 2000, "upkeep": 0, "attract": 6, "license": 3,
		"desc": "ITEM_HORSE_STATUE_DESC",
		"size": Vector2i(2, 1),
		"parts": [{"pp": "horse_statue", "fit": 2.4, "yaw": PI * 0.5}],
	},
	"screen_column": {
		"tags": ["vip"],
		"name": "ITEM_SCREEN_COLUMN", "category": "decor", "price": 3500, "upkeep": 20, "attract": 10, "license": 3,
		"desc": "ITEM_SCREEN_COLUMN_DESC",
		"size": Vector2i(2, 2),
		"parts": [
			{"m": "Column_17", "scale": Vector3(0.4886, 0.3551, 0.4886)},
			{"m": "Screens_01", "pos": Vector3(0, 3.615, 0), "scale": Vector3(0.6396, 0.6396, 0.6396)},
		],
	},
	"rope": {
		"tags": ["vip"],
		"name": "ITEM_ROPE", "category": "decor", "price": 60, "upkeep": 0, "attract": 0,
		"desc": "ITEM_ROPE_DESC",
		"size": Vector2i(1, 1),
		"parts": [{"m": "Fence_07", "pos": Vector3(-0.47, 0, 0)}, {"m": "Fence_07", "pos": Vector3(0.47, 0, 0)}, {"m": "Fence_08"}],
	},
	# Items that change how the casino works (see Specials).
	"grand_piano": {
		"tags": ["vip"], "special": "piano",
		"name": "ITEM_GRAND_PIANO", "category": "decor", "price": 12000, "upkeep": 150, "attract": 12, "license": 4,
		"desc": "ITEM_GRAND_PIANO_DESC",
		"size": Vector2i(3, 3),
		"parts": [
			{"pp": "grand_piano", "fit": 1.5, "pos": Vector3(0, 0, -0.3), "yaw": -PI * 0.5},
			{"m": "Chair_06", "pos": Vector3(0, 0, 1.0), "yaw": PI},
			{"npc": "1_Cashier", "pos": Vector3(0, 0, 1.0), "yaw": PI, "anim": "_Slot_Sitting"},
		],
	},
	"wishing_fountain": {
		"special": "fountain",
		"name": "ITEM_FOUNTAIN", "category": "decor", "price": 30000, "upkeep": 100, "attract": 20, "license": 5,
		"desc": "ITEM_FOUNTAIN_DESC",
		"size": Vector2i(3, 3),
		"parts": [{"pp": "fountain", "fit": 1.4}],
	},
	"show_stage": {
		"tags": ["vip"], "special": "stage",
		"name": "ITEM_STAGE", "category": "decor", "price": 60000, "upkeep": 500, "attract": 35, "license": 6,
		"desc": "ITEM_STAGE_DESC",
		"size": Vector2i(4, 3),
		"parts": [
			{"g": "stage"},
			{"npc": "20_Showgirl", "pos": Vector3(0, 0.5, 0), "anim": "_Happy"},
		],
	},
	# Themed decor from Poly Pizza (see assets/polypizza/CREDITS.txt), scaled by "fit".
	"record_player": {
		"tags": ["retro"],
		"name": "ITEM_RECORD_PLAYER", "category": "decor", "price": 400, "upkeep": 0, "attract": 2,
		"desc": "ITEM_RECORD_PLAYER_DESC",
		"size": Vector2i(1, 1),
		"parts": [{"m": "Table_01"}, {"pp": "record_player", "fit": 0.25, "pos": Vector3(0, 0.85, 0)}],
	},
	"phone_booth": {
		"tags": ["retro"],
		"name": "ITEM_PHONE_BOOTH", "category": "decor", "price": 200, "upkeep": 0, "attract": 2,
		"desc": "ITEM_PHONE_BOOTH_DESC",
		"size": Vector2i(1, 1),
		"parts": [{"pp": "phone_booth", "fit": 1.98}],
	},
	"retro_tv": {
		"tags": ["retro"],
		"name": "ITEM_RETRO_TV", "category": "decor", "price": 500, "upkeep": 0, "attract": 3, "license": 2,
		"desc": "ITEM_RETRO_TV_DESC",
		"size": Vector2i(1, 1),
		"parts": [{"m": "Table_01"}, {"pp": "retro_tv", "fit": 0.85, "pos": Vector3(0, 0.85, 0), "yaw": PI}],
	},
	"vending_machine": {
		"tags": ["retro"],
		"name": "ITEM_VENDING_MACHINE", "category": "decor", "price": 900, "upkeep": 0, "attract": 4, "license": 2,
		"desc": "ITEM_VENDING_MACHINE_DESC",
		"size": Vector2i(2, 1),
		"parts": [{"pp": "vending_machine", "fit": 2.0}],
	},
	"high_striker": {
		"tags": ["retro"],
		"name": "ITEM_HIGH_STRIKER", "category": "decor", "price": 1800, "upkeep": 0, "attract": 6, "license": 3,
		"desc": "ITEM_HIGH_STRIKER_DESC",
		"size": Vector2i(1, 1),
		"parts": [{"pp": "high_striker", "fit": 3.0}],
	},
	"red_lantern": {
		"tags": ["oriental"],
		"name": "ITEM_RED_LANTERN", "category": "decor", "price": 200, "upkeep": 0, "attract": 2,
		"desc": "ITEM_RED_LANTERN_DESC",
		"size": Vector2i(1, 1),
		"parts": [{"g": "lantern_post"}, {"pp": "red_lantern", "fit": 0.55, "pos": Vector3(0.22, 1.25, 0)}],
	},
	"bamboo": {
		"tags": ["oriental"],
		"name": "ITEM_BAMBOO", "category": "decor", "price": 250, "upkeep": 0, "attract": 2,
		"desc": "ITEM_BAMBOO_DESC",
		"size": Vector2i(1, 1),
		"parts": [{"pp": "bamboo", "fit": 2.3}],
	},
	"gong": {
		"tags": ["oriental"],
		"name": "ITEM_GONG", "category": "decor", "price": 800, "upkeep": 0, "attract": 4, "license": 2,
		"desc": "ITEM_GONG_DESC",
		"size": Vector2i(2, 1),
		"parts": [{"pp": "gong", "fit": 1.9}],
	},
	"torii": {
		"tags": ["oriental"],
		"name": "ITEM_TORII", "category": "decor", "price": 1500, "upkeep": 0, "attract": 6, "license": 2,
		"desc": "ITEM_TORII_DESC",
		"size": Vector2i(3, 1),
		"parts": [{"pp": "torii", "fit": 2.8, "yaw": PI * 0.25}],
	},
	"atm": {
		"name": "ITEM_ATM", "category": "service", "price": 900, "upkeep": 10, "attract": 0,
		"desc": "ITEM_ATM_DESC",
		"size": Vector2i(1, 1),
		"parts": [{"m": "ATM_01", "pos": Vector3(0, 0, -0.04)}],
		"seats": [{"pos": Vector3(0, 0, 0.9), "yaw": PI, "access": Vector2i(0, 1), "anim": "_TalkGestureListen"}],
		"game": {"type": "atm"},
	},
	# Guests come here when they are thirsty (see Visitor.needs); a drink is income.
	"bar": {
		"name": "ITEM_BAR", "category": "service", "price": 1500, "upkeep": 30, "attract": 3,
		"desc": "ITEM_BAR_DESC",
		"size": Vector2i(3, 2),
		"parts": [
			{"g": "bar"},
			{"npc": "1_Cashier", "pos": Vector3(0, 0, -0.55), "anim": "_TalkGestureActive"},
			{"m": "Chair_06", "pos": Vector3(-0.95, 0, 0.6), "yaw": PI},
			{"m": "Chair_06", "pos": Vector3(0, 0, 0.6), "yaw": PI},
			{"m": "Chair_06", "pos": Vector3(0.95, 0, 0.6), "yaw": PI},
		],
		"seats": [
			{"pos": Vector3(-0.95, 0, 0.6), "yaw": PI, "access": Vector2i(0, 2), "anim": "_Slot_Sitting"},
			{"pos": Vector3(0, 0, 0.6), "yaw": PI, "access": Vector2i(1, 2), "anim": "_Slot_Sitting"},
			{"pos": Vector3(0.95, 0, 0.6), "yaw": PI, "access": Vector2i(2, 2), "anim": "_Slot_Sitting"},
		],
		"game": {"type": "bar"},
	},
	"restroom": {
		"name": "ITEM_RESTROOM", "category": "service", "price": 800, "upkeep": 15, "attract": 0,
		"desc": "ITEM_RESTROOM_DESC",
		# Doors in a wall: stands only with its back against a wall of its hall (see FloorPlan.against_wall).
		"size": Vector2i(2, 1),
		"wall": true,
		"parts": [{"g": "restroom"}],
		"seats": [
			{"pos": Vector3(-0.49, 0, -0.35), "yaw": PI, "access": Vector2i(0, 1), "anim": "_TalkGestureListen"},
			{"pos": Vector3(0.49, 0, -0.35), "yaw": PI, "access": Vector2i(1, 1), "anim": "_TalkGestureListen"},
		],
		"game": {"type": "toilet"},
	},
	# Pre-placed, not sold in the shop.
	"cashier_desk": {
		"name": "ITEM_CASHIER_DESK", "category": "", "price": 0, "upkeep": 40, "attract": 2,
		"desc": "ITEM_CASHIER_DESK_DESC",
		"size": Vector2i(3, 3),
		"parts": [
			{"m": "Table_06", "pos": Vector3(0, 0, 0.5)},
			{"m": "Chair_Office_01", "pos": Vector3(0, 0, -0.95)},
			{"npc": "1_Cashier", "pos": Vector3(0, 0, -0.95), "anim": "_ComputerWork"},
			{"m": "Monitor_02", "pos": Vector3(-0.1, 0.797, 0.35), "yaw": PI},
			{"m": "Keyboard_01", "pos": Vector3(-0.1, 0.797, -0.0), "yaw": PI},
			{"m": "Mouse_01", "pos": Vector3(0.3, 0.797, 0.0), "yaw": PI},
			{"m": "Cash_Machine_01", "pos": Vector3(0.85, 0.797, 0.4), "yaw": PI},
			{"m": "Cash_02", "pos": Vector3(-0.85, 0.797, 0.3), "yaw": 0.4},
			{"m": "Gold_Ingot_02", "pos": Vector3(-0.95, 0.797, 0.8), "yaw": 0.3},
		],
	},
	# Also sold in the shop: more guards catch cheaters sooner.
	"security": {
		# Guests pass him: he can stand in an aisle or on a seat's standing spot.
		"walkable": true,
		"name": "ITEM_SECURITY", "category": "service", "price": 1500, "upkeep": 30, "attract": 1,
		"desc": "ITEM_SECURITY_DESC",
		"size": Vector2i(1, 1),
		"parts": [{"npc": "18_Security", "anim": "_Security_Idle_1"}],
	},
	# Sportsbook items stand only in the sportsbook hall (see Main.hall_kinds). At the
	# counter guests bet on the day's matches; its payout rate is the share of the fair
	# odds the casino pays (Main.match_odds). From the fan sofas they watch the match.
	# The cashier desk of the pack (like the casino's cashier) with an odds board over
	# it; the sportsbook gets one when it opens (Main.apply_upgrade), more can be bought.
	"bet_counter": {
		"name": "ITEM_BET_COUNTER", "category": "sports", "price": 2500, "upkeep": 40, "attract": 3, "license": 2,
		"desc": "ITEM_BET_COUNTER_DESC", "sports_only": true,
		"size": Vector2i(3, 3),
		"parts": [
			{"g": "bet_counter"},
			{"m": "Table_06", "pos": Vector3(0, 0, 0.45)},
			{"m": "Chair_Office_01", "pos": Vector3(0, 0, -0.75)},
			{"npc": "1_Cashier", "pos": Vector3(0, 0, -0.75), "anim": "_ComputerWork"},
			{"m": "Monitor_02", "pos": Vector3(-0.15, 0.797, 0.3), "yaw": PI},
			{"m": "Keyboard_01", "pos": Vector3(-0.15, 0.797, -0.05), "yaw": PI},
			{"m": "Cash_Machine_01", "pos": Vector3(0.8, 0.797, 0.45), "yaw": PI},
			{"m": "Monitor_02", "pos": Vector3(-0.95, 0.797, 0.75), "scale": Vector3(0.75, 0.75, 0.75)},
			{"m": "Cash_10", "pos": Vector3(0.35, 0.797, 0.65), "yaw": 0.4},
		],
		"seats": [
			{"pos": Vector3(-1.0, 0, 1.55), "yaw": PI, "access": Vector2i(0, 3), "anim": "_TalkGestureActive"},
			{"pos": Vector3(0.0, 0, 1.55), "yaw": PI, "access": Vector2i(1, 3), "anim": "_TalkGestureActive"},
			{"pos": Vector3(1.0, 0, 1.55), "yaw": PI, "access": Vector2i(2, 3), "anim": "_TalkGestureActive"},
		],
		"game": {"type": "sports", "bet": [10, 1000], "rtp": 0.94},
	},
	"fan_sofa": {
		"name": "ITEM_FAN_SOFA", "category": "sports", "price": 500, "upkeep": 5, "attract": 1, "license": 2,
		"desc": "ITEM_FAN_SOFA_DESC", "sports_only": true,
		"size": Vector2i(2, 1),
		# Faces the back (-z) by default, where the sportsbook's video wall is.
		"parts": [{"m": "Couch_05", "pos": Vector3(0, 0, 0.05), "yaw": PI}],
		"seats": [
			{"pos": Vector3(-0.42, 0, 0.0), "yaw": PI, "access": Vector2i(0, -1), "anim": "_Male_Sit_01"},
			{"pos": Vector3(0.42, 0, 0.0), "yaw": PI, "access": Vector2i(1, -1), "anim": "_Male_Sit_01"},
		],
		"game": {"type": "watch"},
	},
	# The desk in the staff security room (Main.STAFF_ROOMS), not sold in the shop.
	"security_desk": {
		"name": "STAFF_SECURITY", "category": "", "price": 0, "upkeep": 0, "attract": 0,
		"desc": "STAFF_SECURITY_DESC",
		"size": Vector2i(3, 2),
		"parts": [
			{"g": "security_room"},
			{"m": "Table_06", "pos": Vector3(0, 0, -0.27)},
			{"m": "Monitor_02", "pos": Vector3(-0.8, 0.797, -0.6), "yaw": 0.35},
			{"m": "Monitor_02", "pos": Vector3(0, 0.797, -0.68)},
			{"m": "Monitor_02", "pos": Vector3(0.8, 0.797, -0.6), "yaw": -0.35},
			{"m": "Keyboard_01", "pos": Vector3(0, 0.797, -0.2)},
			{"m": "Monitor_02", "pos": Vector3(-0.75, 1.42, -0.93)},
			{"m": "Monitor_02", "pos": Vector3(0, 1.42, -0.93)},
			{"m": "Monitor_02", "pos": Vector3(0.75, 1.42, -0.93)},
			{"m": "Monitor_02", "pos": Vector3(-0.75, 1.95, -0.93)},
			{"m": "Monitor_02", "pos": Vector3(0, 1.95, -0.93)},
			{"m": "Monitor_02", "pos": Vector3(0.75, 1.95, -0.93)},
			{"m": "Chair_Office_01", "pos": Vector3(0, 0, 0.55), "yaw": PI},
			{"npc": "18_Security", "pos": Vector3(0, 0, 0.55), "yaw": PI, "anim": "_ComputerWork"},
		],
	},
}


## Translated description, with bet range and payout for games.
static func describe(d: Dictionary) -> String:
	var text := String(TranslationServer.translate(d.desc))
	var game: Dictionary = d.get("game", {})
	if game.has("bet"):
		var bets := String(TranslationServer.translate("DESC_BETS")) % [game.bet[0], game.bet[1], roundi(game.rtp * 100)]
		text = bets + " " + text
	return text
