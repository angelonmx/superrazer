class_name CatalogGen
extends RefCounted
## Builds the bulk content (extra cars, stages and challenges) from compact tables, so Catalog
## stays readable. Everything is deterministic: same ids and numbers on every run.

const CAR_NAMES: Array[String] = [
	"Pebble", "Gecko", "Otter", "Badger", "Hornet", "Mantis", "Ember", "Quartz", "Cedar", "Maple",
	"Onyx", "Jade", "Topaz", "Coral", "Indigo", "Saffron", "Cobalt", "Amber", "Ivory", "Slate",
	"Tempest", "Monsoon", "Avalanche", "Cyclone", "Typhoon", "Mirage", "Umbra", "Nova", "Pulsar", "Quasar", "Zenith",
	"Arrow", "Bolt", "Flash", "Blaze", "Frost", "Orbit", "Astro", "Lunar", "Solar", "Cosmo",
	"Rocket", "Meteor", "Falcon", "Condor", "Sparrow", "Heron", "Drift", "Glide", "Soar", "Dash",
	"Spark", "Volt", "Neon", "Pixel", "Echo", "Summit", "Crest", "Canyon", "Breeze", "Zephyr",
]
const BASES: Array[String] = ["hatchback", "pickup", "supercar", "monster", "motorcycle", "spacecar", "aeroplane", "bus", "tractor", "dragster"]
const BASE_LABEL := {"hatchback": "Hatch", "pickup": "Pickup", "supercar": "GT", "monster": "Truck", "motorcycle": "Bike",
	"spacecar": "Star", "aeroplane": "Plane", "bus": "Bus", "tractor": "Tractor", "dragster": "Drag"}
const BASE_BLURB := {
	"hatchback": "A tuned compact. Light and quick.",
	"pickup": "A tough pickup with grip on rough ground.",
	"supercar": "A fast low car. Smooth roads suit it best.",
	"monster": "A big-wheeled truck that rolls over anything.",
	"motorcycle": "A light motorbike. Quick steering, easy to flip.",
	"spacecar": "An electric space car. All-wheel drive and a soft, floaty ride.",
	"aeroplane": "A small plane. It glides: a fast jump carries far.",
	"bus": "A big steady bus. Slow, patient and hard to flip.",
	"tractor": "A farm tractor. Huge pulling power at low speed.",
	"dragster": "A drag racing rail. Violent speed on flat ground.",
}
## The 15 ways to pick four of the six recorded engine loops.
const ENGINE_SETS := ["s0", "s1", "s2", "s3", "s4", "s5", "s6", "s7", "s8", "s9", "s10", "s11", "s12", "s13", "s14"]

const STAGE_NAMES: Array[String] = [
	"Pine Ridge", "Birch Valley", "Fern Hollow", "Clover Fields", "Misty Downs", "Oak Crest", "Willow Run", "Highland Pass", "Thistle Moor", "Maple Bluff",
	"Cedar Heights", "Foxglove Way", "Sunny Slopes", "Bramble Hill", "Echo Valley", "Windy Knoll", "Moss Road", "Hawk Peak", "Silver Creek", "Rolling Acres",
	"Scorpion Flats", "Mesa Run", "Sand Sea", "Dust Bowl", "Oasis Road", "Red Cliffs", "Cactus Pass", "Sun Baked Ridge", "Camel Trail", "Dry Riverbed",
	"Frost Hollow", "Polar Pass", "Snowdrift Run", "Icicle Alley", "White Out", "Aurora Road", "Blue Ice Bay", "Penguin Point", "Frozen Lake", "Snowcap Ridge",
	"Lunar Plains", "Crater Alley", "Dust Sea", "Star Pass", "Comet Trail", "Moonbase Road", "Gravity Well", "Orbit Ridge", "Asteroid Run", "Eclipse Valley",
	"Ash Fields", "Magma Run", "Cinder Pass", "Smoke Hill",
]
const FAMILY := ["meadow", "meadow", "meadow", "meadow", "meadow", "meadow", "meadow", "meadow", "meadow", "meadow",
	"meadow", "meadow", "meadow", "meadow", "meadow", "meadow", "meadow", "meadow", "meadow", "meadow",
	"desert", "desert", "desert", "desert", "desert", "desert", "desert", "desert", "desert", "desert",
	"arctic", "arctic", "arctic", "arctic", "arctic", "arctic", "arctic", "arctic", "arctic", "arctic",
	"moon", "moon", "moon", "moon", "moon", "moon", "moon", "moon", "moon", "moon",
	"desert", "desert", "desert", "desert"]


## Returns {"vehicles": {}, "order": [], "pitch": {}, "set": {}} for the generated cars.
static func cars() -> Dictionary:
	var vehicles := {}
	var order: Array[String] = []
	var pitch := {}
	var sets := {}
	for i in CAR_NAMES.size():
		var id := "gen_%d" % i
		var base := BASES[i % BASES.size()]
		var t := float(i) / float(CAR_NAMES.size() - 1)
		var name := "%s %s" % [CAR_NAMES[i], BASE_LABEL[base]]
		# No level cap: cars reach level 200 and the most expensive cost over 10 million coins.
		var price := int(roundf(1500.0 * pow(9000.0, t) / 100.0)) * 100
		var level := 2 + int(t * 198.0)
		var info := {
			"name": name, "price": price, "upgrade_base": int(roundf(120.0 * pow(40.0, t) / 10.0)) * 10, "base": base,
			"hue": float((i * 37) % 360), "min_level": level,
			"blurb": BASE_BLURB[base],
			"stats": {"speed": clampi(2 + int(t * 3.4), 1, 5), "grip": clampi(2 + int((1.0 - absf(t - 0.5)) * 3.0), 1, 5), "stability": clampi(2 + int(t * 2.0) + (1 if base == "monster" or base == "bus" else 0), 1, 5)},
			"tune": {"torque": snappedf(1.1 + 0.7 * t, 0.01), "spin": snappedf(1.05 + 0.2 * t, 0.01), "grip": snappedf(0.1 + 0.4 * t, 0.01)},
		}
		if i % 2 == 1 or t > 0.6:
			info["gearbox"] = "auto"
		vehicles[id] = info
		order.append(id)
		pitch[id] = snappedf(0.7 + float((i * 7) % 31) / 31.0 * 0.75, 0.01)
		if base == "spacecar":
			sets[id] = "ev%d" % (i % 3)
			pitch[id] = snappedf(0.65 + float((i * 11) % 27) / 27.0 * 0.7, 0.01)
		elif base == "motorcycle":
			sets[id] = ENGINE_SETS[(i * 4 + i / 15) % ENGINE_SETS.size()]
			pitch[id] = snappedf(1.2 + float((i * 13) % 19) / 19.0 * 0.3, 0.01)
		elif base == "aeroplane":
			sets[id] = ENGINE_SETS[(i * 3 + 5) % ENGINE_SETS.size()]
			pitch[id] = snappedf(1.55 + float((i * 7) % 29) / 29.0 * 0.35, 0.01)
		else:
			sets[id] = ENGINE_SETS[(i * 4 + i / 15) % ENGINE_SETS.size()]
	return {"vehicles": vehicles, "order": order, "pitch": pitch, "set": sets}


## Returns {"stages": {}, "order": []}.
static func stages() -> Dictionary:
	var stages := {}
	var order: Array[String] = []
	for i in STAGE_NAMES.size():
		var id := "gs_%d" % i
		var family: String = FAMILY[i]
		var t := float(i) / float(STAGE_NAMES.size() - 1)
		var seed_value := 1000 + i * 137
		var shape := {}
		var over := {"terrain_seed": seed_value, "ramp_floor": snappedf(0.6 + 0.3 * t, 0.01), "ramp_dist": 6000.0 - 2000.0 * t}
		var gravity := 800.0 + 120.0 * t
		var friction := 1.0
		var blurb := ""
		match family:
			"meadow":
				over["noise_frequency"] = snappedf(0.0011 + 0.0015 * t + 0.0004 * float(i % 4), 0.0001)
				shape["amp"] = snappedf(0.9 + 0.3 * t + 0.05 * float(i % 3), 0.01)
				friction = 1.0 - 0.1 * float(i % 3)
				blurb = "Green hills that get steeper and shorter as you go."
			"desert":
				shape = {"wavelength": 1700.0 + float((i * 211) % 1500), "crest": 380.0 + float((i * 53) % 220), "roll": 85.0 + float((i * 17) % 50)}
				friction = 0.85 - 0.05 * float(i % 3)
				blurb = "Dunes and dry rock. Big jumps and little fuel."
			"arctic":
				shape = {"flat_scale": snappedf(0.7 - 0.45 * float(i % 5) / 4.0, 0.01), "mask_frequency": snappedf(0.0007 + 0.0002 * float(i % 3), 0.0001), "amp": snappedf(1.0 + 0.2 * float(i % 4) / 3.0, 0.01)}
				friction = 0.45 - 0.04 * float(i % 4)
				blurb = "Slippery snow and ice. Gentle grip and long slides."
			"moon":
				shape = {"cell": 1900.0 + float((i * 131) % 1400), "crater_chance": snappedf(0.55 + 0.35 * float(i % 4) / 3.0, 0.01), "ramp_chance": snappedf(0.7 + 0.3 * float(i % 3) / 2.0, 0.01)}
				gravity = 300.0 + 40.0 * float(i % 4)
				friction = 0.9
				blurb = "Low gravity, craters and ramps. Huge jumps."
		if i >= 50:
			gravity = 880.0 + 20.0 * float(i - 50)
			friction = 0.75
			blurb = "Hot volcanic rock. Heavy gravity and sharp climbs."
		over["shape_params"] = shape
		stages[id] = {
			"name": STAGE_NAMES[i], "price": int(roundf(900.0 * pow(60.0, t) / 100.0)) * 100, "gravity": gravity, "friction": friction,
			"base": family, "hue": float((i * 29) % 360) - 180.0 if (i * 29) % 360 != 180 else 20.0, "over": over, "blurb": blurb,
		}
		order.append(id)
	return {"stages": stages, "order": order}


## One distance challenge for every third generated stage, a car for a few of them.
static func challenges(stage_data: Dictionary) -> Dictionary:
	var out := {}
	var order: Array[String] = []
	var k := 0
	for i in range(2, STAGE_NAMES.size(), 3):
		var id := "gc_%d" % i
		var stage_id := "gs_%d" % i
		var meters := 1200 + 100 * (i / 3) * 2
		out[id] = {
			"name": "%s run" % STAGE_NAMES[i], "text": "Drive %d meters on %s." % [meters, STAGE_NAMES[i]],
			"metric": "distance", "target": meters, "stage": stage_id, "reward": {"coins": 1500 + 400 * k},
		}
		order.append(id)
		k += 1
	return {"challenges": out, "order": order}


static var _spanish := {}


## Spanish for the generated sentences that are built at run time (Loc.t falls back to these).
static func spanish() -> Dictionary:
	if _spanish.is_empty():
		var es := {
			"A tuned compact. Light and quick.": "Un compacto modificado. Ligero y rápido.",
			"A tough pickup with grip on rough ground.": "Una pickup resistente con agarre en terreno difícil.",
			"A fast low car. Smooth roads suit it best.": "Un auto bajo y rápido. Le van mejor los caminos lisos.",
			"A big-wheeled truck that rolls over anything.": "Una camioneta de ruedas grandes que pasa sobre todo.",
			"Hatch": "Compacto", "Pickup": "Pickup", "GT": "GT", "Truck": "Camioneta",
			"Bike": "Moto", "Star": "Estelar", "Plane": "Avión", "Bus": "Autobús", "Tractor": "Tractor", "Drag": "Dragster",
			"A light motorbike. Quick steering, easy to flip.": "Una moto ligera. Gira rápido y se vuelca fácil.",
			"An electric space car. All-wheel drive and a soft, floaty ride.": "Un auto espacial eléctrico. Tracción total y manejo suave y flotante.",
			"A small plane. It glides: a fast jump carries far.": "Un avión pequeño. Planea: un salto rápido llega lejos.",
			"A big steady bus. Slow, patient and hard to flip.": "Un autobús grande y estable. Lento, paciente y difícil de volcar.",
			"A farm tractor. Huge pulling power at low speed.": "Un tractor de campo. Mucha fuerza a baja velocidad.",
			"A drag racing rail. Violent speed on flat ground.": "Un dragster. Velocidad violenta en terreno plano.",
			"Green hills that get steeper and shorter as you go.": "Colinas verdes que se vuelven más empinadas y cortas.",
			"Dunes and dry rock. Big jumps and little fuel.": "Dunas y roca seca. Grandes saltos y poco combustible.",
			"Slippery snow and ice. Gentle grip and long slides.": "Nieve y hielo resbalosos. Poco agarre y derrapes largos.",
			"Low gravity, craters and ramps. Huge jumps.": "Poca gravedad, cráteres y rampas. Saltos enormes.",
			"Hot volcanic rock. Heavy gravity and sharp climbs.": "Roca volcánica caliente. Gravedad pesada y subidas fuertes.",
		}
		var data := challenges({})["challenges"] as Dictionary
		for id: String in data:
			var c: Dictionary = data[id]
			var stage_name: String = (c["name"] as String).trim_suffix(" run")
			es[c["name"]] = "Carrera: %s" % stage_name
			es[c["text"]] = "Maneja %d metros en %s." % [int(c["target"]), stage_name]
		# The level challenges are built from templates, so map both languages' templates.
		for level in range(2, 61):
			var gen := level_challenges(level)["challenges"] as Dictionary
			for id: String in gen:
				var c: Dictionary = gen[id]
				es[c["name"]] = _level_challenge_name_es(int(c["level"]), int(c["slot"]))
				es[c["text"]] = _level_challenge_text_es(str(c["metric"]), int(c["target"]))
		_spanish = es
	return _spanish


## True for a generated level-challenge id ("lc_<level>_<slot>").
static func is_level_challenge(id: String) -> bool:
	if not id.begins_with("lc_"):
		return false
	var parts := id.split("_")
	return parts.size() == 3 and parts[1].is_valid_int() and parts[2].is_valid_int()


const LEVEL_METRICS: Array[String] = ["distance", "coins", "tricks", "near_misses", "bonuses"]
const LEVEL_NAMES := ["Level %d cruise", "Level %d haul", "Level %d stunt show", "Level %d close calls", "Level %d bonus hunt"]
const LEVEL_NAMES_ES := ["Nivel %d: ruta", "Nivel %d: botín", "Nivel %d: acrobacias", "Nivel %d: por poco", "Nivel %d: caza de bonos"]


## Three fresh challenges per player level from level 2 up, forever. Deterministic: the same
## level always builds the same challenges and coin rewards. The very first one pays 5000 coins;
## the rewards grow quickly from there.
static func level_challenges(level: int) -> Dictionary:
	var out := {}
	var order: Array[String] = []
	if level < 2:
		return {"challenges": out, "order": order}
	for k in 3:
		var id := "lc_%d_%d" % [level, k]
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id)
		var metric := LEVEL_METRICS[(level + k) % LEVEL_METRICS.size()]
		var target := 0
		match metric:
			"distance":
				target = 800 + level * 150 + rng.randi_range(0, 400)
			"coins":
				target = 300 + level * 90 + rng.randi_range(0, 200)
			"tricks":
				target = 2 + level / 2 + rng.randi_range(0, 2)
			"near_misses":
				target = 3 + level + rng.randi_range(0, 3)
			"bonuses":
				target = 1 + level / 3 + rng.randi_range(0, 1)
		var reward := int(2500.0 * pow(1.045, level) * (1.0 + 0.25 * k)) + rng.randi_range(0, 1000 + level * 50)
		if level == 2 and k == 0:
			reward = 5000
		out[id] = {
			"name": _level_challenge_name(level, k), "text": _level_challenge_text(metric, target),
			"metric": metric, "target": target, "reward": {"coins": reward}, "level": level, "slot": k,
		}
		order.append(id)
	return {"challenges": out, "order": order}


static func _level_challenge_name(level: int, slot: int) -> String:
	return LEVEL_NAMES[slot % LEVEL_NAMES.size()] % level


static func _level_challenge_name_es(level: int, slot: int) -> String:
	return LEVEL_NAMES_ES[slot % LEVEL_NAMES_ES.size()] % level


static func _level_challenge_text(metric: String, target: int) -> String:
	match metric:
		"distance":
			return "Drive %d meters in one run." % target
		"coins":
			return "Earn %d coins in one run." % target
		"tricks":
			return "Land %d tricks in one run." % target
		"near_misses":
			return "Make %d near misses in one run." % target
	return "Collect %d super bonuses in one run." % target


static func _level_challenge_text_es(metric: String, target: int) -> String:
	match metric:
		"distance":
			return "Maneja %d metros en una carrera." % target
		"coins":
			return "Gana %d monedas en una carrera." % target
		"tricks":
			return "Aterriza %d acrobacias en una carrera." % target
		"near_misses":
			return "Haz %d rozaduras en una carrera." % target
	return "Junta %d super bonos en una carrera." % target
