class_name Catalog
extends RefCounted
## Shared game data: vehicles, stages, upgrades and economy numbers.
## Every system (garage UI, vehicle physics, stages, save data) reads from here.

const COIN_VALUE := 5
const MAX_UPGRADE_LEVEL := 10
const UPGRADE_GROWTH := 1.32
const UPGRADE_KEYS: Array[String] = ["engine", "intake", "exhaust", "ecu", "transmission", "turbo_kit", "weight", "wheels", "tyres", "differential", "brakes", "suspension", "anti_roll", "aero", "fuel"]
## Price multiplier against the car's upgrade_base, per upgrade.
const UPGRADE_COST_MULT := {"engine": 1.0, "intake": 0.7, "exhaust": 0.7, "ecu": 1.1, "transmission": 0.9, "turbo_kit": 1.2, "weight": 0.9,
	"wheels": 0.8, "tyres": 0.8, "differential": 0.9, "brakes": 0.6, "suspension": 0.8, "anti_roll": 0.7, "aero": 0.9, "fuel": 0.6}
const UPGRADE_NAMES := {
	"engine": "Engine",
	"suspension": "Suspension",
	"tyres": "Tyres",
	"fuel": "Fuel tank",
	"intake": "Air intake", "exhaust": "Exhaust", "ecu": "Engine computer", "transmission": "Transmission",
	"turbo_kit": "Turbo kit", "weight": "Weight reduction", "wheels": "Light wheels", "differential": "Differential",
	"brakes": "Brakes", "anti_roll": "Anti-roll bars", "aero": "Aerodynamics",
}
## What each upgrade does, spoken in the workshop.
const UPGRADE_HELP := {
	"engine": "more power and top speed", "intake": "more power", "exhaust": "higher top speed", "ecu": "a little more power and speed",
	"transmission": "faster gear changes", "turbo_kit": "stronger turbo that recharges sooner", "weight": "a lighter car, quicker and more agile",
	"wheels": "lighter wheels that spin up faster", "tyres": "more grip", "differential": "better traction when a wheel slips",
	"brakes": "stronger brakes", "suspension": "softer, steadier ride", "anti_roll": "less rolling in the air and on bumps",
	"aero": "less drag, higher speed", "fuel": "a bigger tank",
}

## One-off gameplay abilities sold in the shop. Autopilot starts owned.
const PERKS := {
	"autopilot": {"name": "Autopilot", "price": 0, "blurb": "Drives for you. Two-finger swipe up toggles it."},
	"turbo": {"name": "Turbo", "price": 500, "blurb": "A burst of speed. Two-finger swipe down. Recharges after each use."},
	"fuel_saver": {"name": "Fuel saver", "price": 800, "blurb": "Your fuel lasts 30 percent longer."},
	"coin_boost": {"name": "Coin boost", "price": 2500, "blurb": "Every coin and trick bonus is worth 50 percent more."},
	"bonus_boost": {"name": "Super bonus boost", "price": 3500, "blurb": "Super bonuses give 200 coins instead of 100."},
}
const PERK_ORDER: Array[String] = ["autopilot", "turbo", "fuel_saver", "coin_boost", "bonus_boost"]

## stats are 1-5 for the garage UI only; physics numbers live in each vehicle's spec.
const BASE_VEHICLES := {
	"hatchback": {
		"name": "Hatchback", "price": 0, "upgrade_base": 120,
		"blurb": "Light, cheap and cheerful. Flips easily.",
		"stats": {"speed": 2, "grip": 2, "stability": 2},
	},
	"pickup": {
		"name": "4x4 Pickup", "price": 7500, "upgrade_base": 180,
		"blurb": "All-wheel drive and a long wheelbase. Climbs anything.",
		"stats": {"speed": 3, "grip": 4, "stability": 4},
	},
	"monster": {
		"name": "Monster Truck", "price": 8000, "upgrade_base": 260,
		"blurb": "Huge wheels, soft springs, rolls over everything.",
		"stats": {"speed": 3, "grip": 4, "stability": 3},
	},
	"supercar": {
		"name": "Supercar", "price": 15000, "upgrade_base": 340,
		"blurb": "Blistering on smooth ground. Terrible on bumps.",
		"stats": {"speed": 5, "grip": 3, "stability": 2}, "gearbox": "auto",
	},
	"zip": {
		"name": "Zip Mini", "price": 5000, "upgrade_base": 100, "base": "hatchback", "hue": 55.0,
		"blurb": "Tiny and light. Quick off the line, easy to flip.",
		"stats": {"speed": 2, "grip": 2, "stability": 1}, "tune": {"torque": 1.08, "mass": 0.9},
	},
	"rally": {
		"name": "Rally Hatch", "price": 9000, "upgrade_base": 220, "base": "hatchback", "hue": 200.0, "min_level": 3,
		"blurb": "A tuned hatchback with rally tyres. Grips and revs high.",
		"stats": {"speed": 3, "grip": 4, "stability": 2}, "tune": {"torque": 1.3, "spin": 1.15, "grip": 0.35},
	},
	"trail": {
		"name": "Trail Pickup", "price": 12000, "upgrade_base": 240, "base": "pickup", "hue": 70.0, "min_level": 4,
		"blurb": "A lighter pickup with a stronger engine. Fast on rough ground.",
		"stats": {"speed": 4, "grip": 4, "stability": 3}, "tune": {"torque": 1.2, "spin": 1.1},
	},
	"hauler": {
		"name": "Heavy Hauler", "price": 0, "upgrade_base": 300, "base": "pickup", "hue": 180.0, "gearbox": "auto", "min_level": 5,
		"reward": "bonus_hunter",
		"blurb": "A huge automatic truck. Win it by collecting 5 super bonuses in one run.",
		"stats": {"speed": 4, "grip": 5, "stability": 5}, "tune": {"torque": 1.35, "spin": 1.12, "grip": 0.3},
	},
	"crusher": {
		"name": "Giant Crusher", "price": 12000, "upgrade_base": 380, "base": "monster", "hue": 120.0, "min_level": 7,
		"blurb": "Bigger than the monster truck, with a stronger engine.",
		"stats": {"speed": 4, "grip": 5, "stability": 3}, "tune": {"torque": 1.3, "spin": 1.1},
	},
	"skyking": {
		"name": "Sky King", "price": 0, "upgrade_base": 450, "base": "monster", "hue": 250.0, "gearbox": "auto", "min_level": 8,
		"reward": "moon_master",
		"blurb": "An automatic monster built for big jumps. Win it by driving 2000 meters on the Moon.",
		"stats": {"speed": 5, "grip": 5, "stability": 3}, "tune": {"torque": 1.45, "spin": 1.2, "grip": 0.4},
	},
	"flame": {
		"name": "Flame GT", "price": 24000, "upgrade_base": 520, "base": "supercar", "hue": 150.0, "gearbox": "auto", "min_level": 10,
		"blurb": "An automatic supercar with more power than the Supercar.",
		"stats": {"speed": 5, "grip": 4, "stability": 2}, "tune": {"torque": 1.2, "spin": 1.12, "grip": 0.2},
	},
	"ghost": {
		"name": "Ghost Coupe", "price": 0, "upgrade_base": 600, "base": "supercar", "hue": 70.0, "gearbox": "auto", "min_level": 12,
		"reward": "marathon",
		"blurb": "The fastest car in the game. Win it by driving 5000 meters in one run.",
		"stats": {"speed": 5, "grip": 5, "stability": 3}, "tune": {"torque": 1.35, "spin": 1.25, "grip": 0.5},
	},
	"city": {
		"name": "Urban Dart", "price": 6000, "upgrade_base": 110, "base": "hatchback", "hue": 300.0,
		"blurb": "A nimble city car. Light and eager, a good first upgrade project.",
		"stats": {"speed": 2, "grip": 3, "stability": 2}, "tune": {"torque": 1.12, "mass": 0.95, "grip": 0.1},
	},
	"sprint": {
		"name": "Street Sprint", "price": 7500, "upgrade_base": 260, "base": "hatchback", "hue": 10.0, "min_level": 5, "gearbox": "auto",
		"blurb": "An automatic hot hatch. Quick, light and a handful in the air.",
		"stats": {"speed": 4, "grip": 4, "stability": 2}, "tune": {"torque": 1.5, "spin": 1.2, "grip": 0.4},
	},
	"dune": {
		"name": "Dune Runner", "price": 9000, "upgrade_base": 280, "base": "pickup", "hue": 30.0, "min_level": 6,
		"blurb": "A light, fast pickup made for sand and big jumps.",
		"stats": {"speed": 4, "grip": 4, "stability": 3}, "tune": {"torque": 1.4, "spin": 1.18, "mass": 0.92},
	},
	"titan": {
		"name": "Titan Rig", "price": 18000, "upgrade_base": 420, "base": "monster", "hue": 330.0, "min_level": 8,
		"blurb": "A monster truck with a huge engine. Slow to turn over, hard to stop.",
		"stats": {"speed": 4, "grip": 5, "stability": 4}, "tune": {"torque": 1.5, "spin": 1.15, "grip": 0.3},
	},
	"comet": {
		"name": "Comet RS", "price": 32000, "upgrade_base": 560, "base": "supercar", "hue": 220.0, "min_level": 12, "gearbox": "auto",
		"blurb": "An automatic supercar with more grip than the Flame GT.",
		"stats": {"speed": 5, "grip": 5, "stability": 3}, "tune": {"torque": 1.3, "spin": 1.2, "grip": 0.45},
	},
	"bruiser": {
		"name": "Bruiser", "price": 0, "upgrade_base": 400, "base": "pickup", "hue": 0.0, "gearbox": "auto", "min_level": 10,
		"reward": "road_warrior",
		"blurb": "A tough automatic pickup. Win it with 20 near misses in one run.",
		"stats": {"speed": 4, "grip": 5, "stability": 5}, "tune": {"torque": 1.55, "spin": 1.18, "grip": 0.4},
	},
	"phantom": {
		"name": "Night Phantom", "price": 0, "upgrade_base": 650, "base": "supercar", "hue": 280.0, "gearbox": "auto", "min_level": 16,
		"reward": "inferno_run",
		"blurb": "A black automatic supercar. Win it by driving 3000 meters in the Inferno.",
		"stats": {"speed": 5, "grip": 5, "stability": 4}, "tune": {"torque": 1.45, "spin": 1.28, "grip": 0.55},
	},
	"bike": {
		"name": "Scout Bike", "price": 10000, "upgrade_base": 200, "base": "motorcycle", "hue": 15.0, "min_level": 3,
		"blurb": "A light motorbike. Quick to steer, easy to flip.",
		"stats": {"speed": 3, "grip": 2, "stability": 1}, "tune": {"torque": 1.1, "spin": 1.1},
	},
	"voltbike": {
		"name": "Volt Rider", "price": 16000, "upgrade_base": 300, "base": "motorcycle", "hue": 190.0, "min_level": 9,
		"blurb": "A stronger motorbike with a high-revving engine.",
		"stats": {"speed": 4, "grip": 3, "stability": 2}, "tune": {"torque": 1.3, "spin": 1.2, "grip": 0.1},
	},
	"tractor": {
		"name": "Field Tractor", "price": 14000, "upgrade_base": 220, "base": "tractor", "hue": 100.0, "min_level": 4,
		"blurb": "Slow and unstoppable. Pulls hard up any hill.",
		"stats": {"speed": 1, "grip": 5, "stability": 3}, "tune": {"torque": 1.2},
	},
	"bus": {
		"name": "City Bus", "price": 14000, "upgrade_base": 280, "base": "bus", "hue": 45.0, "min_level": 6, "gearbox": "auto",
		"blurb": "A big automatic bus. Very steady, very patient.",
		"stats": {"speed": 2, "grip": 4, "stability": 5}, "tune": {"torque": 1.15},
	},
	"plane": {
		"name": "Sky Piper", "price": 38000, "upgrade_base": 420, "base": "aeroplane", "hue": 210.0, "min_level": 12,
		"blurb": "A small plane that glides far after a fast jump.",
		"stats": {"speed": 3, "grip": 2, "stability": 2}, "tune": {"torque": 1.15, "spin": 1.1},
	},
	"space": {
		"name": "Star Glider", "price": 55000, "upgrade_base": 480, "base": "spacecar", "hue": 260.0, "min_level": 14, "gearbox": "auto",
		"blurb": "An electric space car. Quiet, floaty and all-wheel drive.",
		"stats": {"speed": 4, "grip": 4, "stability": 3}, "tune": {"torque": 1.2, "grip": 0.1},
	},
	"drag": {
		"name": "Rail Dragster", "price": 130000, "upgrade_base": 700, "base": "dragster", "hue": 0.0, "min_level": 18,
		"blurb": "A drag racing rail. Brutal speed while the ground is flat.",
		"stats": {"speed": 5, "grip": 3, "stability": 1}, "tune": {"torque": 1.25, "spin": 1.15},
	},
	"nebula": {
		"name": "Nebula Cruiser", "price": 240000, "upgrade_base": 850, "base": "spacecar", "hue": 300.0, "min_level": 24, "gearbox": "auto",
		"blurb": "A top space car. Soft springs and electric all-wheel drive.",
		"stats": {"speed": 5, "grip": 4, "stability": 4}, "tune": {"torque": 1.35, "spin": 1.1, "grip": 0.2},
	},
	"cloud": {
		"name": "Cloud Dancer", "price": 390000, "upgrade_base": 900, "base": "aeroplane", "hue": 160.0, "min_level": 30,
		"blurb": "A graceful plane. Glides the furthest of all.",
		"stats": {"speed": 4, "grip": 3, "stability": 3}, "tune": {"torque": 1.3, "spin": 1.2, "mass": 0.9},
	},
}
const BASE_ENGINE_PITCH := {"hatchback": 1.05, "pickup": 0.92, "monster": 0.8, "supercar": 1.18,
	"zip": 1.2, "rally": 1.1, "trail": 0.95, "hauler": 0.85, "crusher": 0.75, "skyking": 0.7, "flame": 1.25, "ghost": 1.3,
	"city": 1.15, "sprint": 1.3, "dune": 1.0, "titan": 0.72, "comet": 1.35, "bruiser": 0.88, "phantom": 1.4,
	"bike": 1.35, "voltbike": 1.45, "tractor": 0.6, "bus": 0.78, "plane": 0.95, "space": 0.9, "drag": 0.85, "nebula": 1.0, "cloud": 1.05}
## Which recorded engine set each car uses (see EngineBank.SETS).
const BASE_ENGINE_SET := {"hatchback": "a", "zip": "c", "rally": "b", "pickup": "d", "trail": "e", "hauler": "d",
	"monster": "a", "crusher": "d", "skyking": "e", "supercar": "b", "flame": "c", "ghost": "e",
	"city": "f", "sprint": "g", "dune": "h", "titan": "i", "comet": "j", "bruiser": "k", "phantom": "l",
	"bike": "c", "voltbike": "h", "tractor": "a", "bus": "i", "plane": "f", "space": "ev0", "drag": "e", "nebula": "ev1", "cloud": "g"}
const BASE_VEHICLE_ORDER: Array[String] = ["hatchback", "zip", "city", "rally", "sprint", "bike", "pickup", "trail", "dune", "tractor", "hauler", "bruiser", "bus", "monster", "crusher", "titan", "skyking", "voltbike", "supercar", "flame", "comet", "plane", "space", "ghost", "phantom", "drag", "nebula", "cloud"]

## gravity in px/s^2 (100 px = 1 m); friction is the ground's surface friction.
const BASE_STAGES := {
	"meadow": {
		"name": "Meadow", "price": 0, "gravity": 820.0, "friction": 1.0,
		"blurb": "Rolling hills at sunset. Gentle to start, steep later.",
	},
	"desert": {
		"name": "Desert", "price": 1500, "gravity": 820.0, "friction": 0.85,
		"blurb": "Long dunes and big jumps. Fuel is scarce.",
	},
	"arctic": {
		"name": "Arctic", "price": 5000, "gravity": 820.0, "friction": 0.45,
		"blurb": "Icy slopes under the northern lights. Grip is everything.",
	},
	"moon": {
		"name": "Moon", "price": 12000, "gravity": 300.0, "friction": 0.9,
		"blurb": "Low gravity. Enormous air time, easy to over-rotate.",
	},
	"emerald": {
		"name": "Emerald Hills", "price": 2500, "gravity": 820.0, "friction": 1.0, "base": "meadow", "hue": 110.0,
		"over": {"terrain_seed": 4417, "noise_frequency": 0.0017, "ramp_floor": 0.85, "ramp_dist": 6000.0, "shape_params": {"amp": 1.2}},
		"blurb": "Green hills with steeper slopes than the Meadow.",
	},
	"canyon": {
		"name": "Canyon", "price": 4000, "gravity": 820.0, "friction": 0.8, "base": "desert", "hue": -25.0,
		"over": {"terrain_seed": 9021, "ramp_floor": 0.8, "ramp_dist": 6000.0, "shape_params": {"wavelength": 2300.0, "crest": 430.0, "roll": 90.0}},
		"blurb": "Short, steep dunes with big drops. Hard on the fuel.",
	},
	"tundra": {
		"name": "Tundra", "price": 7000, "gravity": 820.0, "friction": 0.4, "base": "arctic", "hue": 25.0,
		"over": {"terrain_seed": 3312, "ramp_floor": 0.8, "ramp_dist": 6000.0, "shape_params": {"flat_scale": 0.4, "mask_frequency": 0.0007, "amp": 1.2}},
		"blurb": "Slippery hills with almost no flat ice. Grip is everything.",
	},
	"volcano": {
		"name": "Volcano", "price": 10000, "gravity": 900.0, "friction": 0.8, "base": "desert", "hue": -45.0,
		"over": {"terrain_seed": 7788, "ramp_floor": 0.95, "ramp_dist": 4000.0, "shape_params": {"wavelength": 1900.0, "crest": 520.0, "roll": 110.0}},
		"blurb": "Red rock, steep climbs and heavy gravity. Very hard.",
	},
	"mars": {
		"name": "Red Planet", "price": 14000, "gravity": 380.0, "friction": 0.85, "base": "moon", "hue": 160.0,
		"over": {"terrain_seed": 5150, "ramp_floor": 0.9, "shape_params": {"cell": 2400.0, "crater_chance": 0.75, "ramp_chance": 0.95}},
		"blurb": "Low gravity, frequent craters and high launch ramps.",
	},
	"storm": {
		"name": "Storm Ridge", "price": 20000, "gravity": 860.0, "friction": 0.9, "base": "meadow", "hue": -70.0,
		"over": {"terrain_seed": 1313, "noise_frequency": 0.0023, "ramp_floor": 0.9, "ramp_dist": 5000.0, "shape_params": {"amp": 1.2}},
		"blurb": "Violent hills from the very start. The hardest road in the game.",
	},
	"mixed": {
		"name": "Mixed Hills", "price": 3500, "gravity": 820.0, "friction": 0.95, "base": "meadow", "hue": 30.0,
		"over": {"terrain_seed": 2024, "noise_frequency": 0.0029, "ramp_floor": 0.85, "ramp_dist": 5000.0, "shape_params": {"amp": 1.4}},
		"blurb": "Short, uneven hills of every size, one after another.",
	},
	"giant": {
		"name": "Giant Dunes", "price": 8500, "gravity": 820.0, "friction": 0.8, "base": "desert", "hue": 20.0,
		"over": {"terrain_seed": 6612, "ramp_floor": 0.85, "ramp_dist": 5000.0, "shape_params": {"wavelength": 3200.0, "crest": 600.0, "roll": 140.0}},
		"blurb": "Huge dunes with long climbs and long flights.",
	},
	"glacier": {
		"name": "Glacier", "price": 11000, "gravity": 820.0, "friction": 0.35, "base": "arctic", "hue": -30.0,
		"over": {"terrain_seed": 8181, "ramp_floor": 0.85, "ramp_dist": 5000.0, "shape_params": {"flat_scale": 0.25, "mask_frequency": 0.0009, "amp": 1.4}},
		"blurb": "Slick blue ice, steep and uneven. Almost no grip.",
	},
	"crater": {
		"name": "Crater Rim", "price": 16000, "gravity": 330.0, "friction": 0.85, "base": "moon", "hue": -40.0,
		"over": {"terrain_seed": 9090, "ramp_floor": 0.95, "shape_params": {"cell": 1800.0, "crater_chance": 0.9, "ramp_chance": 1.0}},
		"blurb": "Crater after crater and ramps everywhere, under low gravity.",
	},
	"inferno": {
		"name": "Inferno", "price": 25000, "gravity": 950.0, "friction": 0.75, "base": "desert", "hue": -60.0,
		"over": {"terrain_seed": 6666, "ramp_floor": 0.75, "ramp_dist": 5000.0, "shape_params": {"wavelength": 1800.0, "crest": 520.0, "roll": 120.0}},
		"blurb": "Burning rock, steep drops and heavy gravity. For experts.",
	},
	"nightmare": {
		"name": "Nightmare Road", "price": 40000, "gravity": 900.0, "friction": 0.8, "base": "meadow", "hue": 200.0,
		"over": {"terrain_seed": 1999, "noise_frequency": 0.0027, "ramp_floor": 0.6, "ramp_dist": 6000.0, "shape_params": {"amp": 1.15}},
		"blurb": "Relentless, jagged hills from the first meter. The hardest road.",
	},
	"summit": {
		"name": "Royal Summit", "price": 2200000, "gravity": 870.0, "friction": 0.95, "base": "meadow", "hue": 320.0,
		"over": {"terrain_seed": 7101, "noise_frequency": 0.0032, "ramp_floor": 1.0, "ramp_dist": 3500.0, "shape_params": {"amp": 1.5}},
		"blurb": "A crown of brutal peaks at full strength from the first meter. For legends.",
	},
	"abyss": {
		"name": "Abyss of Fire", "price": 3300000, "gravity": 980.0, "friction": 0.7, "base": "desert", "hue": -80.0,
		"over": {"terrain_seed": 6601, "ramp_floor": 1.0, "ramp_dist": 3000.0, "shape_params": {"wavelength": 1500.0, "crest": 560.0, "roll": 130.0}},
		"blurb": "The deepest volcanic drops and the heaviest gravity in the game.",
	},
	"edge": {
		"name": "Edge of Space", "price": 4600000, "gravity": 240.0, "friction": 0.85, "base": "moon", "hue": 190.0,
		"over": {"terrain_seed": 4242, "ramp_floor": 1.0, "ramp_dist": 3000.0, "shape_params": {"cell": 1400.0, "crater_chance": 0.95, "ramp_chance": 1.0}},
		"blurb": "The lightest gravity, crater after crater. Jumps last forever.",
	},
}
const BASE_STAGE_ORDER: Array[String] = ["meadow", "emerald", "mixed", "desert", "canyon", "giant", "arctic", "tundra", "glacier", "moon", "mars", "crater", "volcano", "storm", "inferno", "nightmare", "summit", "abyss", "edge"]


## Coins needed to go from `level` to `level + 1`.
static func upgrade_cost(vehicle_id: String, level: int, key: String = "engine") -> int:
	var base: int = vehicle_data(vehicle_id)["upgrade_base"]
	return int(roundf(base * float(UPGRADE_COST_MULT.get(key, 1.0)) * pow(UPGRADE_GROWTH, level) / 10.0)) * 10


## Multiplier or 0..1 quality for an upgrade at a level (0 = stock).
## engine: drive torque and top speed multiplier; tyres: grip multiplier;
## fuel: tank size multiplier; suspension: 0..1 quality used to soften and stabilise.
static func upgrade_effect(key: String, level: int) -> float:
	match key:
		"engine":
			return 1.0 + 0.07 * level
		"tyres":
			return 1.0 + 0.05 * level
		"fuel":
			return 1.0 + 0.1 * level
		"suspension":
			return float(level) / MAX_UPGRADE_LEVEL
		"intake":
			return 1.0 + 0.03 * level
		"exhaust":
			return 1.0 + 0.02 * level
		"ecu":
			return 1.0 + 0.02 * level
		"weight":
			return 1.0 - 0.025 * level
		"wheels":
			return 1.0 - 0.03 * level
		"brakes":
			return 1.0 + 0.08 * level
		"differential":
			return 0.02 * level
		"anti_roll":
			return 1.0 + 0.03 * level
		"aero":
			return 1.0 - 0.03 * level
		"transmission":
			return 1.0 - 0.06 * level
		"turbo_kit":
			return 1.0 + 0.04 * level
	push_error("Unknown upgrade key: %s" % key)
	return 1.0


## Player level from lifetime distance: 250 m is level 2, 1 km level 3, 9 km level 7, 20 km level 10.
static func level_for_distance(total_m: float) -> int:
	return 1 + int(floor(sqrt(maxf(total_m, 0.0) / 250.0)))


## Metres of lifetime distance needed to reach a level.
static func distance_for_level(level: int) -> float:
	return 250.0 * pow(float(maxi(level - 1, 0)), 2.0)


## Challenges. metric: "distance", "coins", "bonuses" or "tricks", all measured in a single run.
## stage is optional. reward: {"coins": n} or {"car": id}.
const BASE_CHALLENGES := {
	"first_km": {"name": "First kilometer", "text": "Drive 1000 meters in one run.", "metric": "distance", "target": 1000, "reward": {"coins": 500}},
	"trickster": {"name": "Trickster", "text": "Land 5 tricks in one run.", "metric": "tricks", "target": 5, "reward": {"coins": 800}},
	"bonus_hunter": {"name": "Bonus hunter", "text": "Collect 5 super bonuses in one run.", "metric": "bonuses", "target": 5, "reward": {"car": "hauler"}},
	"rich_run": {"name": "Rich run", "text": "Earn 1000 coins in one run.", "metric": "coins", "target": 1000, "reward": {"coins": 1500}},
	"desert_run": {"name": "Desert crossing", "text": "Drive 1500 meters in the Desert.", "metric": "distance", "target": 1500, "stage": "desert", "reward": {"coins": 1200}},
	"arctic_run": {"name": "Ice road", "text": "Drive 1500 meters in the Arctic.", "metric": "distance", "target": 1500, "stage": "arctic", "reward": {"coins": 2000}},
	"moon_master": {"name": "Moon master", "text": "Drive 2000 meters on the Moon.", "metric": "distance", "target": 2000, "stage": "moon", "reward": {"car": "skyking"}},
	"marathon": {"name": "Marathon", "text": "Drive 5000 meters in one run.", "metric": "distance", "target": 5000, "reward": {"car": "ghost"}},
	"storm_survivor": {"name": "Storm survivor", "text": "Drive 1000 meters on Storm Ridge.", "metric": "distance", "target": 1000, "stage": "storm", "reward": {"coins": 5000}},
	"road_warrior": {"name": "Road warrior", "text": "Make 20 near misses in one run.", "metric": "near_misses", "target": 20, "reward": {"car": "bruiser"}},
	"close_call": {"name": "Close call", "text": "Make 5 near misses in one run.", "metric": "near_misses", "target": 5, "reward": {"coins": 1000}},
	"mixed_run": {"name": "Rolling hills", "text": "Drive 2000 meters on Mixed Hills.", "metric": "distance", "target": 2000, "stage": "mixed", "reward": {"coins": 2000}},
	"giant_run": {"name": "Dune giant", "text": "Drive 3000 meters on Giant Dunes.", "metric": "distance", "target": 3000, "stage": "giant", "reward": {"coins": 3500}},
	"glacier_run": {"name": "Cold nerves", "text": "Drive 1500 meters on the Glacier.", "metric": "distance", "target": 1500, "stage": "glacier", "reward": {"coins": 4000}},
	"crater_run": {"name": "Rim runner", "text": "Drive 2500 meters on Crater Rim.", "metric": "distance", "target": 2500, "stage": "crater", "reward": {"coins": 5000}},
	"inferno_run": {"name": "Into the fire", "text": "Drive 3000 meters in the Inferno.", "metric": "distance", "target": 3000, "stage": "inferno", "reward": {"car": "phantom"}},
	"nightmare_run": {"name": "Wake up", "text": "Drive 1500 meters on Nightmare Road.", "metric": "distance", "target": 1500, "stage": "nightmare", "reward": {"coins": 15000}},
	"acrobat": {"name": "Acrobat", "text": "Land 15 tricks in one run.", "metric": "tricks", "target": 15, "reward": {"coins": 4000}},
	"super_hunter": {"name": "Super hunter", "text": "Collect 12 super bonuses in one run.", "metric": "bonuses", "target": 12, "reward": {"coins": 6000}},
	"millionaire_run": {"name": "Big money", "text": "Earn 3000 coins in one run.", "metric": "coins", "target": 3000, "reward": {"coins": 5000}},
	"long_haul": {"name": "Long haul", "text": "Drive 10000 meters in one run.", "metric": "distance", "target": 10000, "reward": {"coins": 20000}},
}
const BASE_CHALLENGE_ORDER: Array[String] = ["first_km", "trickster", "close_call", "bonus_hunter", "rich_run", "mixed_run", "desert_run", "arctic_run", "moon_master", "acrobat", "giant_run", "road_warrior", "marathon", "glacier_run", "super_hunter", "storm_survivor", "crater_run", "millionaire_run", "inferno_run", "nightmare_run", "long_haul"]


## The hand-made content above plus the generated bulk (see CatalogGen).
static var VEHICLES: Dictionary = _all_vehicles()
static var ENGINE_PITCH: Dictionary = _merge(BASE_ENGINE_PITCH, CatalogGen.cars()["pitch"])
static var ENGINE_SET: Dictionary = _merge(BASE_ENGINE_SET, CatalogGen.cars()["set"])
static var VEHICLE_ORDER: Array[String] = _all_vehicle_order()
static var STAGES: Dictionary = _merge(BASE_STAGES, CatalogGen.stages()["stages"])
static var STAGE_ORDER: Array[String] = _stage_order()
static var CHALLENGES: Dictionary = _merge(BASE_CHALLENGES, CatalogGen.challenges(CatalogGen.stages()["stages"])["challenges"])
static var CHALLENGE_ORDER: Array[String] = _concat(BASE_CHALLENGE_ORDER, CatalogGen.challenges(CatalogGen.stages()["stages"])["order"])


## The base challenges plus the generated level challenges up to `level`, in display order
## (id -> data). Level challenges appear three at a time as the player levels up, forever.
static func challenges_up_to(level: int) -> Dictionary:
	var out := {}
	for id: String in CHALLENGE_ORDER:
		out[id] = CHALLENGES[id]
	for l in range(2, mini(level, 500) + 1):
		var gen := CatalogGen.level_challenges(l)
		for id: String in gen["order"]:
			out[id] = gen["challenges"][id]
	return out


## The data for any vehicle id: the static catalog first, then the apex variants that are
## generated as the player levels up ("apex_<level>"). Empty dictionary for unknown ids.
static func vehicle_data(vehicle_id: String) -> Dictionary:
	if VEHICLES.has(vehicle_id):
		return VEHICLES[vehicle_id]
	return CatalogGen.apex_car_data(vehicle_id)


static func engine_set_for(vehicle_id: String) -> String:
	if ENGINE_SET.has(vehicle_id):
		return ENGINE_SET[vehicle_id]
	return str(vehicle_data(vehicle_id).get("engine_set", "a"))


static func engine_pitch_for(vehicle_id: String) -> float:
	if ENGINE_PITCH.has(vehicle_id):
		return float(ENGINE_PITCH[vehicle_id])
	return float(vehicle_data(vehicle_id).get("engine_pitch", 1.0))


static func _merge(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate(true)
	out.merge(b, true)
	return out


static func _concat(a: Array, b: Array) -> Array[String]:
	var out: Array[String] = []
	for item in a:
		out.append(str(item))
	for item in b:
		out.append(str(item))
	return out


static func _all_vehicles() -> Dictionary:
	return _merge(BASE_VEHICLES, CatalogGen.cars()["vehicles"])


## Generated cars are slotted in by price so the shop reads cheap to expensive.
static func _all_vehicle_order() -> Array[String]:
	var ids := _concat(BASE_VEHICLE_ORDER, CatalogGen.cars()["order"])
	var all := _all_vehicles()
	var free: Array[String] = []
	var paid: Array[String] = []
	for id in ids:
		if int(all[id]["price"]) == 0 and id != "hatchback":
			free.append(id)
		else:
			paid.append(id)
	paid.sort_custom(func(x: String, y: String) -> bool: return int(all[x]["price"]) < int(all[y]["price"]) or (int(all[x]["price"]) == int(all[y]["price"]) and x < y))
	return paid + free


static func _stage_order() -> Array[String]:
	var ids := _concat(BASE_STAGE_ORDER, CatalogGen.stages()["order"])
	var all := _merge(BASE_STAGES, CatalogGen.stages()["stages"])
	ids.sort_custom(func(x: String, y: String) -> bool: return int(all[x]["price"]) < int(all[y]["price"]) or (int(all[x]["price"]) == int(all[y]["price"]) and x < y))
	return ids
