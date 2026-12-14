extends Node

signal state_updated
signal combat_log_emitted(text: String, accent: String)
signal toast_emitted(text: String)
signal enemy_hit_visual(dmg: float, is_crit: bool, killed: bool)
signal offline_reward_ready(report: Dictionary)
signal unstable_event_changed(active: bool, progress: float)

const SAVE_PATH := "user://thunderborn_save.json"

var state: Dictionary = {}
var attack_timer: float = 0.0
var save_timer: float = 0.0
var _last_lore_scan: float = 0.0
var _unstable_active: bool = false
var _unstable_until_ms: int = 0

const PALETTES := {
	"raiden": {"name": "Electro Violet", "main": Color("#c28aff"), "sub": Color("#9d4edd"), "core": Color("#ffffff"), "bg": Color("#090710"), "panel": Color("#161021")},
	"honkai": {"name": "Herrscher of Thunder", "main": Color("#ff1e42"), "sub": Color("#9e0031"), "core": Color("#fff0f3"), "bg": Color("#080508"), "panel": Color("#180a13")},
	"storm": {"name": "Violetter Sturm", "main": Color("#9d7aff"), "sub": Color("#5b3fd9"), "core": Color("#f2eeff"), "bg": Color("#070612"), "panel": Color("#121026")},
	"crimson": {"name": "Crimson Eclipse", "main": Color("#ff5c93"), "sub": Color("#a3164b"), "core": Color("#fff0f6"), "bg": Color("#0d060a"), "panel": Color("#1c0d16")},
	"midnight": {"name": "Midnight Azure", "main": Color("#38bdf8"), "sub": Color("#1d4ed8"), "core": Color("#f0f9ff"), "bg": Color("#060a12"), "panel": Color("#0e1726")},
	"sovereign": {"name": "Goldener Tribut-Souverän", "main": Color("#ffd166"), "sub": Color("#9d4edd"), "core": Color("#ffffff"), "bg": Color("#0b0711"), "panel": Color("#1b1224")},
}

const UPGRADE_DATA := [
	{"id": "power", "icon": "ϟ", "name": "Urblitz verstärken", "desc": "Erhöht den Grundschaden jedes Angriffs.", "base": 8.0, "growth": 1.55, "stat": "+5 Grundschaden & +14 % Schaden pro Rang"},
	{"id": "speed", "icon": "➶", "name": "Sturmtempo", "desc": "Vaelith greift schneller an (>6.0 AS wird Übertempo-DMG).", "base": 12.0, "growth": 1.70, "stat": "+0,12 Angriffe/Sek. pro Rang"},
	{"id": "crit", "icon": "✧", "name": "Kritische Entladung", "desc": "Erhöht die Chance auf kritische Treffer.", "base": 25.0, "growth": 1.85, "stat": "+3 % Krit-Chance pro Rang"},
	{"id": "essence", "icon": "◇", "name": "Essenzsammler", "desc": "Mehr Blitzessenz pro besiegtem Gegner.", "base": 35.0, "growth": 1.90, "stat": "+20 % Blitzessenz pro Rang"},
	{"id": "greed", "icon": "◈", "name": "Göttlicher Tribut", "desc": "Steigert die Goldausbeute aus allen Kämpfen.", "base": 50.0, "growth": 1.80, "stat": "+18 % Gold pro Rang"},
	{"id": "penetration", "icon": "☍", "name": "Donner-Durchbruch", "desc": "Erhöht den kritischen Trefferschaden massiv.", "base": 85.0, "growth": 1.95, "stat": "+25 % Krit-Schaden pro Rang"},
]

const SKILL_DATA := [
	{"id": "chain", "icon": "ϟ", "name": "Kettenurteil", "desc": "Blitze springen auf zusätzliche Ziele über.", "stat": "+12 % Chance & +15 % Ketten-Schaden pro Rang", "cost": 35.0},
	{"id": "storm", "icon": "✹", "name": "Auge des Sturms", "desc": "Dauerhafter Flächenschaden an allen Gegnern.", "stat": "+8 % Gesamtschaden pro Rang", "cost": 100.0},
	{"id": "wrath", "icon": "☄", "name": "Zorn der Ersten Ära", "desc": "Eine gewaltige Entladung trifft besonders hart.", "stat": "+400 % Entladungs-Schaden pro Rang", "cost": 250.0},
	{"id": "nova", "icon": "✵", "name": "Leeren-Nova", "desc": "Entfesselt regelmäßig eine dunkle Elektro-Explosion.", "stat": "+35 % Gesamtschaden pro Rang", "cost": 600.0},
	{"id": "timefracture", "icon": "⏳", "name": "Zeitriss-Impuls", "desc": "Verkürzt Zeit zwischen Schlägen & lädt Entladung schneller.", "stat": "+8 % Tempo & +14 % Aufladung pro Rang", "cost": 1400.0},
]

const RELIC_DATA := [
	{"id": "spear", "icon": "⚔", "name": "Nharak – Klinge des letzten Donners", "rarity": "LEGENDÄR", "basePct": 25.0, "unlock": 5, "baseEssCost": 150.0, "baseEchoCost": 2, "lore": "Geschmiedet aus dem erstarrten Kern des ersten Urblitzes auf Nharak."},
	{"id": "heart", "icon": "◆", "name": "Das Herz des Sturms", "rarity": "LEGENDÄR", "basePct": 35.0, "unlock": 10, "baseEssCost": 260.0, "baseEchoCost": 2, "lore": "Ein unaufhörlich pulsierender Kristall aus verdichtetem Äther."},
	{"id": "mask", "icon": "◈", "name": "Die Maske des falschen Gottes", "rarity": "MYTHISCH", "basePct": 50.0, "unlock": 20, "baseEssCost": 480.0, "baseEchoCost": 3, "lore": "Fragment des goldenen Visiers von Aureons Stellvertreter."},
	{"id": "crown", "icon": "♛", "name": "Krone der vergessenen Ära", "rarity": "MYTHISCH", "basePct": 25.0, "unlock": 30, "baseEssCost": 850.0, "baseEchoCost": 3, "lore": "Der dunkle Reif der ersten Sturmsouveränin."},
	{"id": "chalice", "icon": "⚱", "name": "Kelch der Sternenasche", "rarity": "MYTHISCH", "basePct": 40.0, "unlock": 40, "baseEssCost": 1400.0, "baseEchoCost": 4, "lore": "Geformt aus dem erloschenen Metall eines gefallenen Himmelskörpers."},
	{"id": "wings", "icon": "🪶", "name": "Schwingen der Finsternis", "rarity": "GÖTTLICH", "basePct": 30.0, "unlock": 50, "baseEssCost": 2400.0, "baseEchoCost": 5, "lore": "Gewoben aus dem nachtschwarzen Sturmwind jenseits des Sternenabgrunds."},
	{"id": "mirror", "icon": "🪞", "name": "Spiegel der Ewigkeit", "rarity": "GÖTTLICH", "basePct": 50.0, "unlock": 60, "baseEssCost": 4000.0, "baseEchoCost": 6, "lore": "Eine polierte Scheibe aus erstarrter Zeit vom Rand des großen Zeitrisses."},
	{"id": "throne", "icon": "⚡", "name": "Splitter des Götterthrons", "rarity": "TRANZENDENT", "basePct": 100.0, "unlock": 75, "baseEssCost": 6500.0, "baseEchoCost": 8, "lore": "Ein schwarzer Monolith-Splitter aus Aureons Allerheiligstem."},
]

const TALENT_DATA := [
	{"id": "memory", "icon": "☽", "name": "Erinnerung", "desc": "+15 % Offline-Ertrag pro Rang", "base": 2, "max": 10},
	{"id": "revenge", "icon": "ϟ", "name": "Vergeltung", "desc": "+12 % Gesamtschaden pro Rang", "base": 3, "max": 10},
	{"id": "truth", "icon": "✧", "name": "Wahrheit", "desc": "+10 % Ewigkeitsechos beim Prestige pro Rang", "base": 4, "max": 10},
	{"id": "divinity", "icon": "♛", "name": "Göttliche Präsenz", "desc": "+20 % Gold & Blitzessenz pro Rang", "base": 5, "max": 10},
	{"id": "cataclysm", "icon": "☄", "name": "Kataklysmus", "desc": "+30 % Krit-Schaden pro Rang", "base": 6, "max": 10},
	{"id": "overdrive", "icon": "♾", "name": "Echo-Überladung", "desc": "+15 % Schaden & +10 % Gold/Essenz (Kein Limit)", "base": 10, "max": 9999},
]

const CONSTELLATIONS_DATA := [
	{"id": "twilightBlade", "icon": "⚔", "name": "Die Dämmerungsklinge", "desc": "+18 % Gesamtschaden & +10 % Krit-Schaden pro Stern", "cost": 3, "max": 5},
	{"id": "brokenThrone", "icon": "♛", "name": "Der Gebrochene Thron", "desc": "+22 % Gold & Blitzessenz + Echo-Chance bei Bossen pro Stern", "cost": 4, "max": 5},
	{"id": "primalHeart", "icon": "⚡", "name": "Urblitz-Herz", "desc": "+15 % Entladungs-Tempo & +1 Start-Stapel nach Prestige", "cost": 5, "max": 5},
]

const DISTRICTS_DATA := [
	{"id": "harbor", "name": "⚓ Sturmhafen & Werften", "cost": 1500.0, "bonus": "+15 % Gold-Ertrag"},
	{"id": "foundry", "name": "🏭 Äther-Gießerei", "cost": 4500.0, "bonus": "+15 % Blitzessenz-Ertrag"},
	{"id": "cathedral_row", "name": "🕯 Tempelviertel", "cost": 14000.0, "bonus": "+18 % Gesamtschaden"},
	{"id": "sky_citadel", "name": "👑 Wolken-Syndikat", "cost": 40000.0, "bonus": "+50 % Monopol-Profit (bei 4/4)"},
]

const LYSERA_CHAPTERS := [
	{"id": "ch1", "title": "I · Das unmögliche Echo", "prompt": "Lysera: „Hör sofort auf, deinen Druck zu verbergen! Ich erkenne dieses violette Gewitter unter Millionen – selbst nach tausend Jahren! Vae?! Bist du das wirklich?!“", "reply": "Vaelith: „Hast du geglaubt, ein paar Ketten und tausend Jahre Eis reichen aus, um mich loszuwerden, Lysera?“", "followup": "Lysera: „Hah …! Dieses arrogante Schnauben! Meine Hand zittert am Schwertgriff – willkommen zurück unter den Lebenden, Vae!“"},
	{"id": "ch2", "title": "II · Tausend Jahre Stille", "prompt": "Lysera: „Nach deinem Sturz ließ Aureon jedes Denkmal schleifen. Warum hast du mich damals vor der Schlacht weggeschickt?“", "reply": "Vaelith: „Weil ich wusste, dass es eine Falle war. Einer von uns musste überleben, um unser Versprechen zu tragen.“", "followup": "Lysera: „Typisch Vaelith … entscheidest einfach allein über unser Schicksal. Aber diesmal kämpfst du nicht mehr allein!“"},
	{"id": "ch3", "title": "III · 49 zu 49", "prompt": "Lysera: „Vergiss nicht: Zwischen uns steht es seit den Klippen von Nharak noch immer 49 zu 49!“", "reply": "Vaelith: „In meiner Erinnerung stand es 50 zu 49 für mich, Lysera.“", "followup": "Lysera: „Lügnerin! Sobald Aureons Thron in Trümmern liegt, tragen wir den entscheidenden Kampf aus!“"},
]

const SERAPHINA_CHAPTERS := [
	{"id": "s1", "title": "I · Die Hüterin der Sterne", "prompt": "Seraphina: „Die Sternenkarten flüstern wieder deinen Namen, Vaelith. Selbst der Zeitriss bebt unter deinem Urblitz.“", "reply": "Vaelith: „Dann haben die Sterne besser aufgepasst als Aureons Chronisten, Seraphina.“", "followup": "Seraphina: „Ich habe auf dich gewartet. Mein Astrallicht lenkt deine Entladungen direkt auf ihre Schwachstellen.“"},
	{"id": "s2", "title": "II · Das gebrochene Siegel", "prompt": "Seraphina: „Aureon fürchtet vor allem das Erwachen der alten Sphären. Wie weit reicht dein Druck inzwischen?“", "reply": "Vaelith: „Bis an die Grundmauern seines Throns. Kein Siegel hält den Sturm auf Dauer auf.“", "followup": "Seraphina: „Dann zeig dem Himmel, was eine vergessene Göttin vermag.“"},
]

const AUREON_CHAPTERS := [
	{"id": "a1", "title": "I · Stimme vom Ewigen Thron", "prompt": "Aureon: „Unmöglich … das Siegel der Ersten Ära sollte dich für alle Ewigkeit im Eis halten, Vaelith.“", "reply": "Vaelith: „Dein Siegel war stark, Aureon – doch mein Zorn war älter als dein Thron.“", "followup": "Aureon: „Wage es nicht, dein Schicksal ein zweites Mal herauszufordern, Sturmgeborene!“"},
	{"id": "a2", "title": "II · Das falsche Licht", "prompt": "Aureon: „Selbst wenn du meine Statuen zerschlägst, bleibt mein Thron unantastbar.“", "reply": "Vaelith: „Jeder Koloss, der fällt, bringt mich einen Schritt näher an dein wahres Antlitz.“", "followup": "Aureon: „Wir werden sehen, ob dein Blitz den letzten Schleier zerreißt.“"},
]

const MORTAL_ENCOUNTERS := [
	{"id": "child_frost", "title": "Ein frierendes Kind in den Ruinen", "desc": "Ein sterbliches Kind kauert im Schneesturm zwischen zerbrochenen Statuen und blickt furchtsam auf deinen violetten Schimmer.", "mercy": "Du entzündest einen warmen Funken im Holz. Das Kind wärmt sich, während du im Schatten bleibst.", "wrath": "Dein kalter Schatten zieht vorbei; Sterbliche sind nicht dein Kampf."},
	{"id": "blind_chronicler", "title": "Der blinde Chronist", "desc": "Ein alter blinder Mann tastet über eine Steintafel: „Hier stand einst ein achter Name …“", "mercy": "Du flüsterst: „Ihr Name war Vaelith.“ Der Alte sinkt ehrfürchtig auf die Knie.", "wrath": "Du lässt ihn im Dunkeln und gehst lautlos weiter."},
	{"id": "blacksmith_ruins", "title": "Der Waffenschmied der Grenzstadt", "desc": "Ein Schmied hämmert verzweifelt auf stumpfes Eisen vor dem Angriff der Schattenbestien.", "mercy": "Ein Blitzfunke prägt Donner-Runen in seine Klinge – sie summt vor neuer Kraft.", "wrath": "„Stahl rettet euch nicht. Nur euer Wille.“ Du ziehst weiter."},
	{"id": "star_gazer", "title": "Der Sternendeuter auf dem Observatorium", "desc": "Ein Astronom richtet sein Fernrohr auf violette Risse am Firmament: „Die Sturmgeborene kehrt zurück!“", "mercy": "Du lässt seine Linse kurz aufleuchten, sodass er die Wahrheit über Aureons Thron erkennt.", "wrath": "Du stehst ungesehen über ihm und blickst hinab auf dein altes Reich."},
]

const WISHLIST_DATA := [
	{"id": "wish_tea", "icon": "🍵", "title": "Sternenblüten-Tee", "desc": "Hygiene ≥ 75 % & mind. 1 Lounge-Aktion", "reward": "+1 AP & +150 Echos-Goldschub"},
	{"id": "wish_bath", "icon": "🛁", "title": "Warmes Ruhemoment", "desc": "Hygiene ≥ 90 % & mind. 2 Lounge-Aktionen", "reward": "+120s Gold-Schub"},
	{"id": "wish_boss", "icon": "⚔", "title": "Kolosse bezwingen", "desc": "Mind. 3 Boss-Siege erzielt", "reward": "+1 Spiegelscherbe"},
	{"id": "wish_harmony", "icon": "⚖", "title": "Innere Harmonie", "desc": "Harmonie aktiv & mind. 1 Lounge-Aktion", "reward": "+2 Ewigkeitsechos"},
]

const LOUNGE_ACTIVITIES := [
	{"id": "bath", "pool": "bath", "icon": "🚿", "name": "Äther-Dusche", "desc": "Wäscht Frost & Blitzasche ab (+40 % Hygiene).", "reward": "+30 % Entladung & +20 % Essenz (10m)", "hygiene": 40.0, "dmg": 1.0, "ess": 1.2, "oc": 1.3},
	{"id": "towel", "pool": "towel", "icon": "👘", "name": "Abtrocknen & Ruhe", "desc": "Im Handtuch am Mondlicht-Fenster entspannen (+35 % Hygiene).", "reward": "+50 % Siegel-Kompression (10m)", "hygiene": 35.0, "dmg": 1.05, "ess": 1.0, "oc": 1.15},
	{"id": "tea", "pool": "tea", "icon": "🍵", "name": "Sternenblüten-Tee", "desc": "Heißer Tee in der Lounge (+25 % Hygiene & Sofort-Beute).", "reward": "+35 Min. Gold-Schub & +15 % Entladung", "hygiene": 25.0, "dmg": 1.0, "ess": 1.0, "oc": 1.15},
	{"id": "sleep", "pool": "casual", "icon": "🛏", "name": "Tiefschlaf-Ruhe", "desc": "Vollständige Regeneration (+50 % Hygiene & +2 AP).", "reward": "+15 % Gesamtschaden (10m)", "hygiene": 50.0, "dmg": 1.15, "ess": 1.1, "oc": 1.1},
]

const GEMACH_ACTIVITIES := [
	{"id": "masturbate", "pool": "solo", "icon": "🔥", "name": "Sich selbst hingeben", "desc": "Baut angestaute Spannung ab (-45 % Spannung).", "reward": "+35 % Gesamtschaden (10m)", "drop": 45.0, "dmg": 1.35, "ess": 1.0, "oc": 1.0},
	{"id": "ether_toy", "pool": "toy", "icon": "⚡", "name": "Äther-Vibrationsrelikt", "desc": "Intensive Stimulation mit Urblitz-Kristall (-55 % Spannung).", "reward": "+45 % Entladung & +20 % Schaden (10m)", "drop": 55.0, "dmg": 1.20, "ess": 1.0, "oc": 1.45},
	{"id": "mirror_tease", "pool": "mirror", "icon": "🪞", "name": "Lust vor dem Spiegel", "desc": "Genießt ihren göttlichen Anblick (-35 % Spannung).", "reward": "+40 % Blitzessenz & +25 % Schaden (10m)", "drop": 35.0, "dmg": 1.25, "ess": 1.40, "oc": 1.0},
	{"id": "bath_pleasure", "pool": "bath_nsfw", "icon": "🛁", "name": "Heißes Äther-Bad", "desc": "Entspannt Körper und Geist vollkommen (-50 % Spannung).", "reward": "+30 % auf Schaden, Essenz & Entladung (10m)", "drop": 50.0, "dmg": 1.30, "ess": 1.30, "oc": 1.30},
]

const BUSINESS_UNITS := [
	{"id": "estates", "pool": "estates", "icon": "🏢", "name": "Immobilien-Imperium", "desc": "Penthouses, Casinos & Stadtviertel für stetige Mieteinnahmen.", "baseCost": 250.0, "growth": 1.65, "costType": "gold"},
	{"id": "cartel", "pool": "cartel", "icon": "🧪", "name": "Untergrund-Kartell", "desc": "Schwarzmarkt-Handel mit hochreinen Äther-Substanzen.", "baseCost": 450.0, "growth": 1.72, "costType": "gold"},
	{"id": "nightclub", "pool": "suit", "icon": "🥂", "name": "VIP-Clubs & Geldwäsche", "desc": "Steigert alle Syndikats-Einnahmen um +25 % pro Stufe.", "baseCost": 800.0, "growth": 1.85, "costType": "gold"},
	{"id": "dominance", "pool": "dominant", "icon": "👑", "name": "Syndikats-Dominanz", "desc": "+30 % Imperiums-Profit & +8 % Kampfschaden pro Stufe.", "baseCost": 120.0, "growth": 1.95, "costType": "essence"},
]

const MEMORIES_DATA := [
	{"stage": 3, "title": "Ein Name im Eis", "text": "Ein Wächter flüstert einen Namen, den niemand mehr kennt: Vaelith."},
	{"stage": 7, "title": "Die verbrannten Chroniken", "text": "Die Geschichte wurde nicht vergessen. Sie wurde absichtlich ausgelöscht."},
	{"stage": 10, "title": "Der erste Verrat", "text": "Aureon fürchtete den Urblitz mehr als jede Armee."},
	{"stage": 15, "title": "Der letzte Kampf", "text": "Vaelith erreichte den göttlichen Thron – und brachte Aureon zu Fall."},
	{"stage": 25, "title": "Das falsche Licht", "text": "Etwas anderes trug Aureons Gesicht. Der wahre Gott bleibt verborgen."},
	{"stage": 35, "title": "Das Sternengrab", "text": "Tief unter der Kathedrale liegen die Gebeine der ersten Göttergeneration."},
	{"stage": 45, "title": "Die Stimme im Donner", "text": "Der Urblitz ist keine bloße Waffe – er ist das Bewusstsein der alten Welt."},
	{"stage": 60, "title": "Aureons wahre Zuflucht", "text": "Jenseits des Zeitrisses wartet Aureon auf den Tag, an dem das Siegel bricht."},
	{"stage": 75, "title": "Die Rückkehr der Göttin", "text": "Der Himmel färbt sich violett. Die Welt erinnert sich wieder an ihren wahren Namen."},
]

func _ready() -> void:
	init_default_state()
	load_game()

func init_default_state() -> void:
	var now_ms := int(Time.get_unix_time_from_system() * 1000.0)
	state = {
		"gold": 0.0,
		"essence": 0.0,
		"echoes": 0,
		"stage": 1,
		"maxStageReached": 1,
		"holdStage": false,
		"enemyHp": 100.0,
		"enemyMax": 100.0,
		"attack": 8.0,
		"attackSpeed": 0.8,
		"upgrades": {"power": 0, "speed": 0, "crit": 0, "essence": 0, "greed": 0, "penetration": 0},
		"skills": {"chain": 0, "storm": 0, "wrath": 0, "nova": 0, "timefracture": 0},
		"talents": {"memory": 0, "revenge": 0, "truth": 0, "divinity": 0, "cataclysm": 0, "overdrive": 0},
		"constellations": {"twilightBlade": 0, "brokenThrone": 0, "primalHeart": 0},
		"transcendencePts": 0,
		"transUpgrades": {"dmg": 0, "gold": 0, "startStage": 0, "ap": 0},
		"urgoddessWins": 0,
		"claimedSiegeStages": [],
		"buyMult": "1",
		"relics": [],
		"relicStars": {},
		"memories": [],
		"kills": 0,
		"bossKills": 0,
		"overcharge": 0.0,
		"overchargeStacks": 0,
		"activeOverchargeStacks": 0,
		"overchargeActiveUntil": 0,
		"aureonEyeMeter": 0.0,
		"brokenEyeBuffUntil": 0,
		"invasionActive": false,
		"doppelgangerActive": false,
		"activeInquisitorName": "",
		"reiatsuSuppressed": false,
		"reiatsuCompression": 0.0,
		"reiatsuUnleashedUntil": 0,
		"blackFocusHolding": false,
		"lastTime": now_ms,
		"muted": false,
		"musicEnabled": true,
		"ostPlayMode": "dynamic",
		"tabOstOverrides": {"battle": "auto", "relics": "auto", "lounge": "auto", "business": "auto", "prestige": "auto", "lore": "auto", "settings": "auto"},
		"palette": "raiden",
		"portraitMode": "vaelith_png",
		"characterTitle": "Die Sturmgeborene",
		"selectedTitle": "stormborn",
		"reincarnations": 0,
		"ngPlusCount": 0,
		"mirrorShards": 0,
		"mirrorRefinements": {"power": 0, "speed": 0, "crit": 0, "essence": 0, "greed": 0, "penetration": 0},
		"actionPoints": {"val": 4, "max": 4, "lastRegenAt": now_ms},
		"loungeEnabled": true,
		"businessEnabled": true,
		"nsfwEnabled": false,
		"nsfwUnlocked": false,
		"lounge": {"hygiene": 50.0, "dailyActions": 0, "buff": {"label": "", "dmgMult": 1.0, "essMult": 1.0, "ocMult": 1.0, "until": 0}},
		"nsfw": {"tension": 55.0, "totalActions": 0, "buff": {"label": "", "dmgMult": 1.0, "essMult": 1.0, "ocMult": 1.0, "until": 0}},
		"business": {"estates": 0, "cartel": 0, "nightclub": 0, "dominance": 0, "activeRival": "", "suppressedRivals": 0, "buff": {"label": "", "dmgMult": 1.0, "goldMult": 1.0, "essMult": 1.0, "until": 0}},
		"conqueredDistricts": [],
		"claimedWishes": [],
		"mercyCount": 0,
		"wrathCount": 0,
		"activeCompanion": "",
		"rivalDialogues": {},
		"friend2Dialogues": {},
		"aureonDialogues": {},
		"encounterChoices": {},
		"dailyLogin": {"lastClaimDate": "", "streak": 0, "totalDays": 0},
	}
	state["enemyMax"] = calc_enemy_max(1)
	state["enemyHp"] = state["enemyMax"]

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		enable_auto_smart_farm_for_offline()
		save_game()

func _process(delta: float) -> void:
	var dt := minf(delta, 0.5)
	var now_ms := int(Time.get_unix_time_from_system() * 1000.0)

	# AP regeneration (every 15 min)
	var ap: Dictionary = state["actionPoints"]
	var max_ap := 4 + int(state["transUpgrades"].get("ap", 0))
	ap["max"] = max_ap
	var last_ap: int = int(ap.get("lastRegenAt", now_ms))
	if int(ap.get("val", max_ap)) < max_ap and now_ms - last_ap >= 900000:
		var gained := int((now_ms - last_ap) / 900000)
		ap["val"] = mini(max_ap, int(ap.get("val", max_ap)) + gained)
		ap["lastRegenAt"] = last_ap + gained * 900000

	# Passive Business income
	if state.get("businessEnabled", true):
		var biz := get_total_biz_income_per_sec()
		state["gold"] = float(state["gold"]) + float(biz["goldPerSec"]) * dt
		state["essence"] = float(state["essence"]) + float(biz["essPerSec"]) * dt

	# Siegel-Täuschung (Reiatsu Compression)
	if state.get("reiatsuSuppressed", false):
		var comp := float(state.get("reiatsuCompression", 0.0))
		if comp < 100.0:
			state["reiatsuCompression"] = minf(100.0, comp + dt * 5.0)

	# Instabile Entladung (2s reaction window)
	if _unstable_active:
		var rem_ms := _unstable_until_ms - now_ms
		if rem_ms <= 0:
			_unstable_active = false
			unstable_event_changed.emit(false, 0.0)
		else:
			unstable_event_changed.emit(true, clampf(float(rem_ms) / 2000.0, 0.0, 1.0))

	# Divine Overcharge charging
	if not is_overcharged():
		var stacks := int(state.get("overchargeStacks", 0))
		if stacks < 5:
			var primal_lvl := int(state["constellations"].get("primalHeart", 0))
			var charge_rate := (5.5 / (1.0 + stacks * 0.45)) * (1.0 + float(primal_lvl) * 0.15)
			charge_rate *= (1.0 + float(state["skills"].get("timefracture", 0)) * 0.14)
			charge_rate *= get_relic_bonus_mult("wings")
			var lb: Dictionary = state["lounge"].get("buff", {})
			if int(lb.get("until", 0)) > now_ms:
				charge_rate *= float(lb.get("ocMult", 1.0))
			var nb: Dictionary = state["nsfw"].get("buff", {})
			if int(nb.get("until", 0)) > now_ms:
				charge_rate *= float(nb.get("ocMult", 1.0))
			if state.get("blackFocusHolding", false):
				charge_rate *= 3.5
			var oc := float(state.get("overcharge", 0.0)) + charge_rate * dt
			if oc >= 100.0:
				stacks += 1
				state["overchargeStacks"] = stacks
				state["overcharge"] = 100.0 if stacks >= 5 else 0.0
			else:
				state["overcharge"] = oc

	# Auto-combat attacks
	var eff_as := get_effective_attack_speed()
	attack_timer += dt * eff_as
	var steps := 0
	while attack_timer >= 1.0 and steps < 6:
		attack_timer -= 1.0
		steps += 1
		perform_attack()

	_last_lore_scan += dt
	if _last_lore_scan >= 1.0:
		_last_lore_scan = 0.0
		check_memories()

	save_timer += dt
	if save_timer >= 1.5:
		save_timer = 0.0
		save_game()

	state_updated.emit()

func format_num(n: float) -> String:
	if n >= 1e12: return "%.2fT" % (n / 1e12)
	if n >= 1e9: return "%.2fB" % (n / 1e9)
	if n >= 1e6: return "%.2fM" % (n / 1e6)
	if n >= 1e4: return "%.1fK" % (n / 1e3)
	return str(int(floor(n)))

func get_region_name(st: int) -> String:
	if st < 10: return "Der Grabgletscher"
	if st < 20: return "Die Stadt ohne Namen"
	if st < 30: return "Die Kathedrale der Lüge"
	if st < 40: return "Der Thron jenseits der Zeit"
	if st < 50: return "Das Sternengrab von Nharak"
	if st < 60: return "Der Ewige Zeitriss"
	if st < 75: return "Die Zitadelle des falschen Lichts"
	return "Aureons Allerheiligstes"

func get_highest_stage() -> int:
	return maxi(1, maxi(int(state.get("stage", 1)), int(state.get("maxStageReached", 1))))

func get_ng_plus_mult() -> float:
	return pow(2.0, maxf(0.0, float(state.get("ngPlusCount", 0))))

func get_trans_dmg_mult() -> float:
	return 1.0 + float(state["transUpgrades"].get("dmg", 0)) * 0.50

func get_trans_gold_mult() -> float:
	return 1.0 + float(state["transUpgrades"].get("gold", 0)) * 0.50

func is_overcharged() -> bool:
	return int(state.get("overchargeActiveUntil", 0)) > int(Time.get_unix_time_from_system() * 1000.0)

func is_reiatsu_unleashed() -> bool:
	return int(state.get("reiatsuUnleashedUntil", 0)) > int(Time.get_unix_time_from_system() * 1000.0)

func is_broken_eye_active() -> bool:
	return int(state.get("brokenEyeBuffUntil", 0)) > int(Time.get_unix_time_from_system() * 1000.0)

func is_inner_harmony_active() -> bool:
	if not state.get("loungeEnabled", true) or not state.get("nsfwEnabled", false):
		return false
	return float(state["lounge"].get("hygiene", 50.0)) >= 65.0 and float(state["nsfw"].get("tension", 55.0)) <= 35.0

func get_relic_star(id: String) -> int:
	if not state["relics"].has(id):
		return 0
	return clampi(int(state["relicStars"].get(id, 1)), 1, 5)

func get_relic_bonus_mult(id: String) -> float:
	if not state["relics"].has(id):
		return 1.0
	for r in RELIC_DATA:
		if r["id"] == id:
			var scale := 1.0 + float(get_relic_star(id) - 1) * 0.25
			return 1.0 + (float(r["basePct"]) / 100.0) * scale
	return 1.0

func get_refinement_mult(up_id: String) -> float:
	return 1.0 + float(state["mirrorRefinements"].get(up_id, 0)) * 0.20

func get_raw_attack_speed() -> float:
	var base_as := float(state.get("attackSpeed", 0.8))
	base_as *= (1.0 + float(state["mirrorRefinements"].get("speed", 0)) * 0.08)
	base_as *= (1.0 + float(state["skills"].get("timefracture", 0)) * 0.08)
	base_as *= get_relic_bonus_mult("wings")
	if is_overcharged():
		base_as *= 2.2
	return base_as

func get_effective_attack_speed() -> float:
	return minf(6.0, get_raw_attack_speed())

func get_crit_chance() -> float:
	return minf(0.85, 0.05 + float(state["upgrades"].get("crit", 0)) * 0.03 * get_refinement_mult("crit"))

func get_crit_mult() -> float:
	var tw := int(state["constellations"].get("twilightBlade", 0))
	return 2.0 + float(state["upgrades"].get("penetration", 0)) * 0.25 * get_refinement_mult("penetration") + float(state["talents"].get("cataclysm", 0)) * 0.30 + float(tw) * 0.10

func get_damage_mult() -> float:
	var now_ms := int(Time.get_unix_time_from_system() * 1000.0)
	var m := get_ng_plus_mult() * get_trans_dmg_mult()
	m *= (1.0 + float(state["talents"].get("revenge", 0)) * 0.12)
	m *= (1.0 + float(state["talents"].get("overdrive", 0)) * 0.15)
	m *= (1.0 + float(state["skills"].get("storm", 0)) * 0.08)
	m *= (1.0 + float(state["skills"].get("nova", 0)) * 0.35)
	m *= get_relic_bonus_mult("spear") * get_relic_bonus_mult("mask") * get_relic_bonus_mult("throne")
	m *= (1.0 + float(state["constellations"].get("twilightBlade", 0)) * 0.18)
	m *= (1.0 + float(state.get("urgoddessWins", 0)) * 0.25)

	# District & Morality bonuses
	var dists: Array = state.get("conqueredDistricts", [])
	if dists.has("cathedral_row"):
		m *= 1.18
	var diff := int(state.get("mercyCount", 0)) - int(state.get("wrathCount", 0))
	if diff <= -2:
		m *= 1.15
	elif absi(diff) < 2 and (int(state.get("mercyCount", 0)) + int(state.get("wrathCount", 0))) > 0:
		m *= 1.10

	# Active Companion bonus
	var comp := str(state.get("activeCompanion", ""))
	if comp == "lysera" and calc_fear_value() >= 5e6:
		m *= 1.25
	elif comp == "seraphina" and calc_fear_value() >= 1e7:
		m *= 1.20

	var raw_as := get_raw_attack_speed()
	if raw_as > 6.0:
		m *= (1.0 + (raw_as - 6.0) * 0.35)
	if int(state.get("kills", 0)) >= 50:
		m *= 1.1
	if get_highest_stage() >= 40:
		m *= 1.25
	if int(state.get("echoes", 0)) >= 5:
		m *= 1.3
	if is_overcharged():
		var st_cnt := maxi(1, int(state.get("activeOverchargeStacks", 1)))
		m *= (2.2 + (st_cnt - 1) * 0.75)
	elif int(state.get("overchargeStacks", 0)) >= 5:
		m *= 2.5
	if is_reiatsu_unleashed():
		m *= 2.2
	elif state.get("reiatsuSuppressed", false) and float(state.get("reiatsuCompression", 0.0)) >= 100.0:
		m *= 1.35
	if state.get("loungeEnabled", true):
		var h := float(state["lounge"].get("hygiene", 50.0))
		m *= (1.12 if h >= 80.0 else (1.05 if h >= 50.0 else 1.0))
		var lb: Dictionary = state["lounge"].get("buff", {})
		if int(lb.get("until", 0)) > now_ms:
			m *= float(lb.get("dmgMult", 1.0))
	if state.get("nsfwEnabled", false):
		var t := float(state["nsfw"].get("tension", 55.0))
		m *= (1.15 if t <= 30.0 else (1.05 if t <= 65.0 else (0.92 if t >= 85.0 else 1.0)))
		var nb: Dictionary = state["nsfw"].get("buff", {})
		if int(nb.get("until", 0)) > now_ms:
			m *= float(nb.get("dmgMult", 1.0))
	if state.get("businessEnabled", true):
		m *= (1.0 + float(state["business"].get("dominance", 0)) * 0.08)
		var bb: Dictionary = state["business"].get("buff", {})
		if int(bb.get("until", 0)) > now_ms:
			m *= float(bb.get("dmgMult", 1.0))
	if is_inner_harmony_active():
		m *= 1.20
	return m

func get_dps() -> float:
	var base_hit := float(state.get("attack", 8.0)) * get_damage_mult() * (1.0 + float(state["upgrades"].get("power", 0)) * 0.14 * get_refinement_mult("power"))
	var cc := get_crit_chance()
	var avg_hit := base_hit * ((1.0 - cc) + cc * get_crit_mult())
	return avg_hit * get_effective_attack_speed()

func calc_enemy_max(st: int) -> float:
	var is_boss := (st % 10 == 0)
	var base_hp := 65.0 * pow(1.36, float(st - 1)) * (1.0 + float(st) * 0.18)
	return floor(base_hp * (5.2 if is_boss else 1.0))

func calc_stage_efficiency(st: int) -> Dictionary:
	var hp := calc_enemy_max(st)
	var dps := maxf(1.0, get_dps())
	var clear_sec := maxf(0.18, hp / dps)
	var now_ms := int(Time.get_unix_time_from_system() * 1000.0)
	var throne_lvl := int(state["constellations"].get("brokenThrone", 0))
	var res_mult := get_trans_gold_mult() * (1.0 + float(throne_lvl) * 0.22)
	if is_broken_eye_active():
		res_mult *= 2.0

	var gold_mult := res_mult * (1.0 + float(state["upgrades"].get("greed", 0)) * 0.18 * get_refinement_mult("greed"))
	gold_mult *= (1.0 + float(state["talents"].get("divinity", 0)) * 0.20 + float(state["talents"].get("overdrive", 0)) * 0.10)
	gold_mult *= get_relic_bonus_mult("crown") * get_relic_bonus_mult("chalice")
	if state.get("conqueredDistricts", []).has("harbor"):
		gold_mult *= 1.15
	if state.get("reiatsuSuppressed", false):
		gold_mult *= 1.45
	if state.get("businessEnabled", true):
		var bb: Dictionary = state["business"].get("buff", {})
		if int(bb.get("until", 0)) > now_ms:
			gold_mult *= float(bb.get("goldMult", 1.0))
	if is_inner_harmony_active():
		gold_mult *= 1.20

	var ess_mult := res_mult * (1.0 + float(state["upgrades"].get("essence", 0)) * 0.20 * get_refinement_mult("essence"))
	ess_mult *= (1.0 + float(state["talents"].get("divinity", 0)) * 0.20 + float(state["talents"].get("overdrive", 0)) * 0.10)
	ess_mult *= get_relic_bonus_mult("heart")
	if state.get("conqueredDistricts", []).has("foundry"):
		ess_mult *= 1.15
	if state.get("reiatsuSuppressed", false):
		ess_mult *= 1.45
	if is_inner_harmony_active():
		ess_mult *= 1.20

	var gold_kill := floor((5.0 + float(st) * 2.0) * pow(1.12, float(st - 1)) * gold_mult * (3.5 if st % 10 == 0 else 1.0))
	var ess_kill := floor((1.0 + floor(float(st) / 4.0)) * pow(1.08, float(st - 1)) * ess_mult * (3.0 if st % 10 == 0 else 1.0))
	return {
		"stage": st,
		"clearTimeSec": clear_sec,
		"goldPerKill": gold_kill,
		"essPerKill": ess_kill,
		"goldPerSec": gold_kill / clear_sec,
		"essPerSec": ess_kill / clear_sec,
	}

func find_optimal_farm_stage() -> Dictionary:
	var max_st := get_highest_stage()
	var best := calc_stage_efficiency(1)
	var best_score := -1.0
	for s in range(1, max_st + 1):
		var info := calc_stage_efficiency(s)
		var score := float(info["goldPerSec"]) + float(info["essPerSec"]) * 8.0
		if float(info["clearTimeSec"]) <= 3.5:
			score *= 1.25
		if score > best_score:
			best_score = score
			best = info
	return best

func perform_attack() -> void:
	var now_ms := int(Time.get_unix_time_from_system() * 1000.0)
	var base_dmg := float(state.get("attack", 8.0)) * get_damage_mult() * (1.0 + float(state["upgrades"].get("power", 0)) * 0.14 * get_refinement_mult("power"))
	var is_crit := randf() < get_crit_chance()
	var dmg := base_dmg * (get_crit_mult() if is_crit else 1.0)

	var chain_lvl := int(state["skills"].get("chain", 0))
	if chain_lvl > 0 and randf() < minf(0.85, float(chain_lvl) * 0.12):
		dmg *= (1.0 + float(chain_lvl) * 0.15)

	# Aureons Auge meter buildup while pushing
	if not state.get("holdStage", false) and not state.get("invasionActive", false):
		var eye_m := minf(100.0, float(state.get("aureonEyeMeter", 0.0)) + 2.2)
		state["aureonEyeMeter"] = eye_m
		if eye_m >= 100.0:
			state["aureonEyeMeter"] = 0.0
			state["invasionActive"] = true
			state["doppelgangerActive"] = true
			state["enemyMax"] = calc_enemy_max(int(state["stage"])) * 2.4
			state["enemyHp"] = state["enemyMax"]
			AudioManager.play_sfx("boss")
			combat_log_emitted.emit("👁 AUREONS AUGE (100%): Schatten-Vollstrecker erschienen! Besiege ihn für +10 Min. Gebrochenes Auge!", "gold")

	# Rare Instabile Entladung spawn (2s reaction window)
	if not _unstable_active and randf() < 0.015:
		_unstable_active = true
		_unstable_until_ms = now_ms + 2000
		unstable_event_changed.emit(true, 1.0)

	state["enemyHp"] = maxf(0.0, float(state["enemyHp"]) - dmg)
	var killed := float(state["enemyHp"]) <= 0.0
	enemy_hit_visual.emit(dmg, is_crit, killed)
	if killed:
		kill_enemy()

func absorb_unstable_discharge() -> void:
	if not _unstable_active:
		return
	_unstable_active = false
	unstable_event_changed.emit(false, 0.0)
	var stacks := int(state.get("overchargeStacks", 0))
	if stacks < 5:
		state["overchargeStacks"] = stacks + 1
	state["overcharge"] = 100.0
	var b_dmg := get_dps() * 4.5
	state["enemyHp"] = maxf(0.0, float(state["enemyHp"]) - b_dmg)
	AudioManager.play_sfx("overcharge")
	toast_emitted.emit("⚡ Instabile Entladung absorbiert (+1 Stapel & Bonusschaden)!")
	if float(state["enemyHp"]) <= 0.0:
		kill_enemy()
	state_updated.emit()

func kill_enemy() -> void:
	var st := int(state.get("stage", 1))
	var info := calc_stage_efficiency(st)
	var now_ms := int(Time.get_unix_time_from_system() * 1000.0)
	state["gold"] = float(state["gold"]) + float(info["goldPerKill"])
	state["essence"] = float(state["essence"]) + float(info["essPerKill"])
	state["kills"] = int(state.get("kills", 0)) + 1

	if state.get("invasionActive", false):
		var was_doppel := bool(state.get("doppelgangerActive", false))
		state["invasionActive"] = false
		state["doppelgangerActive"] = false
		state["bossKills"] = int(state.get("bossKills", 0)) + 1
		state["brokenEyeBuffUntil"] = now_ms + 600000
		if was_doppel:
			state["mirrorShards"] = int(state.get("mirrorShards", 0)) + 1
			state["echoes"] = int(state.get("echoes", 0)) + 1
			combat_log_emitted.emit("👁 AUGE GEBROCHEN! +1 Spiegelscherbe, +1 Echo & 10 Min. +100% Ressourcen!", "gold")
	elif st % 10 == 0:
		state["bossKills"] = int(state.get("bossKills", 0)) + 1
		if not state.get("holdStage", false) and st >= 30 and randf() < 0.35:
			state["mirrorShards"] = int(state.get("mirrorShards", 0)) + 1
			toast_emitted.emit("🪞 Koloss-Beute (St. %d): +1 Spiegelscherbe!" % st)
		for r in RELIC_DATA:
			if st >= int(r["unlock"]) and not state["relics"].has(r["id"]):
				state["relics"].append(r["id"])
				state["relicStars"][r["id"]] = 1
				AudioManager.play_sfx("boss")
				combat_log_emitted.emit("◇ RELIKT ENTDECKT: %s!" % r["name"], "gold")
				toast_emitted.emit("◇ Neues Relikt: %s!" % r["name"])

	if not state.get("holdStage", false):
		state["stage"] = st + 1
		state["maxStageReached"] = maxi(get_highest_stage(), st + 1)

	state["enemyMax"] = calc_enemy_max(int(state["stage"]))
	state["enemyHp"] = state["enemyMax"]

func trigger_divine_overcharge() -> void:
	var stacks := int(state.get("overchargeStacks", 0))
	if stacks < 1:
		toast_emitted.emit("Noch keine Stapelung der Göttlichen Entladung bereit!")
		return
	var now_ms := int(Time.get_unix_time_from_system() * 1000.0)
	state["activeOverchargeStacks"] = stacks
	state["overchargeStacks"] = 0
	state["overcharge"] = 0.0
	state["overchargeActiveUntil"] = now_ms + (10000 + (stacks - 1) * 2000)
	var wrath_lvl := int(state["skills"].get("wrath", 0))
	var burst_dmg := get_dps() * (3.5 + float(stacks) * 1.8) * (1.0 + float(wrath_lvl) * 4.0)
	state["enemyHp"] = maxf(0.0, float(state["enemyHp"]) - burst_dmg)
	AudioManager.play_sfx("overcharge")
	combat_log_emitted.emit("⚡ GÖTTLICHE ENTLADUNG (%dx)! %s Blitzschaden!" % [stacks, format_num(burst_dmg)], "gold")
	if float(state["enemyHp"]) <= 0.0:
		kill_enemy()
	state_updated.emit()

func toggle_reiatsu_suppression() -> void:
	var now_ms := int(Time.get_unix_time_from_system() * 1000.0)
	if not state.get("reiatsuSuppressed", false):
		state["reiatsuSuppressed"] = true
		AudioManager.play_sfx("tap")
		toast_emitted.emit("⚡ Siegel geschlossen: +45 % Gold & Essenz · Druck komprimiert!")
	else:
		var comp := float(state.get("reiatsuCompression", 0.0))
		state["reiatsuSuppressed"] = false
		if comp >= 35.0:
			var dur_ms := int(clampf(comp / 100.0, 0.35, 1.0) * 15000.0)
			state["reiatsuUnleashedUntil"] = now_ms + dur_ms
			state["reiatsuCompression"] = 0.0
			AudioManager.play_sfx("boss")
			combat_log_emitted.emit("⚡ SIEGEL GEBROCHEN! +120 % Schaden für %d Sek.!" % int(dur_ms / 1000), "gold")
			toast_emitted.emit("⚡ Siegel gebrochen (+120 % DMG)!")
		else:
			state["reiatsuCompression"] = 0.0
			toast_emitted.emit("⚡ Siegel geöffnet")
	state_updated.emit()

func calc_fear_value() -> float:
	var hs := float(get_highest_stage())
	var dps := maxf(1.0, get_dps())
	return floor(10.0 + pow(hs, 2.35) * 42.0 + pow(dps, 0.62) * 15.0 + float(state["relics"].size()) * 25000.0 + float(state.get("bossKills", 0)) * 1200.0)

func get_fear_rank(fear: float) -> String:
	if fear >= 1e9: return "Albtraum der Ewigkeit"
	if fear >= 1e8: return "Götterschlächterin"
	if fear >= 1e7: return "Schrecken des Himmels"
	if fear >= 1e6: return "Erwachte Sturmgöttin"
	if fear >= 5e4: return "Flüstern in den Tempeln"
	return "Unbekannte Sterbliche"

func get_upgrade_bulk_info(u: Dictionary) -> Dictionary:
	var mult := str(state.get("buyMult", "1"))
	var cur := int(state["upgrades"].get(u["id"], 0))
	var target := 10 if mult == "10" else (25 if mult == "25" else (250 if mult == "max" else 1))
	var count := 0
	var total := 0.0
	for i in range(target):
		var step := floor(float(u["base"]) * pow(float(u["growth"]), float(cur + i)))
		if mult == "max":
			if float(state["gold"]) >= total + step:
				total += step
				count += 1
			else:
				break
		else:
			total += step
			count += 1
	if mult == "max" and count == 0:
		count = 1
		total = floor(float(u["base"]) * pow(float(u["growth"]), float(cur)))
	return {"count": count, "totalCost": total}

func buy_upgrade(up_id: String) -> void:
	for u in UPGRADE_DATA:
		if u["id"] == up_id:
			var info := get_upgrade_bulk_info(u)
			var cost := float(info["totalCost"])
			var cnt := int(info["count"])
			if float(state["gold"]) < cost:
				toast_emitted.emit("Nicht genug Gold!")
				return
			state["gold"] = float(state["gold"]) - cost
			state["upgrades"][up_id] = int(state["upgrades"].get(up_id, 0)) + cnt
			if up_id == "power":
				state["attack"] = float(state["attack"]) + 5.0 * float(cnt)
			elif up_id == "speed":
				state["attackSpeed"] = snappedf(float(state["attackSpeed"]) + 0.12 * float(cnt), 0.01)
			AudioManager.play_sfx("upgrade")
			state_updated.emit()
			save_game()
			return

func refine_upgrade_with_shard(up_id: String) -> void:
	var cur := int(state["mirrorRefinements"].get(up_id, 0))
	if cur >= 10:
		return
	var cost := 1 + int(cur / 3)
	if int(state.get("mirrorShards", 0)) < cost:
		toast_emitted.emit("🪞 Nicht genug Spiegelscherben (%d benötigt)" % cost)
		return
	state["mirrorShards"] = int(state["mirrorShards"]) - cost
	state["mirrorRefinements"][up_id] = cur + 1
	AudioManager.play_sfx("upgrade")
	toast_emitted.emit("🪞 Upgrade veredelt (✦%d/10)!" % (cur + 1))
	state_updated.emit()
	save_game()

func get_skill_bulk_info(s: Dictionary) -> Dictionary:
	var mult := str(state.get("buyMult", "1"))
	var cur := int(state["skills"].get(s["id"], 0))
	var target := 10 if mult == "10" else (25 if mult == "25" else (250 if mult == "max" else 1))
	var count := 0
	var total := 0.0
	for i in range(target):
		var step := floor(float(s["cost"]) * pow(1.65, float(cur + i)))
		if mult == "max":
			if float(state["essence"]) >= total + step:
				total += step
				count += 1
			else:
				break
		else:
			total += step
			count += 1
	if mult == "max" and count == 0:
		count = 1
		total = floor(float(s["cost"]) * pow(1.65, float(cur)))
	return {"count": count, "totalCost": total}

func buy_skill(sk_id: String) -> void:
	for s in SKILL_DATA:
		if s["id"] == sk_id:
			var info := get_skill_bulk_info(s)
			var cost := float(info["totalCost"])
			var cnt := int(info["count"])
			if float(state["essence"]) < cost:
				toast_emitted.emit("Nicht genug Blitzessenz!")
				return
			state["essence"] = float(state["essence"]) - cost
			state["skills"][sk_id] = int(state["skills"].get(sk_id, 0)) + cnt
			AudioManager.play_sfx("upgrade")
			state_updated.emit()
			save_game()
			return

func awaken_relic(rel_id: String) -> void:
	if not state["relics"].has(rel_id):
		return
	var star := get_relic_star(rel_id)
	if star >= 5:
		return
	for r in RELIC_DATA:
		if r["id"] == rel_id:
			if star <= 2:
				var cost := floor(float(r["baseEssCost"]) * (1.0 if star == 1 else 2.6))
				if float(state["essence"]) < cost:
					toast_emitted.emit("Nicht genug Blitzessenz!")
					return
				state["essence"] = float(state["essence"]) - cost
			else:
				var ecost := int(r["baseEchoCost"]) * (1 if star == 3 else 2)
				if int(state["echoes"]) < ecost:
					toast_emitted.emit("Nicht genug Ewigkeitsechos!")
					return
				state["echoes"] = int(state["echoes"]) - ecost
			state["relicStars"][rel_id] = star + 1
			AudioManager.play_sfx("upgrade")
			toast_emitted.emit("★ %s auf Stufe ★%d/5 erweckt!" % [r["name"], star + 1])
			state_updated.emit()
			save_game()
			return

func buy_talent(tal_id: String) -> void:
	for t in TALENT_DATA:
		if t["id"] == tal_id:
			var cur := int(state["talents"].get(tal_id, 0))
			if cur >= int(t["max"]):
				return
			var cost := int(floor(float(t["base"]) * pow(1.75, float(cur))))
			if int(state["echoes"]) < cost:
				toast_emitted.emit("Nicht genug Ewigkeitsechos!")
				return
			state["echoes"] = int(state["echoes"]) - cost
			state["talents"][tal_id] = cur + 1
			AudioManager.play_sfx("upgrade")
			state_updated.emit()
			save_game()
			return

func upgrade_constellation(const_id: String) -> void:
	for c in CONSTELLATIONS_DATA:
		if c["id"] == const_id:
			var cur := int(state["constellations"].get(const_id, 0))
			if cur >= int(c["max"]):
				return
			var cost := int(c["cost"]) + cur * 2
			if int(state["echoes"]) < cost:
				toast_emitted.emit("Nicht genug Ewigkeitsechos (%d benötigt)!" % cost)
				return
			state["echoes"] = int(state["echoes"]) - cost
			state["constellations"][const_id] = cur + 1
			AudioManager.play_sfx("upgrade")
			toast_emitted.emit("✦ %s auf ★%d/5 gestärkt!" % [c["name"], cur + 1])
			state_updated.emit()
			save_game()
			return

func buy_trans_upgrade(key: String) -> void:
	var cur := int(state["transUpgrades"].get(key, 0))
	if key == "ap" and cur >= 4:
		return
	var cost := 1 + cur
	if int(state.get("transcendencePts", 0)) < cost:
		toast_emitted.emit("Nicht genug Transzendenz-Punkte (%d TP benötigt)!" % cost)
		return
	state["transcendencePts"] = int(state.get("transcendencePts", 0)) - cost
	state["transUpgrades"][key] = cur + 1
	AudioManager.play_sfx("upgrade")
	toast_emitted.emit("✨ Transzendenz-Upgrade gestärkt!")
	state_updated.emit()
	save_game()

func fight_urgoddess_trial() -> void:
	if get_highest_stage() < 60:
		toast_emitted.emit("Erreiche mindestens Gebiet 60 für die Urgöttin-Prüfung!")
		return
	state["urgoddessWins"] = int(state.get("urgoddessWins", 0)) + 1
	state["transcendencePts"] = int(state.get("transcendencePts", 0)) + 2
	state["echoes"] = int(state.get("echoes", 0)) + 3
	AudioManager.play_sfx("boss")
	combat_log_emitted.emit("👑 URGÖTTIN-PRÜFUNG BESTANDEN! +2 TP, +3 Echos & +25 % dauerhafter Schaden!", "gold")
	toast_emitted.emit("👑 Urgöttin-Prüfung bestanden (+2 TP & +3 Echos)!")
	state_updated.emit()
	save_game()

func calc_prestige_gain() -> int:
	var hs := get_highest_stage()
	if hs < 10:
		return 0
	var base_gain := floor(pow(float(hs) / 10.0, 1.85) * 2.0)
	base_gain *= (1.0 + float(state["talents"].get("truth", 0)) * 0.10)
	base_gain *= get_relic_bonus_mult("mirror")
	return maxi(1, int(base_gain))

func do_prestige() -> bool:
	var hs := get_highest_stage()
	var gain := calc_prestige_gain()
	var is_god_era := hs >= 150
	if gain < 1 and not is_god_era:
		toast_emitted.emit("Erreiche mindestens Gebiet 10 für einen Zeitalterzyklus!")
		return false
	state["echoes"] = int(state["echoes"]) + gain
	state["reincarnations"] = int(state.get("reincarnations", 0)) + 1
	state["claimedWishes"] = []
	if is_god_era:
		state["ngPlusCount"] = int(state.get("ngPlusCount", 0)) + 1
		state["transcendencePts"] = int(state.get("transcendencePts", 0)) + 3
	var start_st := 1 + int(state["transUpgrades"].get("startStage", 0)) * 5
	state["gold"] = 0.0
	state["essence"] = 0.0
	state["stage"] = start_st
	state["maxStageReached"] = start_st
	state["holdStage"] = false
	state["kills"] = 0
	state["bossKills"] = 0
	state["upgrades"] = {"power": 0, "speed": 0, "crit": 0, "essence": 0, "greed": 0, "penetration": 0}
	state["skills"] = {"chain": 0, "storm": 0, "wrath": 0, "nova": 0, "timefracture": 0}
	var heart_lvl := int(state["constellations"].get("primalHeart", 0))
	var start_stacks := mini(5, 1 + heart_lvl) if heart_lvl > 0 else 0
	state["overchargeStacks"] = start_stacks
	state["overcharge"] = 100.0 if start_stacks >= 5 else 0.0
	state["activeOverchargeStacks"] = 0
	state["overchargeActiveUntil"] = 0
	state["attack"] = 8.0 * get_ng_plus_mult()
	state["attackSpeed"] = 0.8
	state["enemyMax"] = calc_enemy_max(start_st)
	state["enemyHp"] = state["enemyMax"]
	AudioManager.play_sfx("boss")
	if is_god_era:
		toast_emitted.emit("👑 Zeitalterzyklus (Götter-Ära %d): +%d Echos & %dx Basis!" % [state["ngPlusCount"], gain, int(get_ng_plus_mult())])
	else:
		toast_emitted.emit("✧ Zeitalterzyklus #%d: +%d Ewigkeitsechos!" % [state["reincarnations"], gain])
	state_updated.emit()
	save_game()
	return true

func spend_ap() -> bool:
	var ap: Dictionary = state["actionPoints"]
	var v := int(ap.get("val", 4))
	if v <= 0:
		return false
	ap["val"] = v - 1
	if v == int(ap.get("max", 4)):
		ap["lastRegenAt"] = int(Time.get_unix_time_from_system() * 1000.0)
	return true

func trigger_lounge_activity(act_id: String) -> String:
	for a in LOUNGE_ACTIVITIES:
		if a["id"] == act_id:
			if not spend_ap():
				toast_emitted.emit("⏳ Keine Aktionspunkte (0/4 AP) · Vorschau geladen")
				return str(a["pool"])
			var now_ms := int(Time.get_unix_time_from_system() * 1000.0)
			state["lounge"]["hygiene"] = minf(100.0, float(state["lounge"].get("hygiene", 50.0)) + float(a["hygiene"]))
			state["lounge"]["dailyActions"] = int(state["lounge"].get("dailyActions", 0)) + 1
			if act_id == "tea":
				var best := find_optimal_farm_stage()
				state["gold"] = float(state["gold"]) + maxf(120.0, float(best["goldPerSec"]) * 2100.0)
				state["overcharge"] = minf(100.0, float(state["overcharge"]) + 15.0)
			elif act_id == "sleep":
				var ap: Dictionary = state["actionPoints"]
				ap["val"] = mini(int(ap["max"]), int(ap["val"]) + 2)
			state["lounge"]["buff"] = {"label": "%s %s" % [a["icon"], a["name"]], "dmgMult": a["dmg"], "essMult": a["ess"], "ocMult": a["oc"], "until": now_ms + 600000}
			AudioManager.play_sfx("upgrade")
			toast_emitted.emit("%s %s abgeschlossen!" % [a["icon"], a["name"]])
			state_updated.emit()
			save_game()
			return str(a["pool"])
	return "casual"

func trigger_gemach_activity(act_id: String) -> String:
	for a in GEMACH_ACTIVITIES:
		if a["id"] == act_id:
			if not spend_ap():
				toast_emitted.emit("⏳ Keine Aktionspunkte (0/4 AP) · Vorschau geladen")
				return str(a["pool"])
			var now_ms := int(Time.get_unix_time_from_system() * 1000.0)
			state["nsfw"]["tension"] = maxf(5.0, float(state["nsfw"].get("tension", 55.0)) - float(a["drop"]))
			state["nsfw"]["totalActions"] = int(state["nsfw"].get("totalActions", 0)) + 1
			state["nsfw"]["buff"] = {"label": "%s %s" % [a["icon"], a["name"]], "dmgMult": a["dmg"], "essMult": a["ess"], "ocMult": a["oc"], "until": now_ms + 600000}
			AudioManager.play_sfx("upgrade")
			toast_emitted.emit("%s %s abgeschlossen!" % [a["icon"], a["name"]])
			state_updated.emit()
			save_game()
			return str(a["pool"])
	return "private"

func check_wish_condition(wish_id: String) -> bool:
	var h := float(state["lounge"].get("hygiene", 50.0))
	var acts := int(state["lounge"].get("dailyActions", 0))
	match wish_id:
		"wish_tea": return h >= 75.0 and acts >= 1
		"wish_bath": return h >= 90.0 and acts >= 2
		"wish_boss": return int(state.get("bossKills", 0)) >= 3
		"wish_harmony": return is_inner_harmony_active() and acts >= 1
	return false

func claim_wish(wish_id: String) -> void:
	if state["claimedWishes"].has(wish_id) or not check_wish_condition(wish_id):
		toast_emitted.emit("Voraussetzung noch nicht erfüllt!")
		return
	state["claimedWishes"].append(wish_id)
	match wish_id:
		"wish_tea":
			state["actionPoints"]["val"] = mini(int(state["actionPoints"]["max"]), int(state["actionPoints"]["val"]) + 1)
			state["gold"] = float(state["gold"]) + maxf(200.0, float(find_optimal_farm_stage()["goldPerSec"]) * 150.0)
		"wish_bath":
			state["gold"] = float(state["gold"]) + maxf(250.0, float(find_optimal_farm_stage()["goldPerSec"]) * 120.0)
		"wish_boss":
			state["mirrorShards"] = int(state.get("mirrorShards", 0)) + 1
		"wish_harmony":
			state["echoes"] = int(state.get("echoes", 0)) + 2
	AudioManager.play_sfx("upgrade")
	toast_emitted.emit("💫 Wunsch eingesammelt!")
	state_updated.emit()
	save_game()

func get_biz_global_mult() -> float:
	var club := 1.0 + float(state["business"].get("nightclub", 0)) * 0.25
	var dom := 1.0 + float(state["business"].get("dominance", 0)) * 0.30
	var st_scale := 1.0 + maxf(0.0, float(get_highest_stage() - 1)) * 0.12
	var mono := 1.5 if int(state["conqueredDistricts"].size()) >= 4 else 1.0
	return club * dom * st_scale * mono

func get_total_biz_income_per_sec() -> Dictionary:
	if not state.get("businessEnabled", true):
		return {"goldPerSec": 0.0, "essPerSec": 0.0}
	var est := float(state["business"].get("estates", 0))
	var car := float(state["business"].get("cartel", 0))
	var gm := get_biz_global_mult()
	var g := (est * 18.0 * pow(1.08, maxf(0.0, est - 1.0)) + car * 35.0 * pow(1.09, maxf(0.0, car - 1.0))) * gm
	var e := (car * 2.2 * pow(1.07, maxf(0.0, car - 1.0))) * gm
	return {"goldPerSec": g, "essPerSec": e}

func buy_business_unit(unit_id: String) -> String:
	for u in BUSINESS_UNITS:
		if u["id"] == unit_id:
			var lvl := int(state["business"].get(unit_id, 0))
			var cost := floor(float(u["baseCost"]) * pow(float(u["growth"]), float(lvl)))
			if u["costType"] == "essence":
				if float(state["essence"]) < cost:
					toast_emitted.emit("Nicht genug Blitzessenz!")
					return str(u["pool"])
				state["essence"] = float(state["essence"]) - cost
			else:
				if float(state["gold"]) < cost:
					toast_emitted.emit("Nicht genug Gold!")
					return str(u["pool"])
				state["gold"] = float(state["gold"]) - cost
			state["business"][unit_id] = lvl + 1
			AudioManager.play_sfx("upgrade")
			toast_emitted.emit("%s %s auf Stufe %d ausgebaut!" % [u["icon"], u["name"], lvl + 1])
			state_updated.emit()
			save_game()
			return str(u["pool"])
	return "suit"

func conquer_district(dist_id: String) -> void:
	if state["conqueredDistricts"].has(dist_id):
		return
	for d in DISTRICTS_DATA:
		if d["id"] == dist_id:
			var cost := float(d["cost"])
			if float(state["gold"]) < cost:
				toast_emitted.emit("Nicht genug Gold für diesen Bezirk!")
				return
			state["gold"] = float(state["gold"]) - cost
			state["conqueredDistricts"].append(dist_id)
			AudioManager.play_sfx("boss")
			toast_emitted.emit("🏙 Bezirk erobert: %s!" % d["name"])
			state_updated.emit()
			save_game()
			return

func check_memories() -> void:
	var hs := get_highest_stage()
	for m in MEMORIES_DATA:
		if hs >= int(m["stage"]) and not state["memories"].has(m["title"]):
			state["memories"].append(m["title"])
			combat_log_emitted.emit("☽ ERINNERUNG ERWACHT: %s" % m["title"], "cyan")

func enable_auto_smart_farm_for_offline() -> void:
	state["maxStageReached"] = get_highest_stage()
	state["holdStage"] = true
	var best := find_optimal_farm_stage()
	if int(state["stage"]) != int(best["stage"]):
		state["stage"] = int(best["stage"])
		state["enemyMax"] = calc_enemy_max(int(state["stage"]))
		state["enemyHp"] = state["enemyMax"]

func calculate_offline_earnings(elapsed_sec: float) -> Dictionary:
	var total_sec := maxf(0.0, elapsed_sec)
	var base_sec := minf(8.0 * 3600.0, total_sec)
	var ext_sec := maxf(0.0, total_sec - 8.0 * 3600.0)
	var farm := find_optimal_farm_stage()
	var mem_mult := (1.0 + float(state["talents"].get("memory", 0)) * 0.15) * get_relic_bonus_mult("crown")
	var rate := 0.65 * mem_mult
	var g := floor((base_sec + ext_sec * 0.20) * float(farm["goldPerSec"]) * rate)
	var e := floor((base_sec + ext_sec * 0.20) * float(farm["essPerSec"]) * rate)
	return {"totalSec": total_sec, "gold": g, "essence": e, "farmStage": int(farm["stage"])}

func save_game() -> void:
	state["lastTime"] = int(Time.get_unix_time_from_system() * 1000.0)
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(state, "	"))
		f.close()

func export_save_json() -> String:
	var copy := state.duplicate(true)
	copy["game"] = "THUNDERBORN"
	copy["version"] = "0.8.0"
	return JSON.stringify(copy, "	")

func import_save_json(raw: String) -> bool:
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("stage") or not parsed.has("gold"):
		return false
	parsed.erase("game")
	parsed.erase("exportedAt")
	for k in parsed.keys():
		state[k] = parsed[k]
	state["lastTime"] = int(Time.get_unix_time_from_system() * 1000.0)
	state["enemyMax"] = calc_enemy_max(int(state.get("stage", 1)))
	state["enemyHp"] = state["enemyMax"]
	save_game()
	state_updated.emit()
	return true

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var raw := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var prev_time := int(parsed.get("lastTime", int(Time.get_unix_time_from_system() * 1000.0)))
	for k in parsed.keys():
		state[k] = parsed[k]
	var now_ms := int(Time.get_unix_time_from_system() * 1000.0)
	var elapsed_sec := maxf(0.0, float(now_ms - prev_time) / 1000.0)
	if elapsed_sec >= 5.0:
		enable_auto_smart_farm_for_offline()
		var rep := calculate_offline_earnings(elapsed_sec)
		state["gold"] = float(state["gold"]) + float(rep["gold"])
		state["essence"] = float(state["essence"]) + float(rep["essence"])
		if elapsed_sec >= 15.0:
			offline_reward_ready.emit(rep)
	state["enemyMax"] = calc_enemy_max(int(state.get("stage", 1)))
	state["enemyHp"] = state["enemyMax"]
