extends RefCounted
# All texts of the game. {n} is replaced by the nickname in the game.

const INTRO_TOP := "SCHACHT 9\n\nSektor 41 - Nachtschicht - Oktober 1987"
const INTRO_BOTTOM := "[ENTER]  Band einlegen"
const AFTERWORD := "Wen lässt du gerade warten, {n}?"

# Night 1: he feels his way closer. Everyday life, small details, confusion.
const NIGHT_1 := [
	"... {n}? Bist du das?",
	"... Hast du kurz Zeit?",
	"... Nur fünf Minuten. Mehr will ich nicht.",
	"... Komisch, deine Stimme durch die Wand zu hören.",
	"... Bei dir ist es der 14., oder? Bei mir der 21.",
	"... Hier brummt nichts. Es ist so still, {n}.",
	"... Deine Thermoskanne steht bei mir im Schrank. Mit Delle.",
	"... Ich habe sie letzten Winter fallen lassen.",
	"... Trinkst du den Kaffee noch immer schwarz?",
	"... Ich nehme jetzt Milch. Anna mag den Geruch.",
	"... Du kennst Anna nicht. Noch nicht, {n}.",
	"... Kurbel weiter. Ich warte.",
]

# Night 2: his life. The decision back then, the family, a quiet reproach.
const NIGHT_2 := [
	"... Danke für gestern, {n}.",
	"... Anna hat Fieber. Seit zwei Tagen.",
	"... Damals habe ich die Schicht abgesagt. Wegen eines Anrufs.",
	"... Nur ein Anruf. Ich weiß nicht mal mehr, von wem.",
	"... Wir streichen die Küche. Gelb. Ich wollte Weiß.",
	"... Anna hat gelbe Hände. Und gelbe Haare.",
	"... Ich esse jeden Abend mit ihnen. Du nicht, {n}.",
	"... Ich will dir nichts vorwerfen.",
	"... Doch. Ein bisschen.",
	"... Im Radio hieß es: Sektor 14. Am 21.",
	"... Bleib weg von Sektor 14, {n}.",
	"... Hör zu. Nicht nur mir.",
]
const NIGHT_2_ALT := "... Gestern hast du nicht geantwortet, {n}."

# Night 3: Friday. He pleads.
const NIGHT_3 := [
	"... Du bist wieder gekommen, {n}.",
	"... Heute ist Freitag. Heute ist es soweit.",
	"... Geh nicht zur Schicht. Nicht heute.",
	"... Ich weiß, du kannst nicht einfach gehen.",
	"... Ich konnte es damals auch nicht.",
	"... Ich habe mich hingesetzt und gewartet, bis es vorbei war.",
	"... Anna hat gefragt, ob du kommst. Ich sagte: Vielleicht.",
	"... Mir fehlt das Brummen. Das Gleichmäßige.",
	"... Kein Leben ist leichter, {n}. Nur anders schwer.",
	"... Ich habe mich nie entschuldigt. Du auch nicht.",
	"... Zieh den Korb hoch, {n}. Bitte.",
	"... Egal, was drin ist.",
]
const NIGHT_3_ALT := "... Ich klopfe seit zwei Nächten, {n}."


static func _list_for(night: int) -> Array:
	if night == 1:
		return NIGHT_1
	elif night == 2:
		return NIGHT_2
	return NIGHT_3


static func count_for(night: int) -> int:
	return _list_for(night).size()


# previous_heard: how often the player answered in the night before
static func message_line(night: int, idx: int, previous_heard: int) -> String:
	if idx == 0 and previous_heard == 0:
		if night == 2:
			return NIGHT_2_ALT
		elif night == 3:
			return NIGHT_3_ALT
	var entries := _list_for(night)
	return entries[clampi(idx, 0, entries.size() - 1)]


static func date_text(n: int) -> String:
	return "%d. Oktober 1987" % (13 + n)


# Interlude after night 1 and 2: depends on what the player did
static func interlude(night: int, heard: int, quota_ok: bool) -> String:
	var found_item := ""
	var note := ""
	if night == 1:
		found_item = "Im Spind: ein Schlüssel, der zu keiner deiner Türen passt."
		if heard >= 6:
			note = "Du hast fast alles gehört, {n}.\nDanke. Das hat mich gehalten."
		elif heard >= 2:
			note = "Du hast ein paar Mal geantwortet.\nIch habe mitgezählt, {n}."
		else:
			note = "Du hast mich kaum gehört, {n}.\nIch klopfe weiter."
	else:
		found_item = "Im Spind: ein Foto. Ein Mädchen, die Hände gelb vor Farbe."
		if quota_ok and heard >= 3:
			note = "Du hast beides geschafft, {n}.\nDas geht nicht lange gut."
		elif quota_ok:
			note = "Die Quote steht. Ich habe zugesehen,\nwie du an mir vorbeigekurbelt hast."
		elif heard >= 3:
			note = "Du hast Kisten verloren, weil du zugehört hast.\nIch weiß, was das kostet, {n}."
		else:
			note = "Weder Kisten noch ich. Das tut mir leid, {n}."
	return "%s   Schichtende   06:02\nDu stempelst aus.\n\n%s\nDazu ein Zettel in deiner Handschrift:\n\n%s\n\n%s   Nacht %d   22:40" % [
		date_text(night), found_item, note, date_text(night + 1), night + 1]


# Terminal pages in the anteroom (capital letters without umlauts, like 1987)
static func terminal(side: int, call_name: String) -> String:
	if side == 0:
		return "BERGBAU AG        REVIER 41\nRECHENZENTRUM    TERMINAL 07\nDATUM 14.10.1987     22:31\n------------------------------\nANMELDUNG SCHICHTFUEHRER\n(NAME, ENTER ZUM BESTAETIGEN)\nRUFNAME: "
	elif side == 1:
		return "ARBEITSANWEISUNG SEKTOR 41\n------------------------------\n1. WINDE 9 BEDIENEN. KISTEN\n   AM SCHACHT HOCHZIEHEN.\n2. SOLL: NACHT 1 = 8 KISTEN\n   NACHT 2 = 10, NACHT 3 = 12\n3. DRUCK AM VENTIL HALTEN.\n   BEI NULL STEHT DIE WINDE.\n\n[ENTER] WEITER"
	elif side == 2:
		return "BEDIENUNG\n------------------------------\nLEERTASTE  WINDE KURBELN\nF          VENTIL PUMPEN\nQ          ROHR 3 ABHOEREN\nE          GENAU HINSEHEN\nMAUS       UMSEHEN\n\n[ENTER] WEITER"
	var greeting := "GLUECKAUF."
	if call_name != "":
		greeting = "GLUECKAUF, " + call_name.to_upper() + "."
	return "HINWEIS DER BETRIEBSLEITUNG\n------------------------------\nKLOPFGERAEUSCHE IM ROHR SIND\nNORMALE ROHRGERAEUSCHE.\nABHOEREN IST NICHT VORGESEHEN\nUND WIRD NICHT VERGUETET.\n\n" + greeting + "\n\n[ENTER] SCHICHT ANTRETEN"
