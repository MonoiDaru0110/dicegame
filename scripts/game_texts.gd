class_name GameTexts
extends RefCounted

const CSV_PATH := "res://localization/texts.csv"
static var _initialized: bool = false

## ナレーターの条件・プール定義（テキスト本文は localization/texts.csv で管理）
const NARRATOR_ZOROME_6_POOL: Array = [
	{"key": "NARRATOR_ZOROME_6_0"},
	{"key": "NARRATOR_ZOROME_6_1"},
	{"key": "NARRATOR_ZOROME_6_2"},
]

const NARRATOR_ZOROME_OTHER_POOL: Array = [
	{"key": "NARRATOR_ZOROME_OTHER_3", "min_dice": 3},
	{"key": "NARRATOR_ZOROME_OTHER_5", "min_dice": 5},
	{"key": "NARRATOR_ZOROME_OTHER_4", "min_dice": 4},
]

const NARRATOR_NEAR_MISS_POOL: Array = [
	{"key": "NARRATOR_NEAR_MISS_4_PROB", "min_dice": 4},
	{"key": "NARRATOR_NEAR_MISS_4_LUCK", "min_dice": 4},
	{"key": "NARRATOR_NEAR_MISS_3_CLOSE", "min_dice": 4},
]

const NARRATOR_IDLE_POOL: Array = [
	{"key": "NARRATOR_IDLE_EINSTEIN", "min_dice": 0},
	{"key": "NARRATOR_IDLE_GAMBLER", "min_dice": 0},
	{"key": "NARRATOR_IDLE_ALEA", "min_dice": 0},
	{"key": "NARRATOR_IDLE_CALC_5PLUS", "min_dice": 5},
]


## CSVから翻訳データを読み込んで TranslationServer に登録する
static func init_translations(default_locale: String = "ja") -> void:
	if _initialized:
		return
	_initialized = true

	var f := FileAccess.open(CSV_PATH, FileAccess.READ)
	if f == null:
		push_warning("GameTexts: Failed to open %s" % CSV_PATH)
		return

	var header := f.get_csv_line()
	if header.size() < 2:
		return

	var translations: Array[Translation] = []
	for col in range(1, header.size()):
		var tr_obj := Translation.new()
		tr_obj.locale = header[col].strip_edges()
		translations.append(tr_obj)

	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.is_empty():
			continue
		var key := row[0].strip_edges()
		if key == "":
			continue
		for col in range(1, mini(row.size(), header.size())):
			translations[col - 1].add_message(key, row[col])

	for tr_obj in translations:
		TranslationServer.add_translation(tr_obj)

	TranslationServer.set_locale(default_locale)


## 単一行テキストを取得（必要に応じて {var} を置換）
static func t(key: String, vars: Dictionary = {}) -> String:
	var s := String(TranslationServer.translate(key))
	if not vars.is_empty():
		s = s.format(vars)
	return s


## 改行区切りの複数行テキストを配列で取得
static func lines(key: String, vars: Dictionary = {}) -> Array[String]:
	var result: Array[String] = []
	for part in t(key, vars).split("\n"):
		result.append(part)
	return result


## ゾロ目役名を取得
static func zorome_name(count: int) -> String:
	if count >= 2 and count <= 6:
		return t("ZOROME_%d" % count)
	return t("ZOROME_FALLBACK", {"count": count})
