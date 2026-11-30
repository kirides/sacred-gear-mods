# Item effects (example)

![Thunder around the wielder of the Thunderbringer](../images/item-effects-thunderbringer.jpg)

An example of what Sacred Gear's `gear.pfx.bind` makes possible: particle effects on items and heroes, like the game's own fire weapons but defined by a mod.

- **Thunderbringer**, a unique warhammer (item type 6180, a copy of the dwarf warhammer), has thunder on its own model: sparks and flashes at the grip that move with the hammer, in anyone's hand or lying on the ground, like the game's fire swords.
- **Pest Lord**, a four piece set (types 6181 to 6184, copies of Daemonia armour pieces): two pieces give poison resistance, all four add poison damage and a **green poison mist that follows the hero**.

![The Pest Lord mist around a creature with all four pieces](../images/item-effects-pest-lord.jpg)

Press **Ctrl+Shift+F** (rebindable in the mod manager) to drop the five items at your feet. Nothing is saved for the hammer: its effect is drawn with the item, so it is there whenever the hammer is, after every load, and other players see it (the mod has to run on every computer). The set's mist belongs to the hero while four pieces are worn: it comes back after loading, goes when a piece is taken off, and the other players see it on your hero.

## How it is made

```lua
gear.pfx.emitter({id = 7402, texture = 'PARTICLE_GLOW01.TGA', rate = 45, life = {0.15, 0.4}, spread = 180, radius = 14, color_start = 0xE0F0FF, color_end = 0x3050FF})
gear.pfx.item_effect({id = 'thunder', item = 6180, emitter = 7402})
gear.sets.define({id = 'pest-lord', pieces = {6181, 6182, 6183, 6184}, bonuses = {[4] = {stats = {resist_poison = 60}, pfx = {emitter = 7401, height = 10}}}})
```

The mist uses a picture of its own (`textures/mist.png`). The hammer's emitters sit at the model's root bone (a plain warhammer has no `weapon_fx` bones) at offsets along the shaft in the model's own axes, so bolts and sparks stay on the hammer through a swing; the set's mist is a point at the hero's position. How it works, the multiplayer rules and the limits: [Sacred Bild's docs/GearPfx.md](https://github.com/kirides/sacred-bild/blob/main/docs/GearPfx.md#effects-on-items-and-heroes-attach-and-bind). Needs a Sacred Gear with `gear.pfx.bind` (0.21.0 or newer).

Test: `src/item-effects_selftest` (`-gear-mods=item-effects,item-effects_selftest`).
