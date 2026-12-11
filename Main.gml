// Bountiful Spawns
// Every time Forager naturally spawns a resource, spawn a few more alongside it,
// so islands refill faster.
//
// How it works:
//   The game periodically spawns resources on free land and fires OnResourceSpawn.
//   We hook that event and call ResourceSpawn(ResourceSnapshot(), ...) for extras,
//   so *when* and *where* things spawn is still decided by the game's own rules.
//   Once the game's resource cap is reached, natural spawns stop and so do ours.
//
// In-game commands (press t to open the console):
//   /bsberry <n>   extra berry bushes per natural spawn (0-20)
//   /bsextra <n>   extra generic natural spawns per natural spawn (0-20)
//   /bsbudget <n>  max extra spawns per system step (guards island purchases)
//   /bsstatus      print current settings
//   /bsgrow <n>    spawn n berry bushes right now (flagged as a cheat command)

#define Main
// ---- Defaults: values reset to these on recompile / game restart ----
global.bsBerryExtra  = 1; // extra berry bushes (Spawn.Bush) per natural spawn
global.bsRandomExtra = 1; // extra generic natural spawns per natural spawn
global.bsBudgetMax   = 4; // max extra spawns per system step (~1/3 s)

global.bsBudget   = global.bsBudgetMax;
global.bsSpawning = false; // our own spawns fire OnResourceSpawn too; guard against recursion
global.bsTotal    = 0;

CommandCreate("bsberry", false, ScriptWrap(BsCmdBerry), "count");
CommandCreate("bsextra", false, ScriptWrap(BsCmdExtra), "count");
CommandCreate("bsbudget", false, ScriptWrap(BsCmdBudget), "count");
CommandCreate("bsstatus", false, ScriptWrap(BsCmdStatus));
CommandCreate("bsgrow", true, ScriptWrap(BsCmdGrow), "count");

Trace("[Bountiful Spawns] loaded");
BsPrintStatus();

#define OnSystemStep
// Refill the budget each system step. Buying an island fires a burst of
// OnResourceSpawn events; the budget keeps that from flooding the island or lagging.
global.bsBudget = global.bsBudgetMax;

#define OnResourceSpawn(inst)
if (global.bsSpawning) exit;
if (!instance_exists(objPlayer)) exit;
if (global.bsBudget <= 0) exit;

global.bsSpawning = true;

var _i;
for (_i = 0; _i < global.bsBerryExtra; _i++) {
	if (global.bsBudget <= 0) break;
	BsSpawnOne(Spawn.Bush);
	global.bsBudget -= 1;
}
for (_i = 0; _i < global.bsRandomExtra; _i++) {
	if (global.bsBudget <= 0) break;
	BsSpawnOne(undefined);
	global.bsBudget -= 1;
}

global.bsSpawning = false;

#define BsSpawnOne(type)
// Fresh snapshot per spawn so two extras never land on the same tile.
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

#define BsParseCount(args, fallback)
if (!is_array(args)) return fallback;
if (array_length(args) < 1) return fallback;
var _s = string_digits(string(args[0]));
if (string_length(_s) == 0) return fallback;
return clamp(real(_s), 0, 20);

#define BsPrintStatus
Trace("[Bountiful Spawns] berry +" + string(global.bsBerryExtra)
	+ ", random +" + string(global.bsRandomExtra)
	+ " per natural spawn, budget " + string(global.bsBudgetMax)
	+ "/step, extra spawned so far: " + string(global.bsTotal));

#define BsCmdBerry(args)
global.bsBerryExtra = BsParseCount(args, global.bsBerryExtra);
BsPrintStatus();

#define BsCmdExtra(args)
global.bsRandomExtra = BsParseCount(args, global.bsRandomExtra);
BsPrintStatus();

#define BsCmdBudget(args)
global.bsBudgetMax = max(1, BsParseCount(args, global.bsBudgetMax));
global.bsBudget = global.bsBudgetMax;
BsPrintStatus();

#define BsCmdStatus(args)
BsPrintStatus();

#define BsCmdGrow(args)
if (!instance_exists(objPlayer)) exit;
var _n = BsParseCount(args, 5);
var _before = global.bsTotal;
global.bsSpawning = true;
var _i;
for (_i = 0; _i < _n; _i++) {
	BsSpawnOne(Spawn.Bush);
}
global.bsSpawning = false;
Trace("[Bountiful Spawns] grew " + string(global.bsTotal - _before) + " berry bush(es)");
