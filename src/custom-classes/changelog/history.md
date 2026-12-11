## v0.6.1 (2026-12-11)

- Improved: the open window costs much less frame time.

## v0.6.0 (2026-11-30)

- New: art files can carry `zones` (a patch of ground that hurts the creatures standing in it for a while) and `sentries` (a post that picks and hits enemies near it, optionally with a body of its own), started when the art is used or hits; their emitters use the new emitter timing `"when": "zone"`.
- New: in network games the computer of the caster's hero starts zones, sentries and emitters of its arts (sent as packets, every player sees them), and area buffs of an art reach every player's hero, not only party members.

## v0.5.0 (2026-11-28)

- New: custom arts can carry particle emitters: an art file lists `emitters` (a texture of the game or an image of your own, size, duration, motion, colours over life), started when the art is used or when it hits, on the caster or the victim. Needs SacredGear 0.20.0. The Sacred Class Editor makes and previews these files.

## v0.4.0 (2026-11-28)

- New: merchants can stock the runes of custom arts: `rune.shop_weight` in the art file (percent chance per stock page) and the setting "Runes in shops (%)".
- Improved: the names and descriptions of custom arts have stable text ids, so reloading the class files no longer piles up new texts.
- Under the hood: the Vampiress form check and the class bits of the rune exchange come from one helper and from `gear.world.CLASSES` instead of copies of a number table.

## v0.3.3 (2026-11-25)

- New: the mod manager offers to install the Sacred theme along with this mod (optional).

## v0.3.2 (2026-11-25)

- Fixed: The combo master window no longer covers the inventory's Backpack, Combat arts and Combos tabs. It is as tall as the game's own window again.
- Improved: Smaller rune slots, a two-row list of arts and runes, and the Create and Empty slot buttons beside the combo slots, so everything fits.

## v0.3.1 (2026-11-24)

- New: Close button in the class window's title bar.
- Improved: The Reload and Back to the game's class buttons show icons.

## v0.3.0 (2026-11-23)

- New: Custom arts can drop as runes, with their own drop chance and price.
- New: A combo master window in the game's look, for custom combos and rune exchanges.
- New: Custom arts can change the colour and textures of their particle effects.
- New: Rune drop rate and exchange fees can be set in the Mods screen.

## v0.2.1 (2026-11-21)

- No changes to this mod in this release.

## v0.2.0 (2026-11-21)

- Improved: The class window is redrawn in the game's style, with controller prompts on its buttons.

## v0.1.1 (2026-11-19)

- New: Combat arts can be copied, with their own name, description, icon and numbers.
- New: Chains of two to eight arts or spells that are used one after the other.
- New: Art copies and chains can give buffs, such as a poison debuff or a short armour boost.
- New: Battle Caster gets Venom Strike and Double Strike, then Strike and Fire at level 3.
- Improved: The class window shows the game's icons and skill names, and can be resized.
- Improved: Hero body names follow the game's language.

## v0.1.0 (2026-11-19)

- First release: heroes with a class of your own, made from skills, arts and runes.
