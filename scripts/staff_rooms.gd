class_name StaffRooms
## Staff rooms: 6x6 m rooms built onto the left wall of the first hall, closed to
## guests, each with a STAFF ONLY door into the hall at `door_row`. `slot` 0 is at
## the back, 1 in front of it. They are not floor of the casino (nothing is placed
## there, no rent); each has its own upkeep. The vault is there from the start; the
## security room watches every hall through cameras.
##
## Only the layout lives here (pure functions of the first hall's rectangle); Main
## keeps which rooms are built and draws them.

const ROOMS := {
	"security": {"name": "STAFF_SECURITY", "desc": "STAFF_SECURITY_DESC", "built": "EVT_STAFF_SECURITY",
		"price": 3500, "upkeep": 50, "slot": 0, "door_row": 4},
	"vault": {"name": "STAFF_VAULT", "desc": "STAFF_VAULT_DESC", "built": "EVT_STAFF_VAULT",
		"price": 0, "upkeep": 0, "slot": 1, "door_row": 7},
}
const START: Array[String] = ["vault"]  # rooms a new casino has
const SIZE := Vector2i(6, 6)
## The vault shows one more pile of cash or gold for every doubling of the money
## from VAULT_FIRST_PILE on, up to Props.VAULT_SPOTS.
const VAULT_FIRST_PILE := 2000


## Where room `type` is, next to `first_hall`.
static func rect(type: String, first_hall: Rect2i) -> Rect2i:
	var slot: int = ROOMS[type].slot
	return Rect2i(first_hall.position.x - SIZE.x, slot * SIZE.y, SIZE.x, SIZE.y)


## All the slots together.
static func area(first_hall: Rect2i) -> Rect2i:
	return Rect2i(first_hall.position.x - SIZE.x, 0, SIZE.x, SIZE.y * 2)


## The hall cell in front of a room's door (where its door guard stands).
static func door_cell(type: String, first_hall: Rect2i) -> Vector2i:
	return Vector2i(first_hall.position.x, ROOMS[type].door_row)


## The room (built or not) whose slot holds cell `c`, or "".
static func at(c: Vector2i, first_hall: Rect2i) -> String:
	for type: String in ROOMS:
		if rect(type, first_hall).has_point(c):
			return type
	return ""


static func in_slot(slot: int) -> String:
	for type: String in ROOMS:
		if ROOMS[type].slot == slot:
			return type
	return ""


## How many piles of cash and gold the vault shows for `money`.
static func vault_piles(money: int) -> int:
	if money < VAULT_FIRST_PILE:
		return 0
	return mini(Props.VAULT_SPOTS.size(), floori(log(float(money) / VAULT_FIRST_PILE) / log(2.0)) + 1)
