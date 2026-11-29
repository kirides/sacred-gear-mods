-- Custom classes: ground zones and sentries of art copies (gear.zones of sacred-bild, docs/GearZones.md).
--
-- An art file (arts/*.json, format 3) may list `zones` (a patch of ground that lasts a while and hurts the creatures standing in it) and
-- `sentries` (a post that shoots the enemies near it), started when the art is used or when it hits:
--   "zones": [ { "name": "burning ground", "when": "use" | "hit", "at": "caster" | "victim", "delay": 0,
--                "radius": 120, "duration": 8, "interval": 1, "damage": [10, 14], "damage_per_level": 2,
--                "affects": "enemies" | "allies" | "all", "emitter": "flames", "emitter_scale": 1, "emitter_height": 0,
--                "min_level": 1, "max_level": 200 } ]
--   "sentries": [ { "name": "fire totem", "when": "use" | "hit", "at": "caster" | "victim", "delay": 0, "offset": 80,
--                   "range": 450, "duration": 15, "interval": 1.5, "damage": [20, 30], "damage_per_level": 3, "targets": 1,
--                   "pick": "nearest" | "weakest" | "strongest", "affects": "enemies", "body": "WOLF.GRN",
--                   "shot_emitter": "sparks", "muzzle_emitter": "flash", "emitter_scale": 1, "min_level": 1, "max_level": 200 } ]
-- `emitter`, `shot_emitter` and `muzzle_emitter` name an entry of the same art's `emitters` list (its "name"). `damage_per_level` is added
-- per level of the art above 1; `body` (an object type name of the game) gives the sentry a creature of its own that takes the caster's
-- allegiance and stands; the sentry ends when it dies. `offset` puts a sentry that many world units in front of the creature it starts at
-- (towards its facing is unknown to Gear: it uses the direction away from the victim, or north east). Zones and sentries are local to the
-- computer (single player only, as gear.zones). The editor makes these files.

local M = {}
M.MAX = 8

local rules = {}        -- art id -> list of {kind = 'zone' | 'sentry', e = entry, emitters = {...ids}}
local last_use = {}

local function number_in(v, lo, hi) return type(v) == 'number' and v >= lo and v <= hi end

local function pair_ok(v, lo, hi)
    if type(v) == 'number' then return number_in(v, lo, hi) end
    return type(v) == 'table' and number_in(v[1], lo, hi) and (v[2] == nil or number_in(v[2], lo, hi)) and (v[2] == nil or v[2] >= v[1])
end

local AFFECTS = {enemies = true, allies = true, all = true}
local PICKS = {nearest = true, weakest = true, strongest = true}

local ZONE_NUM = {
    {'delay', 0, 60}, {'radius', 10, 2000}, {'duration', 0, 600}, {'interval', 0.1, 60}, {'damage_per_level', 0, 100000},
    {'emitter_scale', 0.05, 20}, {'emitter_height', -500, 2000}, {'min_level', 1, 200}, {'max_level', 1, 200},
}
local SENTRY_NUM = {
    {'delay', 0, 60}, {'offset', 0, 1000}, {'range', 50, 2000}, {'duration', 0, 600}, {'interval', 0.1, 60}, {'damage_per_level', 0, 100000},
    {'targets', 1, 8}, {'emitter_scale', 0.05, 20}, {'min_level', 1, 200}, {'max_level', 1, 200},
}

local function check_list(list, kind, numbers, key)
    if list == nil then return nil end
    if type(list) ~= 'table' then return key .. ' must be a list' end
    if #list > M.MAX then return ('%s has more than %d entries'):format(key, M.MAX) end
    for i, e in ipairs(list) do
        local at = ('%s[%d]'):format(key, i)
        if type(e) ~= 'table' then return at .. ' is not an object' end
        if e.when ~= 'use' and e.when ~= 'hit' then return at .. '.when must be "use" or "hit"' end
        if e.at ~= nil and e.at ~= 'caster' and e.at ~= 'victim' then return at .. '.at must be "caster" or "victim"' end
        if e.at == 'victim' and e.when ~= 'hit' then return at .. ': "victim" needs when = "hit"' end
        for _, k in ipairs(numbers) do
            if e[k[1]] ~= nil and not number_in(e[k[1]], k[2], k[3]) then
                return ('%s.%s must be a number %s..%s'):format(at, k[1], k[2], k[3])
            end
        end
        if e.damage ~= nil and not pair_ok(e.damage, 0, 65000) then return at .. '.damage must be a number or [min, max] within 0..65000' end
        if e.affects ~= nil and not AFFECTS[e.affects] then return at .. '.affects must be "enemies", "allies" or "all"' end
        if kind == 'sentry' and e.pick ~= nil and not PICKS[e.pick] then return at .. '.pick must be "nearest", "weakest" or "strongest"' end
        if kind == 'sentry' and e.body ~= nil and type(e.body) ~= 'string' then return at .. '.body must be an object type name' end
        for _, k in ipairs(kind == 'zone' and {'emitter'} or {'shot_emitter', 'muzzle_emitter'}) do
            if e[k] ~= nil and type(e[k]) ~= 'string' then return ('%s.%s must be the name of an emitter of the art'):format(at, k) end
        end
    end
    return nil
end

-- Checks the `zones` list of an art file; returns nil, or the first problem.
function M.check_zones(list) return check_list(list, 'zone', ZONE_NUM, 'zones') end
-- Checks the `sentries` list.
function M.check_sentries(list) return check_list(list, 'sentry', SENTRY_NUM, 'sentries') end

-- Defines nothing (zones and sentries are made when an art is used); keeps the rules of an art. `emitter_id(name)` finds an emitter of the art by its
-- name. Returns the number kept and the problems.
function M.apply(art_id, zones, sentries, where, emitter_id)
    local n, problems = 0, {}
    if not (gear.zones and gear.zones.create) then
        return 0, {where .. ': this version of Sacred Gear has no gear.zones, the zones and sentries are not used'}
    end
    local function keep(kind, list, keys)
        for i, e in ipairs(list or {}) do
            local ids, ok = {}, true
            for _, k in ipairs(keys) do
                if e[k] ~= nil then
                    local id = emitter_id(art_id, e[k])
                    if not id then
                        problems[#problems + 1] = ('%s: %s[%d].%s names no emitter of the art: %s'):format(where, kind == 'zone' and 'zones' or 'sentries', i, k, e[k])
                        ok = false
                    end
                    ids[k] = id
                end
            end
            if ok then
                rules[art_id] = rules[art_id] or {}
                table.insert(rules[art_id], {kind = kind, e = e, ids = ids})
                n = n + 1
            end
        end
    end
    keep('zone', zones, {'emitter'})
    keep('sentry', sentries, {'shot_emitter', 'muzzle_emitter'})
    return n, problems
end

function M.has(art_id) return rules[art_id] ~= nil end

function M.clear()
    for k in pairs(rules) do rules[k] = nil end
    for k in pairs(last_use) do last_use[k] = nil end
end

local function level_of(creature, art)
    local a = creature.ability and creature:ability(art)
    return a and a.level or 1
end

local function damage_of(e, level)
    local lo, hi = 10, 10
    if type(e.damage) == 'number' then lo, hi = e.damage, e.damage
    elseif type(e.damage) == 'table' then lo, hi = e.damage[1], e.damage[2] or e.damage[1] end
    local extra = (e.damage_per_level or 0) * (level - 1)
    return {math.floor(lo + extra), math.floor(hi + extra)}
end

local function start(rule, creature, art, victim)
    local e = rule.e
    local lvl = level_of(creature, art)
    if (e.min_level and lvl < e.min_level) or (e.max_level and lvl > e.max_level) then return end
    -- in a network game the computer of the caster's own hero acts: it sends packets (gear.zones), the host relays them to the others
    if gear.mp and gear.mp.mode() ~= 'single' and creature.id ~= gear.mp.local_slot() then return end
    local where = (e.at == 'victim' and victim) or creature
    local function go()
        if not where:exists() then return end
        local x, y, layer = where:position()
        if not x then return end
        local made, err
        if rule.kind == 'zone' then
            made, err = gear.zones.create{x = x, y = y, layer = layer, owner = creature, radius = e.radius or 100, duration = e.duration or 5,
                interval = e.interval or 1, damage = damage_of(e, lvl), affects = e.affects or 'enemies', emitter = rule.ids.emitter,
                emitter_scale = e.emitter_scale or 1, emitter_height = e.emitter_height or 0}
        else
            local off = e.offset or 0
            if off > 0 then
                local dx, dy = 1, -1
                if victim and victim ~= where then
                    local vx, vy = victim:position()
                    if vx then dx, dy = x - vx, y - vy end
                end
                local len = math.sqrt(dx * dx + dy * dy)
                if len > 0 then x, y = x + dx / len * off, y + dy / len * off end
            end
            local body_type
            if e.body then body_type = gear.data.object_types:find(e.body) end
            made, err = gear.zones.sentry{x = x, y = y, layer = layer, owner = creature, range = e.range or 400, duration = e.duration or 15,
                interval = e.interval or 1.5, damage = damage_of(e, lvl), targets = e.targets or 1, pick = e.pick or 'nearest',
                affects = e.affects or 'enemies', type = body_type, shot_emitter = rule.ids.shot_emitter, muzzle_emitter = rule.ids.muzzle_emitter,
                emitter_scale = e.emitter_scale or 1}
        end
        if not made then gear.log('[custom-classes] %s of art %d: %s', rule.kind, art, tostring(err)) end
    end
    if e.delay and e.delay > 0 then gear.after(e.delay, go) else go() end
end

-- The art was used by `caster` (the engine asks `ability.route` for every use): its `use` rules start; the same use is not counted twice.
function M.used(caster, art)
    local list = rules[art]
    if not list then return end
    local key = caster.id .. ':' .. art
    local now = gear.time()
    local again = last_use[key] and now - last_use[key] < 0.8
    last_use[key] = now
    if again then return end
    for _, r in ipairs(list) do
        if r.e.when == 'use' then start(r, caster, art) end
    end
end

-- A hit of the art on `victim`.
function M.hit(attacker, victim, art)
    local list = rules[art]
    if not list then return end
    local now = gear.time()
    for i, r in ipairs(list) do
        if r.e.when == 'hit' then
            -- an art that hits several creatures at once starts its rule once
            local key = attacker.id .. ':' .. art .. ':' .. i
            if not (last_use[key] and now - last_use[key] < 0.8) then
                last_use[key] = now
                start(r, attacker, art, victim)
            end
        end
    end
end

return M
