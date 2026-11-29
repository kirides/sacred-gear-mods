-- Custom classes: particle emitters of art copies (gear.pfx.emitter of sacred-bild).
--
-- An art file (arts/*.json, format 3) lists `emitters`: effects of the art's own design (a texture of the game or an image of your own, size,
-- duration, motion, colour over life), started when the art is used or when it hits:
--   { "name": "sparks", "when": "use" | "hit" | "zone", "at": "caster" | "victim", "delay": 0, "height": 20, "scale": 1,
--     "min_level": 1, "max_level": 200,
--     "texture": "PARTICLE_GLOW01.TGA"   or   "file": "fx/star.png" (PNG, TGA, JPG or DDS inside the mod that holds the art file),
--     "atlas": 1, "animate": true, "additive": true, "duration": 1, "rate": 20, "burst": 0, "life": [0.8, 1.2], "size": [10, 10], "size_end": 1,
--     "speed": [20, 40], "elevation": 90, "spread": 20, "gravity": 0, "drag": 0, "radius": 0, "height_start": 0,
--     "color_start": "#FFFFFF", "color_end": "#FFFFFF", "alpha": 1, "fade_in": 0.1, "fade_out": 0.5,
--     "rotation": [0, 0], "spin": 0, "max": 150 }
-- (`when` "zone": not started by the art itself, only by a zone or sentry of the same art that names it, see zones.lua.)
-- (`height` is where the emitter sits above the ground; `height_start` spreads the particles' start up from it; the other fields are those of
-- gear.pfx.emitter, `docs/GearPfx.md` of sacred-bild). Each entry becomes one gear.pfx emitter with an id of this mod's block
-- (400000 + art_id * 16 + number - 1, 16 entries an art). The effect is local (peers see nothing). The editor makes these files and previews them.

local M = {}
M.MAX = 16
local BLOCK = 400000

local rules = {}        -- art id -> list of {id, entry}
local last_use = {}     -- 'creature:art' -> gear.time()
local made = {}         -- emitter ids this mod defined

local function number_in(v, lo, hi) return type(v) == 'number' and v >= lo and v <= hi end

local function hex(s)
    if type(s) == 'number' then return s end
    if type(s) ~= 'string' then return nil end
    local t = s:match('^%s*#?(%x%x%x%x%x%x)%s*$') or s:match('^%s*0[xX](%x%x%x%x%x%x)%s*$')
    return t and tonumber(t, 16) or nil
end

local function pair_ok(v, lo, hi)
    if type(v) == 'number' then return number_in(v, lo, hi) end
    return type(v) == 'table' and number_in(v[1], lo, hi) and (v[2] == nil or number_in(v[2], lo, hi)) and (v[2] == nil or v[2] >= v[1])
end

local NUM = {
    {'delay', 0, 60}, {'height', -500, 2000}, {'scale', 0.05, 20}, {'atlas', 1, 8}, {'duration', 0, 600}, {'rate', 0, 2000},
    {'burst', 0, 300}, {'size_end', 0, 50}, {'elevation', -90, 90}, {'spread', 0, 360}, {'gravity', -2000, 2000}, {'drag', 0, 20},
    {'radius', 0, 2000}, {'height_start', -500, 2000}, {'alpha', 0, 1}, {'fade_in', 0, 1}, {'fade_out', 0, 1}, {'spin', -3600, 3600},
    {'max', 1, 300}, {'min_level', 1, 200}, {'max_level', 1, 200},
}
local PAIR = {{'life', 0.05, 60}, {'size', 0.5, 2000}, {'speed', 0, 5000}, {'rotation', -3600, 3600}}

-- Checks the `emitters` list of an art file; returns nil, or the first problem (without the file prefix).
function M.check(list)
    if list == nil then return nil end
    if type(list) ~= 'table' then return 'emitters must be a list' end
    if #list > M.MAX then return ('emitters has more than %d entries'):format(M.MAX) end
    for i, e in ipairs(list) do
        local at = ('emitters[%d]'):format(i)
        if type(e) ~= 'table' then return at .. ' is not an object' end
        if e.when ~= 'use' and e.when ~= 'hit' and e.when ~= 'zone' then return at .. '.when must be "use", "hit" or "zone"' end
        if e.at ~= nil and e.at ~= 'caster' and e.at ~= 'victim' then return at .. '.at must be "caster" or "victim"' end
        if e.at == 'victim' and e.when ~= 'hit' then return at .. ': "victim" needs when = "hit"' end
        if (type(e.texture) ~= 'string' or e.texture == '') and (type(e.file) ~= 'string' or e.file == '') then
            return at .. ' needs a "texture" (a name of the game\'s list) or a "file" of your own'
        end
        for _, k in ipairs(NUM) do
            if e[k[1]] ~= nil and not number_in(e[k[1]], k[2], k[3]) then
                return ('%s.%s must be a number %s..%s'):format(at, k[1], k[2], k[3])
            end
        end
        for _, k in ipairs(PAIR) do
            if e[k[1]] ~= nil and not pair_ok(e[k[1]], k[2], k[3]) then
                return ('%s.%s must be a number or [min, max] within %s..%s'):format(at, k[1], k[2], k[3])
            end
        end
        for _, k in ipairs({'color_start', 'color_end'}) do
            if e[k] ~= nil and not hex(e[k]) then return ('%s.%s must be a colour text like "#RRGGBB"'):format(at, k) end
        end
    end
    return nil
end

local function definition(id, e, mod_id)
    local d = {id = id, name = e.name}
    for _, k in ipairs({'atlas', 'animate', 'additive', 'duration', 'rate', 'burst', 'life', 'size', 'size_end', 'speed', 'elevation', 'spread',
        'gravity', 'drag', 'radius', 'alpha', 'fade_in', 'fade_out', 'rotation', 'spin', 'max'}) do
        if e[k] ~= nil then d[k] = e[k] end
    end
    d.height = e.height_start
    if e.color_start ~= nil then d.color_start = hex(e.color_start) end
    if e.color_end ~= nil then d.color_end = hex(e.color_end) end
    if e.file then
        local bytes = gear.mods.read(mod_id, e.file)
        if not bytes then return nil, 'file ' .. e.file .. ' is not in the mod' end
        d.file_bytes = bytes
    else
        d.texture = e.texture
    end
    return d
end

function M.variant_id(art_id, index) return BLOCK + art_id * M.MAX + (index - 1) end

-- Removes every emitter this mod made.
function M.clear()
    if gear.pfx and gear.pfx.remove_emitter then
        for id in pairs(made) do pcall(gear.pfx.remove_emitter, id) end
    end
    made = {}
    for k in pairs(rules) do rules[k] = nil end
    for k in pairs(last_use) do last_use[k] = nil end
end

-- Defines the emitters of an art (a checked list from mod `mod_id`). Returns the number made and the problems.
function M.apply(art_id, list, where, mod_id)
    local n, problems = 0, {}
    if not (gear.pfx and gear.pfx.emitter) then
        return 0, {where .. ': this version of Sacred Gear has no gear.pfx.emitter, the emitters are not used'}
    end
    for i, e in ipairs(list) do
        local id = M.variant_id(art_id, i)
        local d, why = definition(id, e, mod_id)
        if d then
            local ok, err = pcall(gear.pfx.emitter, d)
            if ok then
                made[id] = true
                rules[art_id] = rules[art_id] or {}
                table.insert(rules[art_id], {id = id, e = e})
                n = n + 1
            else
                problems[#problems + 1] = ('%s: emitters[%d]: %s'):format(where, i, tostring(err))
            end
        else
            problems[#problems + 1] = ('%s: emitters[%d]: %s'):format(where, i, tostring(why))
        end
    end
    return n, problems
end

function M.has(art_id) return rules[art_id] ~= nil end

-- The id of the emitter of art `art_id` whose "name" is `name` (nil: none).
function M.id_of(art_id, name)
    for _, r in ipairs(rules[art_id] or {}) do
        if r.e.name == name then return r.id end
    end
    return nil
end

local function level_of(creature, art)
    local a = creature.ability and creature:ability(art)
    return a and a.level or 1
end

local function start(rule, creature, art)
    local e = rule.e
    local lvl = level_of(creature, art)
    if (e.min_level and lvl < e.min_level) or (e.max_level and lvl > e.max_level) then return end
    -- in a network game the computer of the caster's own hero acts: it sends packets (gear.zones), the host relays them to the others
    if gear.mp and gear.mp.mode() ~= 'single' and creature.id ~= gear.mp.local_slot() then return end
    local function go()
        -- gear.zones.emit is the packet version of gear.pfx.emit: every computer of a network game starts the emitter
        local emit_fn = (gear.zones and gear.zones.emit) or gear.pfx.emit
        local ok, err = emit_fn(rule.id, creature, {height = e.height or 0, scale = e.scale or 1})
        if not ok then gear.log('[custom-classes] emitter %d: %s', rule.id, tostring(err)) end
    end
    if e.delay and e.delay > 0 then gear.after(e.delay, go) else go() end
end

-- The art was used by `caster` (the engine asks `ability.route` for every use): its `use` emitters start; the same use is not counted twice.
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
    for _, r in ipairs(list) do
        if r.e.when == 'hit' then start(r, (r.e.at == 'victim') and victim or attacker, art) end
    end
end

return M
