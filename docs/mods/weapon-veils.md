# Weapon veils (example)

Four weapons of the mod's own, each with an effect along its model that follows the weapon through every swing (`gear.pfx.item_effect`, see Sacred Bild's docs/GearPfx.md):

- **Darkness Sword**: a black veil with dark violet sparks (a copy of a long sword).
- **Iceblade**: a frost veil with glints (a copy of a sword).
- **Blood Whip**: red mist along the lash. The game has no plain whip model (the Seraphim whip draws its own lash), so this one is a spear model, which hangs straight down in the hand.
- **Poison Bow**: green mist around the bow (a copy of a long bow).

Press **Ctrl+Shift+V** to drop the four weapons at your feet. Needs a Sacred Gear with `gear.pfx.item_effect` (0.21.0 or newer). The effects are drawn with the item, so nothing is saved and other players see them (the mod has to run on every computer).

How the placement works: an item effect's `offset` is in the frame of the weapon bone the item is held by. In that frame the swords and the bow run along z (a sword's blade along -z from the grip, a bow centred on the grip), the spear along +x; find the axis of another model by putting a coloured emitter on each half axis. Test: `src/weapon-veils_selftest`.
