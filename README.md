# ⛽ Leonida Fuel

**Refuel boats, helicopters and planes in GTA VI story mode.** Call a fuel truck at an airfield, fill up on a helipad, moor at a boat pump, or get emergency fuel when you are stranded.

![The fuel truck refuels a helicopter at an airfield](images/fuel-truck-refueling.jpg)

### [⬇ Download the latest version](https://github.com/Paradox101/leonida-fuel/releases/latest)

## Features

### 🚁 Helicopters and planes
- **Fuel truck at airfields.** It drives up to you, fills your tank, turns around and leaves. If it can't reach you, the ground crew brings a hose.
- **Helipads and rooftops.** Land your helicopter and refuel on the spot.
- **Fuel matters.** A full tank lasts about 30 minutes at cruise speed. Hovering, descending and idling use fuel too.

### 🛥️ Boats
- **Boat pumps** for yachts and small boats. Pumps you come across are added to your map.
- **Works with [Yacht Life: Extended](https://github.com/Paradox101/yacht-life-extended).** It remembers the tank of your yacht, and your captain can refuel.

### 🗺️ Everywhere
- **You choose how much:** a full tank, half, $100 or $250. You only pay for what goes in, from your bank account.
- **Low fuel warnings** at 20% and 10%, with the nearest place to refuel. All known fuel spots then show on your map.
- **Emergency fuel** at 5% or less, when there is no pump around. Expensive, and just enough to reach the next one.

![Calling the fuel truck](images/fuel-truck-called.jpg)

## Install

**You need:** GTA VI story mode 1.0.2.1 and **VISE Luau**. Leonida Fuel does not work without VISE.

1. **Back up your save** and close the game.
2. **Download** `leonida-fuel-0.0.2.zip` from the [latest release](https://github.com/Paradox101/leonida-fuel/releases/latest) and unpack it.
3. **Copy the `native` folder** from the zip into your game folder, the one that already has a `native` folder. Choose to merge the folders if Windows asks.
4. **Start story mode.** Land on a helipad or at an airfield with some fuel missing, and stand still. The refuel button appears at the bottom right.

It should look like this:

```
Your game folder
└─ native
   └─ scripts
      ├─ brandstof.luau
      └─ lib
         ├─ brandstof_basis.luau
         ├─ brandstof_boot.luau
         └─ ... (10 files that start with brandstof_)
```

> [!IMPORTANT]
> **Using Yacht Life: Extended?** Update it to [0.0.5 or newer](https://github.com/Paradox101/yacht-life-extended/releases/latest). Older versions keep their own refueling on, so you would get two buttons and could pay twice.

**Update:** copy the new `native` folder over the old one. This resets your settings in `brandstof.luau`, so note your changes first.

**Remove:** delete `native\scripts\brandstof.luau` and all `brandstof_` files in `native\scripts\lib`.

## Controls

| Action | Keyboard | Controller |
| --- | --- | --- |
| Refuel, call or cancel the fuel truck, emergency fuel | **E** | **D-pad right** |
| Change the amount | **Left arrow** | **D-pad left** |

Stand still to refuel. A yacht has to be at anchor to use a pump.

## Where to refuel

![Map of 13 airfields and seaplane bases, 59 helipads and 11 marinas](images/map.svg)

## Prices and settings

| | Default |
| --- | --- |
| Airfield | $10 per unit, at most $2500 for a tank, plus $50 for the truck |
| Helipad | $12 per unit, at most $3000 for a tank |
| Yacht | $350 to $500 for an empty tank |
| Emergency fuel | $250 plus three times the normal price, fills up to 15% |

You can change prices, fuel use, warnings and emergency fuel at the top of `native\scripts\brandstof.luau`. Changes work as soon as you save the file.

## Not working?

- **No button?** Stand completely still for a few seconds. With a nearly full tank there is no button either.
- **Still nothing?** Look in `native\vise.log` for lines with `[Leonida Fuel]`. You should see `0.0.2 loaded`. If not, check that the files are in the folders shown above.
- **Fuel jumps up and down?** Another mod may be changing it too. Set `REAL_FUEL = false` in the settings.
- **Found a bug?** [Open an issue](https://github.com/Paradox101/leonida-fuel/issues) and add the `[Leonida Fuel]` lines from the log.

This is an early version, tested on one PC and mostly with a helicopter. Refueling a plane has not been tested in the game yet. Not every marina on the map is sure to have a pump.

## Credits

Helipad locations by [GTA6MAP.IO](https://gta6map.io), used with permission. Airfield and marina locations by [gtadb.org](https://map.gtadb.org), CC BY 4.0. See [CREDITS.md](CREDITS.md).

GTA VI belongs to Rockstar Games. This is a free fan project and is not affiliated with Rockstar Games or Take-Two.
