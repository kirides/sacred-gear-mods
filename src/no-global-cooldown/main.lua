-- No global cooldown: in the game, using a combat art starts the cooldown of every art of its group (the loop over the hero's ability
-- entries, ENG 0x562470, adds -1000 s to all entries of the group). Here the engine's store into an entry is redirected, through Sacred
-- Gear's `effect.add` event (the same hook ReBorn uses): for the player's heroes the value goes to the entry of the ability in use only,
-- and the loop ends. Nothing in the game's code is patched by this mod; without the mod (or with the hook off) the game is as before.
-- Other players' heroes and the creatures of the AI keep the engine's own behaviour, so a network game stays consistent: every computer
-- runs its own hero's cooldowns, as the game does.

local S = gear.settings

local mine = {}             -- hero id -> true: the heroes that get separate cooldowns
local with_companions = true

local function refresh()
    with_companions = S.get('companions', true) ~= false
    local set = {}
    local hero = gear.world.hero()
    if hero then set[hero.id] = true end
    if with_companions and gear.party and gear.party.available() then
        for _, c in ipairs(gear.party.heroes()) do set[c.id] = true end
    end
    mine = set
end

local function stack_mode(flags)
    if bit.band(flags, 0x4000000) ~= 0 then return 'set' end
    if bit.band(flags, 0x20000000) ~= 0 then return 'inc' end
end

-- Same answer as ReBorn's: ability 0x35 stores nothing special; other abilities add to their own entry and leave.
gear.on('effect.add', function(e)
    if not mine[e.creature] then return nil end
    if e.ability == 0x35 then return {clamp = true} end
    return {value = e.value, effect = e.ability, clamp = false, finish = true, stack = stack_mode(e.flags)}
end)

gear.on('settings.changed', refresh)
gear.on('load', refresh)
gear.every(1, refresh)
refresh()

gear.on('no-global-cooldown.stats', function(reply) reply({heroes = mine}) end)
