---@type GearModManifest
return {
    id = 'no-global-cooldown_selftest',
    name = 'No global cooldown self test',
    version = '1.0.0',
    -- gear.auto: only when the game runs with -gear-auto.
    automation = true,
    config = {
        timeout_menu = 120,
        timeout_game = 180,
        scope = 'all',              -- 'buffs': test the setting "Buffs and auras only" (the mod's settings must say the same)
        expect_separate = true,     -- false: run without the mod (baseline, the group cooldown must show)
        quit = true,
    },
}
