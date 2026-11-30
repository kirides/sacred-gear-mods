# Item effects (example)

![Thunder around the wielder of the Thunderbringer](../images/item-effects-thunderbringer.jpg)

An example of what Sacred Gear's `gear.pfx.bind` makes possible: particle effects on items and heroes, like the game's own fire weapons but defined by a mod.

- **Thunderbringer**, a unique warhammer (item type 6180, a copy of the dwarf warhammer), crackles with thunder around whoever wears it, for as long as it is worn.
- **Pest Lord**, a four piece set (types 6181 to 6184, copies of Daemonia armour pieces): two pieces give poison resistance, all four add poison damage and a **green poison mist that follows the hero**.

![The Pest Lord mist around a creature with all four pieces](../images/item-effects-pest-lord.jpg)

Press **Ctrl+Shift+F** (rebindable in the mod manager) to drop the five items at your feet. The effects belong to the worn items, not to the savegame: they are back after loading, go when the item is taken off, and in a network game the other players see them on your hero (the mod has to run on every computer).

## How it is made

```lua
gear.pfx.emitter({id = 7402, texture = 'PARTICLE_GLOW01.TGA', rate = 45, life = {0.15, 0.4}, spread = 180, radius = 14, color_start = 0xE0F0FF, color_end = 0x3050FF})
gear.pfx.bind({id = 'thunderbringer', emitter = 7402, height = 55, item = 6180, who = 'all'})
gear.sets.define({id = 'pest-lord', pieces = {6181, 6182, 6183, 6184}, bonuses = {[4] = {stats = {resist_poison = 60}, pfx = {emitter = 7401, height = 10}}}})
```

The mist uses a picture of its own (`textures/mist.png`). The emitter is a point at the creature's position, `height` above it, so it surrounds the wielder and does not follow the blade through a swing. How it works, the multiplayer rules and the limits: [Sacred Bild's docs/GearPfx.md](https://github.com/kirides/sacred-bild/blob/main/docs/GearPfx.md#effects-on-items-and-heroes-attach-and-bind). Needs a Sacred Gear with `gear.pfx.bind` (0.21.0 or newer).

Test: `src/item-effects_selftest` (`-gear-mods=item-effects,item-effects_selftest`).
