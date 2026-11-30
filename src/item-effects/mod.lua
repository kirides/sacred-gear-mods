---@type GearModManifest
return {
    id = 'item-effects',
    name = 'Item effects (example)',
    version = '0.1.0',
    author = 'Sacred Gear',
    description = 'An example of effects on items and heroes (gear.pfx.bind): the unique warhammer "Thunderbringer" crackles with thunder on its own model, in a hand or on the ground, and the four pieces of the "Pest Lord" set '
        .. 'give a green poison mist that follows the hero while all four are worn. Both come back after loading a savegame and are seen by the other players in a network game. '
        .. 'The key drops the items at your feet.',
    keys = {
        {id = 'give', label = 'Drop the Thunderbringer and the four Pest Lord pieces at your feet', default = 'ctrl+shift+f'},
    },
    config = {},
}
