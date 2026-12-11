# Bountiful Spawns

A Forager mod that makes things on your islands spawn faster, following the game's own spawn rules.

- **Passive:** every time the game naturally spawns a resource, the mod runs a few more natural spawns through the same path the official modding API exposes (`OnResourceSpawn` → `ResourceSpawn(ResourceSnapshot())`). What appears and where is still decided by the game, and when the game's resource cap is reached, the extras stop too.
- **Spawn wave hotkey (default `G`):** runs several natural spawns at once, plus a few mobs, and prints what came out in the console.

Mobs are an approximation: the modding API has no natural mob spawn call, so the mod borrows a legal tile from the game's natural placement and puts a mob type that currently lives in your world (any non-boss critter or enemy near you) there. If no mobs are nearby, the wave skips mobs.

## Defaults

| Setting | Default | Meaning |
| --- | --- | --- |
| `bsRandomExtra` | 2 | extra natural spawns per natural spawn |
| `bsBerryExtra` | 0 | extra berry bushes (`Spawn.Bush`) per natural spawn |
| `bsBudgetMax` | 4 | max passive extras per system step (~1/3 s), so buying an island doesn't flood it |
| `bsWaveRes` | 10 | natural spawns per hotkey press |
| `bsWaveMobs` | 3 | mobs per hotkey press |
| `bsKey` | `G` | spawn wave hotkey |

Change the defaults at the top of `#define Main` in `Main.gml`.

## Commands

Press `t` in game to open the console.

| Command | Effect |
| --- | --- |
| `/bsextra <n>` | extra natural spawns per natural spawn (0–20) |
| `/bsberry <n>` | extra berry bushes per natural spawn (0–20) |
| `/bsbudget <n>` | per-step budget for passive extras |
| `/bswave <n>` | natural spawns per hotkey press (0–50) |
| `/bswavemobs <n>` | mobs per hotkey press (0–20) |
| `/bskey <key>` | set the hotkey: a letter (`g`), `f1`–`f12`, or `off` |
| `/bsstatus` | print current settings and how many extras have spawned |
| `/bsgrow <n>` | spawn `n` berry bushes right now (cheat command) |

The hotkey also fires if you type that letter while the console is open, so commands containing `g` (like `/bsgrow`) trigger a wave. Rebind with `/bskey f7` if that gets in the way.

Settings changed by command reset on recompile or game restart.

## Install

This folder is the mod. Put it at `%LOCALAPPDATA%\Forager\mods\BountifulSpawns\`, then in Forager's main menu open the modding menu, switch the mod from **OFF** to **ON**, and press **COMPILE**. If it does nothing, check `%LOCALAPPDATA%\Forager\error.log`.

## License

MIT. See [LICENSE](LICENSE).
