extends TestCase
## The translations: every language has every text, with the same placeholders, so a
## text formatted with `%` never misses an argument in one language only.

const CSV := "res://locale/translations.csv"


func _rows() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	var f := FileAccess.open(CSV, FileAccess.READ)
	if f == null:
		check(false, "can't open " + CSV)
		return rows
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() > 1:
			rows.append(row)
	return rows


static func _placeholders(text: String) -> Array[String]:
	var out: Array[String] = []
	var re := RegEx.create_from_string("%(%|[-+0-9.*]*[sdcfxX])")
	for m in re.search_all(text):
		if m.get_string() != "%%":
			out.append(m.get_string())
	return out


func test_every_language_has_every_text() -> void:
	var rows := _rows()
	check(rows.size() > 100, "the table is read")
	var header := rows[0]
	var keys := {}
	for i in range(1, rows.size()):
		var row := rows[i]
		check(not keys.has(row[0]), "key %s once" % row[0])
		keys[row[0]] = true
		check_eq(row.size(), header.size(), "%s has a column per language" % row[0])
		for c in range(1, mini(row.size(), header.size())):
			check(row[c].strip_edges() != "", "%s in %s" % [row[0], header[c]])


func test_placeholders_match() -> void:
	var rows := _rows()
	var header := rows[0]
	for i in range(1, rows.size()):
		var row := rows[i]
		var want := _placeholders(row[1])
		for c in range(2, mini(row.size(), header.size())):
			check_eq(_placeholders(row[c]), want, "%s in %s" % [row[0], header[c]])
