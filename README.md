# ⛽ Leonida Fuel

**Refuel boats, helicopters and planes in GTA VI story mode.** Call a fuel truck at an airfield, fill up on a helipad, moor at a boat pump, or get emergency fuel when you are stranded.

![Leonida Fuel: a mechanic with a hose, the fuel truck and a helicopter](images/cover.jpg)

### [⬇ Download the latest version](https://github.com/Paradox101/leonida-fuel/releases/latest)

## Features

![Overview of all features](images/features.jpg)

### 🚁 Helicopters and planes
- **Fuel truck at airfields.** It finds its way around buildings and parked vehicles, with a trailer that swings through the bends. If it can't reach you, the ground crew brings a hose.
- **A mechanic who does the work.** The driver gets out, walks to your aircraft with the nozzle, refuels it with pump sound and drives off again. A real hose unrolls from the reel on the trailer, and rolls up again afterwards. Big planes work too.
- **Helipads and rooftops.** Land your helicopter and refuel on the spot.
- **Fuel matters.** A full tank lasts about 30 minutes at cruise speed. Hovering, descending and idling use fuel too.

### 🛥️ Boats
- **Boat pumps** at marina docks, for yachts and small boats. See [how to refuel a boat](#refuel-a-boat).
- **Works with [Leonida Yachts](https://github.com/Paradox101/leonida-yachts).** It remembers the tank of your yacht, and your captain can refuel.

### 🗺️ Everywhere
- **In your language.** The mod follows the language of the game, in all 13 languages GTA VI has. See [languages](#languages).
- **You choose how much:** a full tank, half, $100 or $250. You only pay for what goes in, from your bank account.
- **Repairs.** Fix your damaged boat, helicopter or plane where you can refuel. You pay for the damage. See [repairs](#repairs).
- **Low fuel warnings** at 20% and 10%, with the nearest place to refuel. All known fuel spots then show on your map.
- **Emergency fuel** at 5% or less, when there is no pump around. Expensive, and just enough to reach the next one.

![The mechanic refuels a helicopter](images/mechanic-refueling.jpg)

![The hose runs from the reel on the trailer to the helicopter](images/hose-from-the-reel.jpg)

![Refueling a big plane](images/jumbo-refueling.jpg)

## Install

**You need:** GTA VI story mode 1.0.2.1 and **[VISE Luau](https://github.com/letilav0/VISE/releases)**. Leonida Fuel does not work without VISE.

1. **Back up your save** and close the game.
2. **Download** `leonida-fuel-0.2.4.zip` from the [latest release](https://github.com/Paradox101/leonida-fuel/releases/latest) and unpack it. Want to check the download? Each release lists its SHA-256. Compare it with the output of `Get-FileHash leonida-fuel-0.2.4.zip` in PowerShell.
3. **Find your VISE folder.** That is the folder with `vise.log` in it.
   - Tequila Native: the `native` folder inside your game folder.
   - Other launchers: usually the folder of the program that starts the game.
   - No `vise.log` anywhere? Install [VISE](https://github.com/letilav0/VISE/releases) and start the game once.
4. **Copy the `scripts` and `plugins` folders** from the `native` folder in the zip into your VISE folder. Merge the folders if Windows asks.
5. **Start story mode.** Land on a helipad or at an airfield with some fuel missing, and stand still. The refuel button appears at the bottom right.

It should look like this:

```
Your VISE folder
├─ vise.log
├─ plugins
│  └─ leonida-hose.asi
└─ scripts
   ├─ brandstof.luau
   ├─ brandstof_geluid
   │  └─ 2 sound files
   └─ lib
      ├─ brandstof_basis.luau
      ├─ brandstof_boot.luau
      └─ ... (16 files that start with brandstof_)
```

**Other ports:** the mod only uses VISE, so it should work on every port that VISE supports. It has only been tested on Tequila Native. On a Linux build without Wine or Proton the hose does not work, the rest should.

`leonida-hose.asi` only draws the hose. Leave it out if you don't want a plugin: everything else works without it. Its source code is in [`plugin`](https://github.com/Paradox101/leonida-fuel/tree/main/plugin).

> [!IMPORTANT]
> **Using Yacht Life: Extended?** It is now called [Leonida Yachts](https://github.com/Paradox101/leonida-yachts/releases/latest). Install that over it: versions before 0.0.5 keep their own refueling on, so you would get two buttons and could pay twice.

**Update:** close the game and copy the new `scripts` and `plugins` folders over the old ones. Copy both: the hose only works when the scripts and the plugin are from the same version. This resets your settings in `brandstof.luau`, so note your changes first.

**Remove:** delete `scripts\brandstof.luau`, the folder `scripts\brandstof_geluid`, all `brandstof_` files in `scripts\lib`, and `plugins\leonida-hose.asi`.

## Controls

| Action | Keyboard | Controller |
| --- | --- | --- |
| Refuel, repair, call or cancel the fuel truck, emergency fuel | The key shown on screen | **A** (cross) |
| Change the amount, or choose repair | **Left arrow** | **D-pad left** |

With a controller, the game hides the amount button while a boat is docked. You can still fill up there, or press the refuel button again to stop earlier: you only pay for what went in.

Stand still to refuel. A yacht has to be at anchor to use a pump.

## Where to refuel

![Map of 13 airfields and seaplane bases, 59 helipads and 11 marinas](images/map.svg)

### Refuel a boat

1. **Sail to a marina.** Vice Beach, Vice City and Shoeless Keys are sure to have a pump. In total 11 marinas are marked on your map: zoom in to see the icons.
2. **Stop next to a fuel pump on the dock,** within about 15 metres, or 35 metres with a yacht. Drop the anchor of a yacht.
3. **Stay at the wheel and press the button shown on screen** (A on a controller).

Pumps you pass are added to your map. Not every marina is sure to have one.

## Repairs

Stand still at an airfield, a helipad or a boat pump with a damaged vehicle. Press the amount button until it says **Choose: repair**, then press the refuel button. With a full tank the repair button appears right away.

Repairs are new and have only been tested outside the game so far. **Save before your first repair,** above all with a yacht, and [report](https://github.com/Paradox101/leonida-fuel/issues) what goes wrong.

It takes up to 10 seconds. Stop earlier or leave, and nothing is repaired or paid. There are no repairs while you are wanted.

In a docked boat with a controller the amount button is hidden. Refuel first: the repair button appears when the tank is full.

## Prices and settings

| | Default |
| --- | --- |
| Airfield | $10 per unit, at most $2500 for a tank, plus $50 for the truck |
| Helipad | $12 per unit, at most $3000 for a tank |
| Yacht | $350 to $500 for an empty tank |
| Repair | By damage, at most $750 for a boat, $1500 for a helicopter, $2500 for a plane or yacht |
| Emergency fuel | $250 plus three times the normal price, fills up to 15% |

Open `scripts\brandstof.luau` with Notepad. Changes work as soon as you save the file, also while you play. The most useful ones:

| Setting | Default | What it does |
| --- | --- | --- |
| `EXTRA_FUEL` | `1` | A full tank lasts this many times longer. `2` = twice as long, `10` = you hardly ever refuel |
| `PRICES` | `1` | All prices times this. `0.5` = half price, `0` = free |
| `WARNINGS` | `true` | Messages when you are low on fuel |
| `MAP_WHEN_LOW` | `true` | All fuel spots on the map when you are low on fuel |
| `EMERGENCY_FUEL` | `true` | Emergency fuel when you are stranded |
| `REPAIR` | `true` | Repairs where you can refuel. The prices are in `REPAIR` under boats and aircraft |
| `REPAIR_SECONDS` | `10` | How long the repair of a wreck takes. Less damage is faster |
| `VOLUME` | `0.7` | Sound of the mechanic and the pump, `0` to `1` |
| `LANGUAGE` | `"AUTO"` | The language of the game, or always the one you pick here |
| `BUTTON` | `"AUTO"` | The refuel button. Or pick `"RIGHT"` (D-pad right), `"X"`, `"A"`, `"B"` or `"Y"`. Those can stay hidden in a docked boat |
| `FUEL_TRUCK` | `true` | `false`: refuel at once at airfields, without the truck |
| `MECHANIC`, `HOSE` | `true` | The driver gets out, and the hose |
| `TRUCK_SECONDS` | `20` | How long refueling with the truck takes |
| `MINUTES` | `30` | How long a full aircraft tank lasts at cruise speed |
| `HELI_USE`, `PLANE_USE` | | Fuel use while hovering, gliding and idling |
| `YACHT_USE`, `SMALL_BOAT_USE` | `1/3`, `1` | Fuel use of boats, as part of the normal use |
| `MAP_PUMPS` | `true` | Boat pumps and marinas on the map |

## Languages

The mod uses the language of the game and switches along when you change it. To always use one language, set `LANGUAGE` to one of these codes:

`en` English, `fr` French, `de` German, `it` Italian, `es` Spanish (Spain), `mx` Spanish (Mexico), `br` Portuguese (Brazil), `pl` Polish, `ru` Russian, `ko` Korean, `ja` Japanese, `zh` Chinese (simplified), `zht` Chinese (traditional)

The translations have not been checked by native speakers yet. Found a mistake? All words are in `scripts\lib\brandstof_woorden.luau`. Change it there, or [open an issue](https://github.com/Paradox101/leonida-fuel/issues).

If you pick Russian, Korean, Japanese or Chinese while the game is in another language, the game may not be able to show the letters. In Korean, Japanese and Chinese the text on the black screen of emergency fuel stays in English.

## Not working?

- **No button?** Stand completely still for a few seconds. With a nearly full tank there is no button either.
- **Still nothing?** Look in `vise.log` for lines with `[Leonida Fuel]`. You should see `0.2.4 loaded`. If not, check that the files are in the folders shown above.
- **No hose?** Check that `leonida-hose.asi` is in `plugins` and restart the game: plugins only load at the start.
- **Wrong language?** Look in `vise.log` for the line with `[Leonida Fuel] language:`, and add it to your report. You can set `LANGUAGE` yourself in the meantime.
- **Fuel jumps up and down?** Another mod may be changing it too. Set `REAL_FUEL = false` in the settings.
- **Found a bug?** [Open an issue](https://github.com/Paradox101/leonida-fuel/issues) and add the `[Leonida Fuel]` lines from the log.

This is an early version, tested on one PC and mostly with a helicopter. Of the planes, the mechanic has only been tested with a few, including a very large one. Not every marina on the map is sure to have a pump.

## Credits and license

Leonida Fuel is made by [Paradox101](https://github.com/Paradox101) and licensed under the [GNU General Public License v3.0](LICENSE): you may use, change and share it, as long as changed versions you publish stay open source under the same license.

Helipad locations by [GTA6MAP.IO](https://gta6map.io), used with permission. Airfield and marina locations by [gtadb.org](https://map.gtadb.org), CC BY 4.0. See [CREDITS.md](CREDITS.md).

GTA VI belongs to Rockstar Games. This is a free fan project and is not affiliated with Rockstar Games or Take-Two.
