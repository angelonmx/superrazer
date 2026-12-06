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
## Spanish names for the generated content, aligned with CAR_NAMES, BASE_LABEL and STAGE_NAMES.
const CAR_NAME_ES := {
	"Pebble": "Guijo", "Gecko": "Gecko", "Otter": "Nutria", "Badger": "Tejón", "Hornet": "Avispón",
	"Mantis": "Mantis", "Ember": "Brasa", "Quartz": "Cuarzo", "Cedar": "Cedro", "Maple": "Arce",
	"Onyx": "Ónix", "Jade": "Jade", "Topaz": "Topacio", "Coral": "Coral", "Indigo": "Añil",
	"Saffron": "Azafrán", "Cobalt": "Cobalto", "Amber": "Ámbar", "Ivory": "Marfil", "Slate": "Pizarra",
	"Tempest": "Tempestad", "Monsoon": "Monzón", "Avalanche": "Alud", "Cyclone": "Ciclón", "Typhoon": "Tifón",
	"Mirage": "Espejismo", "Umbra": "Sombra", "Nova": "Nova", "Pulsar": "Púlsar", "Quasar": "Cuásar",
	"Zenith": "Cenit", "Arrow": "Flecha", "Bolt": "Rayo", "Flash": "Destello", "Blaze": "Llamarada",
	"Frost": "Escarcha", "Orbit": "Órbita", "Astro": "Astro", "Lunar": "Lunar", "Solar": "Solar",
	"Cosmo": "Cosmo", "Rocket": "Cohete", "Meteor": "Meteoro", "Falcon": "Halcón", "Condor": "Cóndor",
	"Sparrow": "Gorrión", "Heron": "Garza", "Drift": "Derrape", "Glide": "Planeo", "Soar": "Vuelo",
	"Dash": "Impulso", "Spark": "Chispa", "Volt": "Voltio", "Neon": "Neón", "Pixel": "Píxel",
	"Echo": "Eco", "Summit": "Cumbre", "Crest": "Cresta", "Canyon": "Cañón", "Breeze": "Brisa", "Zephyr": "Céfiro",
}
const BASE_LABEL_ES := {"hatchback": "Hatch", "pickup": "Pickup", "supercar": "GT", "monster": "Camioneta",
	"motorcycle": "Moto", "spacecar": "Estrella", "aeroplane": "Avioneta", "bus": "Autobús", "tractor": "Tractor", "dragster": "Bólido"}
const STAGE_NAMES_ES: Array[String] = [
	"Cresta de Pinos", "Valle de Abedules", "Hoya de Helechos", "Campos de Trébol", "Lomas Neblinosas",
	"Cima de Robles", "Sendero de Sauces", "Paso de las Tierras Altas", "Páramo de Cardos", "Risco de Arce",
	"Alturas de Cedro", "Camino de Dedaleras", "Laderas Soleadas", "Colina de Zarzas", "Valle del Eco",
	"Loma Ventosa", "Camino de Musgo", "Pico del Halcón", "Arroyo de Plata", "Praderas Onduladas",
	"Llanuras del Escorpión", "Corrida de la Meseta", "Mar de Arena", "Cuenca de Polvo", "Camino del Oasis",
	"Acantilados Rojos", "Paso de los Cactus", "Cresta Tostada por el Sol", "Ruta del Camello", "Cauce Seco",
	"Hoya de Escarcha", "Paso Polar", "Descenso de Ventisqueros", "Callejón de Carámbanos", "Tormenta Blanca",
	"Camino de la Aurora", "Bahía de Hielo Azul", "Punta de los Pingüinos", "Lago Congelado", "Cresta Nevada",
	"Llanuras Lunares", "Callejón de Cráteres", "Mar de Polvo", "Paso de las Estrellas", "Ruta del Cometa",
	"Camino de la Base Lunar", "Pozo de Gravedad", "Cresta Orbital", "Corrida de Asteroides", "Valle del Eclipse",
	"Campos de Ceniza", "Corrida de Magma", "Paso de Brasas", "Colina de Humo",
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
		# The cheapest car is the 5000-coin Zip Mini, so generated cars start above it. No level
		# cap: cars reach level 200 and the most expensive cost over 10 million coins.
		var price := int(roundf(5500.0 * pow(2000.0, t) / 100.0)) * 100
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
			"Bonus hunter": "Cazador de bonos",
			"Desert crossing": "Travesía del desierto",
			"Drive 1000 meters in one run.": "Maneja 1000 metros en una carrera.",
			"Drive 1000 meters on Storm Ridge.": "Maneja 1000 metros en Cresta de Tormenta.",
			"Drive 1500 meters in the Arctic.": "Maneja 1500 metros en el Ártico.",
			"Drive 1500 meters in the Desert.": "Maneja 1500 metros en el Desierto.",
			"Drive 2000 meters on the Moon.": "Maneja 2000 metros en la Luna.",
			"Earn 1000 coins in one run.": "Gana 1000 monedas en una carrera.",
			"First kilometer": "Primer kilómetro",
			"Ice road": "Ruta de hielo",
			"Marathon": "Maratón",
			"Moon master": "Maestro lunar",
			"Rich run": "Carrera millonaria",
			"Storm survivor": "Sobreviviente de la tormenta",
			"Trickster": "Rey de los trucos",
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
		for i in CAR_NAMES.size():
			var base := BASES[i % BASES.size()]
			var en_name := "%s %s" % [CAR_NAMES[i], BASE_LABEL[base]]
			es[en_name] = "%s %s" % [BASE_LABEL_ES[base], CAR_NAME_ES[CAR_NAMES[i]]]
		for base: String in BASE_LABEL:
			es[BASE_LABEL[base]] = BASE_LABEL_ES[base]
		for i in STAGE_NAMES.size():
			es[STAGE_NAMES[i]] = STAGE_NAMES_ES[i]
		# The level challenges are built from templates, so map both languages' templates.
		for level in range(2, 201):
			var gen := level_challenges(level)["challenges"] as Dictionary
			for id: String in gen:
				var c: Dictionary = gen[id]
				es[c["name"]] = _level_challenge_name_es(int(c["level"]), int(c["slot"]))
				if str(c["name"]).contains("apex run"):
					es[c["name"]] = "Nivel %d: carrera apex" % level
				es[c["text"]] = _level_challenge_text_es(str(c["metric"]), int(c["target"]))
			if level >= APEX_START_LEVEL:
				var apex := apex_car(level)
				es[apex["name"]] = "Apex %s %d" % [str(es.get(BASE_LABEL[apex["base"]], BASE_LABEL[apex["base"]])), level]
				es[apex["blurb"]] = "Una variante única ganada en el nivel %d. Salió con %d por ciento más de potencia, y aún acepta diez mejoras." % [level, int(roundf((float(apex["tune"]["torque"]) - 1.0) * 100.0))]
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
		var entry := {
			"name": _level_challenge_name(level, k), "text": _level_challenge_text(metric, target),
			"metric": metric, "target": target, "reward": {"coins": reward}, "level": level, "slot": k,
		}
		if k == 2 and level >= APEX_START_LEVEL:
			# The hard one of each level: a much longer run that wins this level's apex car.
			entry["metric"] = "distance"
			entry["target"] = 1500 + level * 250
			entry["text"] = _level_challenge_text("distance", int(entry["target"]))
			entry["name"] = "Level %d apex run" % level
			entry["reward"] = {"car": "apex_%d" % level}
		out[id] = entry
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


## The apex variants: unique cars that can only be won through the level challenges, generated
## forever as the player levels up. Deterministic per level: same level, same car everywhere.
## Their tuning grows with the level and has a random twist (e.g. one comes with 50% extra
## engine power) - there is never a "best car", levelling always offers something better.
const APEX_START_LEVEL := 10


static func is_apex_id(vehicle_id: String) -> bool:
	if not vehicle_id.begins_with("apex_"):
		return false
	return vehicle_id.trim_prefix("apex_").is_valid_int()


## The data dictionary for an apex id ("apex_<level>"), or {} for anything else.
static func apex_car_data(vehicle_id: String) -> Dictionary:
	if not is_apex_id(vehicle_id):
		return {}
	return apex_car(int(vehicle_id.trim_prefix("apex_")))


static func apex_car(level: int) -> Dictionary:
	if level < APEX_START_LEVEL:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("apex_car_%d" % level)
	var base := BASES[rng.randi_range(0, BASES.size() - 1)]
	var t := minf(float(level - APEX_START_LEVEL) / 190.0, 1.0)
	# Torque grows with level plus a random twist of up to 50% (a "self-tuned" variant).
	var power := snappedf(1.4 + 0.012 * level + rng.randf_range(0.0, 0.5), 0.01)
	var data := {
		"name": "Apex %s %d" % [BASE_LABEL[base], level],
		"price": 0, "upgrade_base": 1000 + 40 * level, "base": base,
		"hue": float(rng.randi_range(0, 359)), "min_level": level,
		"reward": "lc_%d_2" % level,
		"blurb": "A one-off variant won at level %d. It left the line with %d percent extra engine power, and it still takes ten upgrades." % [level, int(roundf((power - 1.0) * 100.0))],
		"stats": {"speed": clampi(3 + int(t * 2.0), 1, 5), "grip": clampi(3 + int(t * 2.0), 1, 5), "stability": clampi(3 + int(t * 2.0), 1, 5)},
		"tune": {"torque": power, "spin": snappedf(1.15 + 0.004 * level + rng.randf_range(0.0, 0.15), 0.01), "grip": snappedf(0.4 + 0.3 * t + rng.randf_range(0.0, 0.2), 0.01)},
		"gearbox": "auto",
		"engine_set": "ev%d" % (level % 3) if base == "spacecar" else ENGINE_SETS[rng.randi_range(0, ENGINE_SETS.size() - 1)],
		"engine_pitch": snappedf(0.75 + rng.randf_range(0.0, 0.8), 0.01),
	}
	return data
