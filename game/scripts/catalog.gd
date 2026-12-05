class_name Catalog
extends RefCounted
## Shared game data: vehicles, stages, upgrades and economy numbers.
## Every system (garage UI, vehicle physics, stages, save data) reads from here.

const COIN_VALUE := 5
const MAX_UPGRADE_LEVEL := 10
const UPGRADE_GROWTH := 1.32
const UPGRADE_KEYS: Array[String] = ["engine", "suspension", "tyres", "fuel"]
const UPGRADE_NAMES := {
	"engine": "Engine",
	"suspension": "Suspension",
	"tyres": "Tyres",
	"fuel": "Fuel tank",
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
const VEHICLES := {
	"hatchback": {
		"name": "Hatchback", "price": 0, "upgrade_base": 120,
		"blurb": "Light, cheap and cheerful. Flips easily.",
		"stats": {"speed": 2, "grip": 2, "stability": 2},
	},
	"pickup": {
		"name": "4x4 Pickup", "price": 2500, "upgrade_base": 180,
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
		"name": "Zip Mini", "price": 600, "upgrade_base": 100, "base": "hatchback", "hue": 55.0,
		"blurb": "Tiny and light. Quick off the line, easy to flip.",
		"stats": {"speed": 2, "grip": 2, "stability": 1}, "tune": {"torque": 1.08, "mass": 0.9},
	},
	"rally": {
		"name": "Rally Hatch", "price": 3500, "upgrade_base": 220, "base": "hatchback", "hue": 200.0, "min_level": 3,
		"blurb": "A tuned hatchback with rally tyres. Grips and revs high.",
		"stats": {"speed": 3, "grip": 4, "stability": 2}, "tune": {"torque": 1.3, "spin": 1.15, "grip": 0.35},
	},
	"trail": {
		"name": "Trail Pickup", "price": 5200, "upgrade_base": 240, "base": "pickup", "hue": 70.0, "min_level": 4,
		"blurb": "A lighter pickup with a stronger engine. Fast on rough ground.",
		"stats": {"speed": 4, "grip": 4, "stability": 3}, "tune": {"torque": 1.2, "spin": 1.1},
	},
	"hauler": {
		"name": "Heavy Hauler", "price": 0, "upgrade_base": 300, "base": "pickup", "hue": 180.0, "gearbox": "auto",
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
		"name": "Sky King", "price": 0, "upgrade_base": 450, "base": "monster", "hue": 250.0, "gearbox": "auto",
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
		"name": "Ghost Coupe", "price": 0, "upgrade_base": 600, "base": "supercar", "hue": 70.0, "gearbox": "auto",
		"reward": "marathon",
		"blurb": "The fastest car in the game. Win it by driving 5000 meters in one run.",
		"stats": {"speed": 5, "grip": 5, "stability": 3}, "tune": {"torque": 1.35, "spin": 1.25, "grip": 0.5},
	},
}
const ENGINE_PITCH := {"hatchback": 1.05, "pickup": 0.92, "monster": 0.8, "supercar": 1.18,
	"zip": 1.2, "rally": 1.1, "trail": 0.95, "hauler": 0.85, "crusher": 0.75, "skyking": 0.7, "flame": 1.25, "ghost": 1.3}
## Which recorded engine set each car uses (see EngineBank.SETS).
const ENGINE_SET := {"hatchback": "a", "zip": "c", "rally": "b", "pickup": "d", "trail": "e", "hauler": "d",
	"monster": "a", "crusher": "d", "skyking": "e", "supercar": "b", "flame": "c", "ghost": "e"}
const VEHICLE_ORDER: Array[String] = ["hatchback", "zip", "rally", "pickup", "trail", "hauler", "monster", "crusher", "skyking", "supercar", "flame", "ghost"]

## gravity in px/s^2 (100 px = 1 m); friction is the ground's surface friction.
const STAGES := {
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
}
const STAGE_ORDER: Array[String] = ["meadow", "emerald", "desert", "canyon", "arctic", "tundra", "moon", "mars", "volcano", "storm"]


## Coins needed to go from `level` to `level + 1`.
static func upgrade_cost(vehicle_id: String, level: int) -> int:
	var base: int = VEHICLES[vehicle_id]["upgrade_base"]
	return int(roundf(base * pow(UPGRADE_GROWTH, level) / 10.0)) * 10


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
const CHALLENGES := {
	"first_km": {"name": "First kilometer", "text": "Drive 1000 meters in one run.", "metric": "distance", "target": 1000, "reward": {"coins": 500}},
	"trickster": {"name": "Trickster", "text": "Land 5 tricks in one run.", "metric": "tricks", "target": 5, "reward": {"coins": 800}},
	"bonus_hunter": {"name": "Bonus hunter", "text": "Collect 5 super bonuses in one run.", "metric": "bonuses", "target": 5, "reward": {"car": "hauler"}},
	"rich_run": {"name": "Rich run", "text": "Earn 1000 coins in one run.", "metric": "coins", "target": 1000, "reward": {"coins": 1500}},
	"desert_run": {"name": "Desert crossing", "text": "Drive 1500 meters in the Desert.", "metric": "distance", "target": 1500, "stage": "desert", "reward": {"coins": 1200}},
	"arctic_run": {"name": "Ice road", "text": "Drive 1500 meters in the Arctic.", "metric": "distance", "target": 1500, "stage": "arctic", "reward": {"coins": 2000}},
	"moon_master": {"name": "Moon master", "text": "Drive 2000 meters on the Moon.", "metric": "distance", "target": 2000, "stage": "moon", "reward": {"car": "skyking"}},
	"marathon": {"name": "Marathon", "text": "Drive 5000 meters in one run.", "metric": "distance", "target": 5000, "reward": {"car": "ghost"}},
	"storm_survivor": {"name": "Storm survivor", "text": "Drive 1000 meters on Storm Ridge.", "metric": "distance", "target": 1000, "stage": "storm", "reward": {"coins": 5000}},
}
const CHALLENGE_ORDER: Array[String] = ["first_km", "trickster", "bonus_hunter", "rich_run", "desert_run", "arctic_run", "moon_master", "marathon", "storm_survivor"]
