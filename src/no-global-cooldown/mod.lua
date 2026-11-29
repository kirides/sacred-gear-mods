---@type GearModManifest
return {
    id = 'no-global-cooldown',
    name = 'No global cooldown',
    version = '1.0.0',
    author = 'kirides',
    description = 'Every combat art and spell keeps its own cooldown: using one no longer puts the others of its group on cooldown, so you can chain them at once. For your hero and, if you like, your companions.',
    incompatible = {'reborn'},     -- ReBorn answers the same hook (effect.add): the first one loaded wins
    settings = {
        {id = 'companions', type = 'bool', label = 'Companions too', default = true,
         tooltip = 'On: the heroes that follow you (companions) have separate cooldowns as well. Off: only the hero you play'},
    },
}
