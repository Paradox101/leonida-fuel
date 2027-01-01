# Changelog

## 0.2.4 (2027-01-01)

- New: repair your damaged boat, helicopter or plane where you can refuel. You pay for the damage
- Known: repairs have only been tested outside the game so far. Save before you repair, above all with a yacht
- New settings `REPAIR` and `REPAIR_SECONDS`
- New: the mod follows the language of the game, in all 13 languages of GTA VI: English, French, German, Italian, Spanish (Spain and Mexico), Brazilian Portuguese, Polish, Russian, Korean, Japanese and Chinese (simplified and traditional)
- New setting `LANGUAGE` to always use one language

## 0.2.3 (2027-01-01)

- Fixed: with a controller the refuel button did not show in a docked boat, and it was on the button that also gets you out of the vehicle (issue 1). It is now on A (cross)
- New setting `BUTTON` to pick another refuel button
- Boats: the stop button ignores the first second, as it already did for aircraft
- Known: with a controller the amount button stays hidden in a docked boat

## 0.2.2 (2026-12-31)

- The hose now lies where the mechanic really walked, also when they have to go around something
- The mechanic wears a high-vis vest and ear protection

## 0.2.1 (2026-12-31)

- Fixed: the fuel truck could be called from houses and roads around an airfield. Airfields now have their real outline instead of a circle

## 0.2.0 (2026-12-31)

- New hose: one hose that unrolls from the reel on the trailer, lies in natural curves and rolls up again when the mechanic walks back. Needs the new `leonida-hose.asi`
- New fuel truck with a real tow hitch. The trailer is now properly hitched to it
- Big planes: the truck drives under the wing and stops close to the plane, and the mechanic walks up to it
- The fuel truck uses roads, runways and taxiways where it can, and avoids low obstacles
- Fixed: no route for the fuel truck next to a very large plane
- Fixed: the hose slowly faded in while it was unrolled

## 0.1.0 (2026-12-30)

- New: the driver of the fuel truck gets out, takes the nozzle, refuels your aircraft with pump sound and drives off again
- New: a real hose that lies on the ground from the trailer to the nozzle, with the optional plugin leonida-hose.asi
- The fuel truck finds its way around buildings, fences and parked vehicles, takes the bends slower, and backs up and tries again when it gets stuck
- The trailer swings behind the truck like a real one
- The fuel truck takes about 20 seconds to refuel, whatever the amount (`TRUCK_SECONDS`)
- New settings: `EXTRA_FUEL` for a tank that lasts longer, `PRICES` to make everything cheaper, dearer or free, and switches for the truck, warnings, map icons, emergency fuel and sound
- The stop button ignores the first second, so one press no longer starts and stops

## 0.0.2 (2026-12-30)

- Fixed: refueling some planes cost more than a million dollars, because the game counts their tank in hundreds of thousands. A full plane tank now costs $2500 at most at an airfield, and such boats $500 at most

## 0.0.1 (2026-12-30)

First release: refueling for boats, helicopters and planes, a fuel truck at airfields, emergency fuel and longer, more even fuel use for aircraft.
