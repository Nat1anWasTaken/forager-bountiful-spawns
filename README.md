# Bountiful Spawns

A Forager mod that makes resources (especially berry bushes) spawn faster.

Every time the game naturally spawns a resource, the mod spawns a few extras alongside it via the official modding API (`OnResourceSpawn` → `ResourceSpawn(ResourceSnapshot(), …)`). Timing and placement still follow the game's own rules, and when the game's resource cap is reached, the extras stop too.

## Defaults

| Setting | Default | Meaning |
| --- | --- | --- |
| `bsBerryExtra` | 1 | extra berry bushes (`Spawn.Bush`) per natural spawn |
| `bsRandomExtra` | 1 | extra generic natural spawns per natural spawn |
| `bsBudgetMax` | 4 | max extras per system step (~1/3 s), so buying an island doesn't flood it |

Change the defaults at the top of `#define Main` in `Main.gml`.

## Commands

Press `t` in game to open the console.

| Command | Effect |
| --- | --- |
| `/bsberry <n>` | set extra berry bushes per natural spawn (0–20) |
| `/bsextra <n>` | set extra generic spawns per natural spawn (0–20) |
| `/bsbudget <n>` | set the per-step budget |
| `/bsstatus` | print current settings and how many extras have spawned |
| `/bsgrow <n>` | spawn `n` berry bushes right now (cheat command) |

Settings changed by command reset on recompile or game restart.

## Install

This folder is the mod. Put it at `%LOCALAPPDATA%\Forager\mods\BountifulSpawns\`, then in Forager's main menu open the modding menu, switch the mod from **OFF** to **ON**, and press **COMPILE**. If it does nothing, check `%LOCALAPPDATA%\Forager\error.log`.

## License

MIT. See [LICENSE](LICENSE).
