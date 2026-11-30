## v0.4.0 (2026-11-30)

- New: the scroll works in network games (LAN, open net): the portal is yours and the other players see its creature. It no longer refuses with 'single player only' (only with no game running or in Closed Net).

## v0.3.0 (2026-11-28)

- Improved: the Town Portal item now looks like a scroll (the model and inventory icon of a game scroll) and takes one grid cell and is called the Town Portal Scroll / Stadtportal-Schriftrolle. It is used as before: a right click in the backpack or the `Ctrl+Shift+T` key. Items you already had keep working and take the new look.
- New: the scroll has a picture of its own (a blue wax seal and ribbon, `textures/scroll.png`; `scroll-template.png` is the game's original to draw your own on). Shown with SacredBild 0.5.0 on any renderer (Direct3D 9, NVRHI on Direct3D 12 and Vulkan); otherwise the game's own scroll look.
- Needs Sacred Gear 0.18.0 or newer (for the item's look).

## v0.2.0 (2026-11-28)

- Fixed: merchants now stock the Town Portal Potion. The game's shop refuses item types from 0x2000, so the potion's type id moved to 6150 (a potion made earlier with id 16000 no longer exists).
- Fixed: a missing `custom_teleports.lua` no longer fills the log; the file is read once when the mod starts (switch the mod off and on, or restart, after editing it).
- Improved: the portal NPC shows the game's talk cursor when the mouse is over it (needs Sacred Gear 0.17.0).

## v0.1.0 (2026-11-27)

- New: the Town Portal Potion, an item of its own. Drinking it (from the backpack or with the `Ctrl+Shift+T` key) saves where you stand and opens the list of the game's teleport portals you have found, as a window for the mouse, the keys and the controller.
- New: picking a portal takes you there, uses the potion up and opens a portal of its own beside you; talking to it and stepping through takes you back to the spot you left and closes it.
- New: merchants that sell potions may stock it (settings: chance and number); the potion does nothing while enemies are near (a setting).
- New: the spot and the portal are kept with the savegame.
- New: points of your own in the list: add the spot where you stand under a name and remove it again in the window (`Ctrl+Shift+P`), or list points in an optional `custom_teleports.lua`.
- Needs Sacred Gear 0.16.0 or newer (for the potion's item type).
