---@type GearModManifest
return {
    id = 'weapon-veils',
    name = 'Weapon veils (example)',
    version = '0.1.0',
    author = 'Sacred Gear',
    description = 'An example of effects on the models of weapons (gear.pfx.item_effect): a Darkness Sword in a black veil, an Iceblade in a frost veil, a Blood Whip trailing red mist '
        .. 'and a Poison Bow in green mist. The effects run along the weapon through every swing and are seen by the other players in a network game. '
        .. 'The key drops the four weapons at your feet.',
    keys = {
        {id = 'give', label = 'Drop the four veil weapons at your feet', default = 'ctrl+shift+v'},
    },
    config = {},
}
