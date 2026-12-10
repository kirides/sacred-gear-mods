-- Spell tuning: the numbers of a spell are one record for every caster in the game. This mod looks at who is casting a spell
-- (Creature:casting, polled about 20 times a second around the hero) and writes the record's numbers for that caster's role just
-- before the effect reads them. Two casters of different roles casting the same spell within the same fraction of a second get
-- the numbers of the one seen last.
-- How long a monster's crowd control holds a hero is not in the record (the game's root holds 3 s whatever it says): that is
-- changed on the effect itself, as the game puts it on the hero (event effect.start).
local core = require('core')
local W, S = gear.world, gear.settings

local EVERY = 0.05          -- seconds between two looks
local RADIUS, LIMIT = 3500, 300
local original = {}         -- spell id -> field -> value as the game made it
local applied = {}          -- spell id -> role and level whose numbers the record has now
local casting = {}          -- hero id -> spell id it was seen casting
local casters = {}          -- spell id -> role of the last creature other than a hero seen casting it
local held = {}             -- hero id -> state of core.hold
local t, now = 0, 0
local stats = {looks = 0, changes = 0, holds = 0}

local function snapshot()
    local abil = gear.data.abilities
    local fields = {}
    for _, group in pairs(core.GROUPS) do
        for _, f in ipairs(group) do fields[#fields + 1] = f[1]; fields[#fields + 1] = f[2] end
    end
    for _, f in ipairs(core.EXTRA) do fields[#fields + 1] = f end
    for id = 1, 400 do
        local r = abil[id]
        if r and r.kind == 'spell' and not original[id] then
            local o = {}
            for _, f in ipairs(fields) do
                local ok, v = pcall(function() return r[f] end)
                if ok and type(v) == 'number' then o[f] = v end
            end
            original[id] = o
        end
    end
end

local function setting(id, default) return tonumber(S.get(id, default)) or default end

local function percents(role)
    return {duration = setting(role .. '_duration', 100), strength = setting(role .. '_strength', 100),
            damage = setting(role .. '_damage', 100)}
end

-- Writes the numbers of spell `id` for `role`; `level` is a hero's level of the spell, nil for another caster.
local function set(id, role, level)
    local key = role .. ':' .. tostring(level)
    if applied[id] == key then return end
    local o = original[id]
    if not o then return end
    local plan = core.plan(id, o, percents(role), level)
    local r = gear.data.abilities[id]
    for f, v in pairs(o) do
        local want = plan[f]
        if want == nil then want = v end
        if r[f] ~= want then pcall(function() r[f] = want end) end
    end
    applied[id] = key
    stats.changes = stats.changes + 1
end

local function role_of(c, hero)
    return core.role({hero = c:is_hero(), played = c.id == hero.id, enemy = c:is_enemy(hero) == true, name = c:type_name()})
end

local function look()
    local hero = W.hero()
    if not hero then return end
    stats.looks = stats.looks + 1
    local hx, hy, layer = hero:position()
    if not hx then return end
    local seen, list = {}, W.creatures_near(hx, hy, RADIUS, {layer = layer, limit = LIMIT})
    list[#list + 1] = hero
    if gear.party and gear.party.heroes then
        for _, h in ipairs(gear.party.heroes() or {}) do list[#list + 1] = h end
    end
    local heroes = {}
    for _, c in ipairs(list) do
        if not seen[c.id] then
            seen[c.id] = true
            local a = c:casting()
            if a and a < 1000 and original[a] then
                if c:is_hero() then
                    heroes[#heroes + 1] = {c, a}
                else
                    -- every look: a monster's spell in flight stays set after the cast, so its next cast of the same spell
                    -- does not show
                    local role = role_of(c, hero)
                    casters[a] = role
                    set(a, role)
                end
            elseif c:is_hero() then
                casting[c.id] = nil
            end
        end
    end
    -- heroes last: their numbers win over a monster's spell that is only left over
    for _, e in ipairs(heroes) do
        local c, a = e[1], e[2]
        if casting[c.id] ~= a or c:action() == 'ability' then
            casting[c.id] = a
            local known = c:ability(a)
            set(a, role_of(c, hero), known and known.level or 1)
        end
    end
end

local function has_effect(c, kind, source)
    for _, entry in ipairs(c:effects() or {}) do
        if entry.effect == kind and entry.source == source then return true end
    end
    return false
end

-- Takes off what a second cast renewed behind the mod's back (core.expired).
local function release()
    for id, state in pairs(held) do
        local cast = state.cast
        if cast and now >= cast.till + 0.2 then
            local c = W.object(id)
            if not c then
                held[id] = nil
            elseif core.expired(state, has_effect(c, state.effect, cast.id), setting('hero_pause', 0), now) then
                c:remove_effect(state.effect)
            end
        end
    end
end

gear.on('frame', gear.guard('frame', function(dt)
    now = now + dt
    t = t + dt
    if t < EVERY then return end
    t = 0
    if not W.can_change() then return end
    look()
    release()
end))

gear.on('effect.start', function(e)
    if not core.DURATION[e.source] or not W.can_change() then return end
    local victim = W.object(e.creature)
    if not victim or not victim:is_hero() then return end
    -- only a spell a monster was seen casting (not the hero's own self-centred one)
    local role = casters[e.source]
    if not role or (victim:casting() == e.source and victim:action() == 'ability') then return end
    local percent, pause = setting(role .. '_duration', 100), setting('hero_pause', 0)
    if percent == 100 and pause == 0 then return end
    held[e.creature] = held[e.creature] or {}
    held[e.creature].effect = e.effect
    e.seconds = core.hold(held[e.creature], e.source, e.seconds, percent, pause, now)
    stats.holds = stats.holds + 1
end)

local function forget() applied = {}; casting = {}; casters = {}; held = {} end
gear.on('settings.changed', forget)
gear.on('savegame.changed', forget)
gear.on('unload', function()
    for id, o in pairs(original) do
        local r = gear.data.abilities[id]
        if r then
            for f, v in pairs(o) do
                if r[f] ~= v then pcall(function() r[f] = v end) end
            end
        end
    end
end)
snapshot()

-- For tests and tools.
gear.on('spell-tuning.stats', function(answer) answer({looks = stats.looks, changes = stats.changes, holds = stats.holds}) end)
-- For the self test: sets settings without the Mods screen ({hero_duration = 50, ...}).
gear.on('spell-tuning.configure', function(values)
    for id, v in pairs(values) do S.set(id, v) end
end)
