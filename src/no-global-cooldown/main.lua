-- No global cooldown: in the game, using a combat art starts the cooldown of every art of its group (the loop over the hero's ability
-- entries, ENG 0x562470, adds -1000 s to all entries of the group). Here the engine's store into an entry is redirected, through Sacred
-- Gear's `effect.add` event (the same hook ReBorn uses): for the player's heroes the value goes to the entry of the ability in use only,
-- and the loop ends. Nothing in the game's code is patched by this mod; without the mod (or with the hook off) the game is as before.
-- Other players' heroes and the creatures of the AI keep the engine's own behaviour, so a network game stays consistent: every computer
-- runs its own hero's cooldowns, as the game does.
--
-- Setting `scope`: 'all' (default) every art and spell has its own cooldown; 'buffs' only the buffs and auras (abilities that are aimed at
-- the hero himself, target mode 2) do. With 'buffs' an attack art or spell still starts the group's cooldown as the game does, but the
-- entries of the group's buffs are left out of it, so casting an attack does not put the buffs on cooldown (and a buff, as above, only
-- its own entry).

local S = gear.settings

local mine = {}             -- hero id -> true: the heroes that get separate cooldowns
local with_companions = true
local buffs_only = false    -- setting scope = 'buffs'
local buff_of = {}          -- ability id -> true / false: a buff or aura (aimed at the hero himself)

local function is_buff(id)
    local b = buff_of[id]
    if b == nil then
        local rec = gear.data.abilities[id]
        b = rec ~= nil and rec.target_mode == 2
        buff_of[id] = b
    end
    return b
end

local function refresh()
    with_companions = S.get('companions', true) ~= false
    buffs_only = S.get('scope', 'all') == 'buffs'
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
    if buffs_only and not is_buff(e.ability) then
        -- an attack: the group shares the cooldown as in the game, except for its buffs (nothing is stored in their entries)
        if e.effect ~= e.ability and is_buff(e.effect) then return {clamp = true} end
        return nil
    end
    return {value = e.value, effect = e.ability, clamp = false, finish = true, stack = stack_mode(e.flags)}
end)

gear.on('settings.changed', refresh)
gear.on('load', refresh)
gear.every(1, refresh)
refresh()

gear.on('no-global-cooldown.stats', function(reply) reply({heroes = mine}) end)
