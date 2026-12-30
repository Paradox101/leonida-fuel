# Leonida Fuel

Paid refueling for **boats, helicopters and planes** in GTA VI story mode.

## What it does

**Helicopters and planes**
- **Airfields:** call a fuel truck. It drives up, fills your tank, turns around and leaves. When it can't reach you, the ground crew brings a hose.
- **Helipads and rooftops:** refuel a helicopter directly. 59 helipads are known, and you can save your own spots.
- **Fuel use:** a full tank lasts about 30 minutes at cruise speed. Hovering, descending and idling use fuel too.

**Boats**
- Refuel at boat pumps, with a yacht or a small boat. Pumps you find go on your map, and 11 marinas are on it from the start.
- Works with [Yacht Life: Extended](https://github.com/Paradox101/yacht-life-extended): it remembers the tank of your yacht, and the captain can refuel.

**Everywhere**
- Choose a full tank, half, $100 or $250. You pay from your bank account, only for what went in.
- Warnings at 20% and 10%, with the nearest place to refuel.
- At 20% or less, every known fuel spot is on your map.
- **Emergency fuel** when you are at 5% or less with no pump around: expensive, and just enough to reach one.

## Controls

| | Keyboard | Controller |
|---|---|---|
| Refuel, call or cancel the truck, emergency fuel | E | D-pad right |
| Change the amount | Left arrow | D-pad left |

Stand still. A yacht has to be at anchor to use a pump.

## Install

Needs GTA VI story mode 1.0.2.1 and VISE Luau.

1. Back up your save and close the game.
2. Unpack the zip.
3. In the unpacked folder, run `powershell -ExecutionPolicy Bypass -File install.ps1 -Game "C:\Path\To\Game"`.

By hand: copy what is in `scripts` to `native\scripts` in your game folder, including `lib`.

**With Yacht Life: Extended:** use 0.0.5 or newer. Older versions keep their own refueling on, so you would get two buttons and could pay twice.

**Remove:** delete `native\scripts\brandstof.luau` and the `native\scripts\lib\brandstof_*.luau` files.

## Settings

Prices, fuel use, warnings and emergency fuel are at the top of `native\scripts\brandstof.luau`. Changes work as soon as you save the file.

## Good to know

- This is an early version, tested on one PC, mostly with a helicopter. Refueling a plane has only been tested outside the game.
- The marinas come from a list of places. Not every marina is sure to have a pump.
- Another mod that changes aircraft fuel can get in the way. Set `REAL_FUEL = false` to leave fuel use to the game or that mod.

Credits are in [CREDITS.md](CREDITS.md).
