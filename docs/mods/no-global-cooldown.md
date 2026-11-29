# No global cooldown

Every combat art and spell keeps its **own** cooldown. In the game, using one combat art puts every other art of the same group on cooldown too; with this mod you can use them one after another at once.

## What you need

Sacred Gear (the `effect.add` hook) and the mod in your `mods` folder (see [Install](../Install.md)).

## How to use it

Turn the mod on in the Mods screen (**F11**). There is one setting: *Companions too* (on by default) gives your companions separate cooldowns as well.

## How it works and its limits

The game starts the cooldown of an art by adding a large negative time to every ability of its group. The mod uses Sacred Gear's `effect.add` hook (the one ReBorn uses for the same change) so that the time goes only to the art in use. Nothing in the game's code is patched, and with the mod off the game is as before.

- Only the heroes of your own computer are changed: your hero and your companions. Other players' heroes and all creatures of the AI keep the game's own cooldowns, so in a network game every computer runs its own hero's cooldowns as the game does.
- Do not run it together with ReBorn: both answer the same hook, the first one wins. The mod is marked incompatible with `reborn`, so the mod manager warns and offers to turn one off.
- The cooldown of each art itself (how long it takes before you can use that art again) is unchanged.
