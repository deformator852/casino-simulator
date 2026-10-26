class_name Catalog
## Static data for everything that can be placed on the casino floor.
##
## Coordinates in "parts" and "seats" are local to the footprint center.
## Local +Z is the "front" of an item; seat access cells sit in front of it.
## "name" and "desc" are translation keys (see res://locale/translations.csv).

const ASSET_DIR := "res://assets/Casino_Free_glb/Casino_Free_Assets_glb/"
const CHAR_DIR := "res://assets/Casino_Free_glb/Casino_Free_Characters_glb/"

const CATEGORIES := [["game", "CAT_GAME"], ["decor", "CAT_DECOR"], ["service", "CAT_SERVICE"]]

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
		"game": {"type": "slot", "bet": [10, 30], "time": 3.5, "rtp": 0.85},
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
		"game": {"type": "slot", "bet": [25, 75], "time": 3.5, "rtp": 0.88},
	},
	"slot_aqua": {
		"name": "ITEM_SLOT_AQUA", "category": "game", "price": 3000, "upkeep": 60, "attract": 7,
		"desc": "ITEM_SLOT_AQUA_DESC",
		"size": Vector2i(1, 2),
		"parts": [
			{"m": "Slot_Machine_Aquarium_01", "pos": Vector3(0, 0, -0.7)},
			{"m": "Chair_06", "pos": Vector3(0, 0, 0.2), "yaw": PI},
		],
		"seats": [{"pos": Vector3(0, 0, 0.2), "yaw": PI, "access": Vector2i(0, 2), "anim": "_Slot_Sitting"}],
		"game": {"type": "slot", "bet": [50, 150], "time": 4.0, "rtp": 0.90},
	},
	"card_table": {
		"name": "ITEM_CARD_TABLE", "category": "game", "price": 5000, "upkeep": 150, "attract": 9,
		"desc": "ITEM_CARD_TABLE_DESC",
		"size": Vector2i(3, 4),
		"parts": [
			{"m": "Table_06", "pos": Vector3(0, 0, -0.2)},
			{"npc": "20_Showgirl", "pos": Vector3(0, 0, -1.45), "anim": "_TalkGestureActive"},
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
		"game": {"type": "cards", "bet": [40, 120], "time": 6.0, "rtp": 0.90},
	},
	"plant": {
		"name": "ITEM_PLANT", "category": "decor", "price": 300, "upkeep": 0, "attract": 3,
		"desc": "ITEM_PLANT_DESC",
		"size": Vector2i(2, 2),
		"parts": [{"m": "Flower_03"}],
	},
	"couch": {
		"name": "ITEM_COUCH", "category": "decor", "price": 450, "upkeep": 0, "attract": 2,
		"desc": "ITEM_COUCH_DESC",
		"size": Vector2i(2, 1),
		"parts": [{"m": "Couch_05"}],
	},
	"armchair": {
		"name": "ITEM_ARMCHAIR", "category": "decor", "price": 250, "upkeep": 0, "attract": 1,
		"desc": "ITEM_ARMCHAIR_DESC",
		"size": Vector2i(1, 1),
		"parts": [{"m": "Armchair_02"}],
	},
	"fruit_table": {
		"name": "ITEM_FRUIT_TABLE", "category": "decor", "price": 300, "upkeep": 5, "attract": 2,
		"desc": "ITEM_FRUIT_TABLE_DESC",
		"size": Vector2i(1, 1),
		"parts": [{"m": "Table_01"}, {"m": "Tablecloth_01"}, {"m": "Fruits_01", "pos": Vector3(0, 0.865, 0)}],
	},
	"gold_safe": {
		"name": "ITEM_GOLD_SAFE", "category": "decor", "price": 1500, "upkeep": 0, "attract": 5,
		"desc": "ITEM_GOLD_SAFE_DESC",
		"size": Vector2i(1, 1),
		"parts": [
			{"m": "SafeBox_01"},
			{"m": "Gold_Ingot_01", "pos": Vector3(-0.15, 1.151, 0), "yaw": 0.1},
			{"m": "Gold_Ingot_01", "pos": Vector3(0.17, 1.151, 0.02), "yaw": -0.15},
		],
	},
	"screen_column": {
		"name": "ITEM_SCREEN_COLUMN", "category": "decor", "price": 3500, "upkeep": 20, "attract": 10,
		"desc": "ITEM_SCREEN_COLUMN_DESC",
		"size": Vector2i(2, 2),
		"parts": [
			{"m": "Column_17", "scale": Vector3(0.4886, 0.3551, 0.4886)},
			{"m": "Screens_01", "pos": Vector3(0, 3.615, 0), "scale": Vector3(0.6396, 0.6396, 0.6396)},
		],
	},
	"rope": {
		"name": "ITEM_ROPE", "category": "decor", "price": 60, "upkeep": 0, "attract": 0,
		"desc": "ITEM_ROPE_DESC",
		"size": Vector2i(1, 1),
		"parts": [{"m": "Fence_07", "pos": Vector3(-0.47, 0, 0)}, {"m": "Fence_07", "pos": Vector3(0.47, 0, 0)}, {"m": "Fence_08"}],
	},
	"atm": {
		"name": "ITEM_ATM", "category": "service", "price": 900, "upkeep": 10, "attract": 0,
		"desc": "ITEM_ATM_DESC",
		"size": Vector2i(1, 1),
		"parts": [{"m": "ATM_01", "pos": Vector3(0, 0, -0.04)}],
		"seats": [{"pos": Vector3(0, 0, 0.9), "yaw": PI, "access": Vector2i(0, 1), "anim": "_TalkGestureListen"}],
		"game": {"type": "atm"},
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
	"security": {
		"name": "ITEM_SECURITY", "category": "", "price": 0, "upkeep": 30, "attract": 1,
		"desc": "ITEM_SECURITY_DESC",
		"size": Vector2i(1, 1),
		"parts": [{"npc": "18_Security", "anim": "_Security_Idle_1"}],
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
