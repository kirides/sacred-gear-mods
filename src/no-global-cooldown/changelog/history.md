## v1.1.1 (2026-12-03)

- Fixed: an art or spell could get a cooldown far shorter than its own: where the game adds a cooldown in parts, only the last part was kept.
- Fixed: it could also get one longer than its maximum, counting what another art still had left. Each art now cools down on its own time and never longer than its own maximum.
- Fixed: when the game refreshes all cooldowns, all your arts and spells are refreshed again, not only the one in use.

## v1.1.0 (2026-12-01)

- New: setting "Separate cooldowns for": all combat arts and spells (as before), or buffs and auras only, so attack arts of the same group keep sharing their cooldown as in the game while buffs get one of their own.

## v1.0.0 (2026-11-29)

- First release: every combat art and spell keeps its own cooldown, so using one no longer puts the others of its group on cooldown.
