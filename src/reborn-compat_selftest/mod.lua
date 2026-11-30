---@type GearModManifest
return {
    id = 'reborn-compat_selftest',
    name = 'ReBorn compatibility suite',
    version = '0.1.0',
    author = 'Sacred Gear',
    description = 'One run that exercises the game through Sacred Gear: opens every in-game window and clicks every button in it, spawns every '
        .. 'creature type and every item type, and uses every combat art and spell. Written for Sacred ReBorn (SacredReborn.exe) but runs on '
        .. 'any build; tools/reborn-compat.ps1 of SacredBild starts it, restarts the game after a crash and writes the report: '
        .. 'Sacred.exe -gear-auto -gear-load=1 -gear-mods=reborn-compat_selftest',
    automation = true,
    config = { quit = true, timeout_menu = 180, timeout_game = 240 },
}
