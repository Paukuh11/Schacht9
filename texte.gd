extends RefCounted
# Alle Texte des Spiels. {n} wird im Spiel durch den Spitznamen ersetzt.

const INTRO_OBEN := "SCHACHT 9\n\nSektor 41 - Nachtschicht - Oktober 1987"
const INTRO_UNTEN := "[ENTER]  Band einlegen"
const NACHSATZ := "Wen lässt du gerade warten, {n}?"

# Nacht 1: Er tastet sich heran. Alltag, kleine Details, Verwirrung.
const NACHT_1 := [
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

# Nacht 2: Sein Leben. Die Entscheidung von damals, die Familie, ein leiser Vorwurf.
const NACHT_2 := [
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
const NACHT_2_ALT := "... Gestern hast du nicht geantwortet, {n}."

# Nacht 3: Freitag. Er bittet.
const NACHT_3 := [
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
const NACHT_3_ALT := "... Ich klopfe seit zwei Nächten, {n}."


static func _liste(nacht: int) -> Array:
	if nacht == 1:
		return NACHT_1
	elif nacht == 2:
		return NACHT_2
	return NACHT_3


static func anzahl(nacht: int) -> int:
	return _liste(nacht).size()


# vorher: wie oft der Spieler in der Nacht davor geantwortet hat
static func botschaft(nacht: int, idx: int, vorher: int) -> String:
	if idx == 0 and vorher == 0:
		if nacht == 2:
			return NACHT_2_ALT
		elif nacht == 3:
			return NACHT_3_ALT
	var liste := _liste(nacht)
	return liste[clampi(idx, 0, liste.size() - 1)]


static func datum(n: int) -> String:
	return "%d. Oktober 1987" % (13 + n)


# Zwischensequenz nach Nacht 1 und 2: haengt davon ab, was der Spieler getan hat
static func zwischen(nacht: int, gehoert: int, quote_ok: bool) -> String:
	var fund := ""
	var zettel := ""
	if nacht == 1:
		fund = "Im Spind: ein Schlüssel, der zu keiner deiner Türen passt."
		if gehoert >= 6:
			zettel = "Du hast fast alles gehört, {n}.\nDanke. Das hat mich gehalten."
		elif gehoert >= 2:
			zettel = "Du hast ein paar Mal geantwortet.\nIch habe mitgezählt, {n}."
		else:
			zettel = "Du hast mich kaum gehört, {n}.\nIch klopfe weiter."
	else:
		fund = "Im Spind: ein Foto. Ein Mädchen, die Hände gelb vor Farbe."
		if quote_ok and gehoert >= 3:
			zettel = "Du hast beides geschafft, {n}.\nDas geht nicht lange gut."
		elif quote_ok:
			zettel = "Die Quote steht. Ich habe zugesehen,\nwie du an mir vorbeigekurbelt hast."
		elif gehoert >= 3:
			zettel = "Du hast Kisten verloren, weil du zugehört hast.\nIch weiß, was das kostet, {n}."
		else:
			zettel = "Weder Kisten noch ich. Das tut mir leid, {n}."
	return "%s   Schichtende   06:02\nDu stempelst aus.\n\n%s\nDazu ein Zettel in deiner Handschrift:\n\n%s\n\n%s   Nacht %d   22:40" % [
		datum(nacht), fund, zettel, datum(nacht + 1), nacht + 1]


# Seiten des Terminals im Vorraum (Grossbuchstaben ohne Umlaute, wie 1987)
static func terminal(seite: int, rufname: String) -> String:
	if seite == 0:
		return "BERGBAU AG        REVIER 41\nRECHENZENTRUM    TERMINAL 07\nDATUM 14.10.1987     22:31\n------------------------------\nANMELDUNG SCHICHTFUEHRER\n(NAME, ENTER ZUM BESTAETIGEN)\nRUFNAME: "
	elif seite == 1:
		return "ARBEITSANWEISUNG SEKTOR 41\n------------------------------\n1. WINDE 9 BEDIENEN. KISTEN\n   AM SCHACHT HOCHZIEHEN.\n2. SOLL: NACHT 1 = 8 KISTEN\n   NACHT 2 = 10, NACHT 3 = 12\n3. DRUCK AM VENTIL HALTEN.\n   BEI NULL STEHT DIE WINDE.\n\n[ENTER] WEITER"
	elif seite == 2:
		return "BEDIENUNG\n------------------------------\nLEERTASTE  WINDE KURBELN\nF          VENTIL PUMPEN\nQ          ROHR 3 ABHOEREN\nE          GENAU HINSEHEN\nMAUS       UMSEHEN\n\n[ENTER] WEITER"
	var gruss := "GLUECKAUF."
	if rufname != "":
		gruss = "GLUECKAUF, " + rufname.to_upper() + "."
	return "HINWEIS DER BETRIEBSLEITUNG\n------------------------------\nKLOPFGERAEUSCHE IM ROHR SIND\nNORMALE ROHRGERAEUSCHE.\nABHOEREN IST NICHT VORGESEHEN\nUND WIRD NICHT VERGUETET.\n\n" + gruss + "\n\n[ENTER] SCHICHT ANTRETEN"
