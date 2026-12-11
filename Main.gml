// Bountiful Spawns
// Makes things on your islands spawn faster, following the game's own spawn rules.
//
// 1. Passive: every time Forager naturally spawns a resource (OnResourceSpawn), spawn a few
//    more through the same natural path, ResourceSpawn(ResourceSnapshot()). What appears and
//    where is still decided by the game, and once its resource cap is reached, we stop too.
//    The extras are queued and spawned on the next system step, never inside the event.
// 2. Spawn wave hotkey (default G): run several natural spawns at once, plus a few mobs.
//    The modding API has no "natural mob spawn" call, so mobs are approximated: a legal tile
//    is picked by the game's natural resource placement, and a mob type that currently lives
//    in your world (any non-boss critter or enemy near you) is placed there.
//
// In-game commands (press t to open the console):
//   /bsextra <n>     extra natural spawns per natural spawn (0-20)
//   /bsberry <n>     extra berry bushes per natural spawn (0-20)
//   /bsbudget <n>    max passive extras per system step (guards island purchases)
//   /bswave <n>      natural spawns per hotkey press (0-50)
//   /bswavemobs <n>  mobs per hotkey press (0-20)
//   /bskey <key>     hotkey: a letter (g), f1-f12, or off
//   /bsstatus        print current settings
//   /bsgrow <n>      spawn n berry bushes right now (flagged as a cheat command)

#define Main
// ---- Defaults: values reset to these on recompile / game restart ----
global.bsRandomExtra = 2;  // extra natural spawns per natural spawn
global.bsBerryExtra  = 0;  // extra berry bushes (Spawn.Bush) per natural spawn
global.bsBudgetMax   = 4;  // max passive extras per system step (~1/3 s)
global.bsWaveRes     = 10; // natural spawns per hotkey press
global.bsWaveMobs    = 3;  // mobs per hotkey press
global.bsKey         = ord("G"); // -1 disables the hotkey
global.bsKeyName     = "G";

global.bsPendingExtra = 0;     // natural extras queued by OnResourceSpawn, spawned in OnSystemStep
global.bsPendingBerry = 0;     // berry extras queued the same way
global.bsSpawning     = false; // our own spawns fire OnResourceSpawn too; guard against recursion
global.bsTotal        = 0;
global.bsWaveCooldown = 0;

CommandCreate("bsextra", false, ScriptWrap(BsCmdExtra), "count");
CommandCreate("bsberry", false, ScriptWrap(BsCmdBerry), "count");
CommandCreate("bsbudget", false, ScriptWrap(BsCmdBudget), "count");
CommandCreate("bswave", false, ScriptWrap(BsCmdWave), "count");
CommandCreate("bswavemobs", false, ScriptWrap(BsCmdWaveMobs), "count");
CommandCreate("bskey", false, ScriptWrap(BsCmdKey), "key");
CommandCreate("bsstatus", false, ScriptWrap(BsCmdStatus));
CommandCreate("bsgrow", true, ScriptWrap(BsCmdGrow), "count");

Trace("[Bountiful Spawns] loaded");
BsPrintStatus();

#define OnSystemStep
// Spawn the extras that OnResourceSpawn queued, at most bsBudgetMax per step (~1/3 s).
// Never spawn from inside OnResourceSpawn itself: buying an island fires a burst of those
// events while the game is still placing resources, and calling ResourceSnapshot/ResourceSpawn
// in the middle of that crashed the game (access violation).
if (!instance_exists(objPlayer)) exit;
if (instance_exists(parMenu)) exit; // wait until the purchase screen is closed

var _budget = global.bsBudgetMax;
global.bsSpawning = true;
while (_budget > 0 && global.bsPendingExtra > 0) {
	BsSpawnOne(undefined);
	global.bsPendingExtra -= 1;
	_budget -= 1;
}
while (_budget > 0 && global.bsPendingBerry > 0) {
	BsSpawnOne(Spawn.Bush);
	global.bsPendingBerry -= 1;
	_budget -= 1;
}
global.bsSpawning = false;

#define OnStep
if (global.bsWaveCooldown > 0) global.bsWaveCooldown -= 1;
if (global.bsKey < 0) exit;
if (!keyboard_check_pressed(global.bsKey)) exit;
if (global.bsWaveCooldown > 0) exit;
if (!instance_exists(objPlayer)) exit;
if (instance_exists(parMenu)) exit;
global.bsWaveCooldown = 30; // ~0.5 s between waves
BsWave();

#define OnResourceSpawn(inst)
// Only queue extras here; OnSystemStep spawns them once the game has finished its own spawn.
if (global.bsSpawning) exit;
if (!instance_exists(objPlayer)) exit;

// Cap the queue at one step's budget so an island purchase burst doesn't pile up
// a long backlog (extras past the cap are dropped, same as the old per-step budget).
global.bsPendingExtra = min(global.bsPendingExtra + global.bsRandomExtra, global.bsBudgetMax);
global.bsPendingBerry = min(global.bsPendingBerry + global.bsBerryExtra,
	max(0, global.bsBudgetMax - global.bsPendingExtra));

#define BsSpawnOne(type)
// Fresh snapshot per spawn so two spawns never land on the same tile.
var _grid = ResourceSnapshot();
var _res;
if (is_undefined(type)) {
	_res = ResourceSpawn(_grid);
} else {
	_res = ResourceSpawn(_grid, type);
}
ds_grid_destroy(_grid);
if (!is_undefined(_res)) {
	global.bsTotal += 1;
}
return _res;

#define BsWave
// One "spawn wave": several natural spawns, then a few mobs on natural tiles.
// Prints what came out, e.g. "objTree x3, objRock x2 | mobs: objCow x1".
global.bsSpawning = true;

var _tally = ds_map_create();
var _i, _res;
var _resCount = 0;
for (_i = 0; _i < global.bsWaveRes; _i++) {
	_res = BsSpawnOne(undefined);
	if (!is_undefined(_res)) {
		if (instance_exists(_res)) {
			BsTally(_tally, object_get_name(_res.object_index));
			_resCount += 1;
		}
	}
}

var _mobTally = ds_map_create();
var _mobCount = 0;
var _types = BsMobTypes();
var _typeCount = array_length(_types);
if (_typeCount > 0) {
	var _spot, _sx, _sy, _sd, _obj;
	for (_i = 0; _i < global.bsWaveMobs; _i++) {
		// Borrow a legal tile from the game's natural placement, then put a mob there instead.
		_spot = BsSpawnOne(undefined);
		if (!is_undefined(_spot)) {
			if (instance_exists(_spot)) {
				_sx = _spot.x;
				_sy = _spot.y;
				_sd = _spot.depth;
				instance_destroy(_spot, false); // false: no destroy event, so no drops or XP
				global.bsTotal -= 1;
				_obj = _types[irandom(_typeCount - 1)];
				instance_create_depth(_sx, _sy, _sd, _obj);
				global.bsTotal += 1;
				BsTally(_mobTally, object_get_name(_obj));
				_mobCount += 1;
			}
		}
	}
}

global.bsSpawning = false;

var _msg = "[Bountiful Spawns] wave: " + string(_resCount) + " natural (" + BsTallyText(_tally) + ")";
if (global.bsWaveMobs > 0) {
	if (_typeCount > 0) {
		_msg += " | " + string(_mobCount) + " mobs (" + BsTallyText(_mobTally) + ")";
	} else {
		_msg += " | no mobs nearby to copy, skipped mobs";
	}
}
Trace(_msg);

ds_map_destroy(_tally);
ds_map_destroy(_mobTally);

#define BsMobTypes
// Non-boss critter and enemy types that are active (on screen or near you) right now.
var _seen = ds_map_create();
with (parCritter) {
	if (!object_is_ancestor(object_index, parBoss)) ds_map_set(_seen, object_index, true);
}
with (parEnemy) {
	if (!object_is_ancestor(object_index, parBoss)) ds_map_set(_seen, object_index, true);
}
var _types = ds_map_keys(_seen);
ds_map_destroy(_seen);
return _types;

#define BsTally(map, name)
if (ds_map_exists(map, name)) {
	ds_map_set(map, name, ds_map_find_value(map, name) + 1);
} else {
	ds_map_set(map, name, 1);
}

#define BsTallyText(map)
var _out = "";
var _keys = ds_map_keys(map);
var _i;
for (_i = 0; _i < array_length(_keys); _i++) {
	if (_out != "") _out += ", ";
	_out += string(_keys[_i]) + " x" + string(ds_map_find_value(map, _keys[_i]));
}
if (_out == "") _out = "none";
return _out;

#define BsParseCount(args, fallback, maxValue)
if (!is_array(args)) return fallback;
if (array_length(args) < 1) return fallback;
var _s = string_digits(string(args[0]));
if (string_length(_s) == 0) return fallback;
return clamp(real(_s), 0, maxValue);

#define BsPrintStatus
var _key = global.bsKeyName;
if (global.bsKey < 0) _key = "off";
Trace("[Bountiful Spawns] passive: +" + string(global.bsRandomExtra) + " natural, +"
	+ string(global.bsBerryExtra) + " berry per natural spawn (budget "
	+ string(global.bsBudgetMax) + "/step) | wave key " + _key + ": "
	+ string(global.bsWaveRes) + " natural + " + string(global.bsWaveMobs)
	+ " mobs | extra spawned so far: " + string(global.bsTotal));

#define BsCmdExtra(args)
global.bsRandomExtra = BsParseCount(args, global.bsRandomExtra, 20);
BsPrintStatus();

#define BsCmdBerry(args)
global.bsBerryExtra = BsParseCount(args, global.bsBerryExtra, 20);
BsPrintStatus();

#define BsCmdBudget(args)
global.bsBudgetMax = max(1, BsParseCount(args, global.bsBudgetMax, 50));
BsPrintStatus();

#define BsCmdWave(args)
global.bsWaveRes = BsParseCount(args, global.bsWaveRes, 50);
BsPrintStatus();

#define BsCmdWaveMobs(args)
global.bsWaveMobs = BsParseCount(args, global.bsWaveMobs, 20);
BsPrintStatus();

#define BsCmdKey(args)
// Accepts a single letter (g), a function key (f1-f12), or "off".
if (!is_array(args)) exit;
if (array_length(args) < 1) exit;
var _k = string_lower(string(args[0]));
if (_k == "off") {
	global.bsKey = -1;
} else if (string_length(_k) == 1) {
	global.bsKey = ord(string_upper(_k));
	global.bsKeyName = string_upper(_k);
} else if (string_char_at(_k, 1) == "f") {
	var _n = string_digits(_k);
	if (string_length(_n) > 0) {
		if (real(_n) >= 1 && real(_n) <= 12) {
			global.bsKey = 111 + real(_n); // vk_f1 is 112
			global.bsKeyName = string_upper(_k);
		}
	}
}
BsPrintStatus();

#define BsCmdStatus(args)
BsPrintStatus();

#define BsCmdGrow(args)
if (!instance_exists(objPlayer)) exit;
var _n = BsParseCount(args, 5, 50);
var _before = global.bsTotal;
global.bsSpawning = true;
var _i;
for (_i = 0; _i < _n; _i++) {
	BsSpawnOne(Spawn.Bush);
}
global.bsSpawning = false;
Trace("[Bountiful Spawns] grew " + string(global.bsTotal - _before) + " berry bush(es)");
