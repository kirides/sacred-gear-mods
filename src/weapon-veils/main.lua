-- Weapon veils (Sacred Gear with gear.pfx.item_effect): four weapons of the mod's own, each with an effect along its model that follows it through every swing.
--   Darkness Sword (copy of a long sword)  a black veil       Iceblade (copy of a sword)  a frost veil
--   Blood Whip (copy of the Seraphim whip) red mist           Poison Bow (copy of a long bow)  green mist
-- `offset` of an item effect is in the frame of the weapon bone the weapon is held by, so it turns with the weapon. In that frame the long axis of the swords and the bow is z:
-- a sword's blade runs along -z from the grip (0), a bow is centred on the grip and runs along z both ways; the spear used for the whip runs along +x. (Another model has its own axis: docs/GearPfx.md.)
local TYPES = {sword = 6190, ice = 6191, whip = 6192, bow = 6193}
local BASES = {sword = 1742, ice = 1729, whip = 1717, bow = 1733}      -- the whip's base is a spear: the game has no plain whip model (the Seraphim whip draws its own lash)
local NAMES = {
    sword = {'Darkness Sword', 'Schwert der Finsternis'}, ice = {'Iceblade', 'Eisklinge'},
    whip = {'Blood Whip', 'Blutpeitsche'}, bow = {'Poison Bow', 'Giftbogen'},
}
local E = {dark = 7501, dark_spark = 7502, frost = 7503, frost_spark = 7504, blood = 7505, poison = 7506}

-- A soft cloud (textures/mist.png: white with an alpha falloff) in the colours of each effect; alpha blended, so a dark colour really is dark.
local function mist(id, name, c0, c1, size, alpha, extra)
    local d = {id = id, name = name, file = 'textures/mist.png', additive = false, rate = 16, life = {0.7, 1.2}, size = size, size_end = 1.5, speed = {1, 5}, elevation = 50,
        spread = 120, radius = 3, height = 0, color_start = c0, color_end = c1, alpha = alpha, fade_in = 0.2, fade_out = 0.6, rotation = {0, 360}, spin = 30, max = 60}
    for k, v in pairs(extra or {}) do d[k] = v end
    gear.pfx.emitter(d)
end
local function sparks(id, name, c0, c1, rate)
    gear.pfx.emitter({id = id, name = name, texture = 'PARTICLE_SPARK03.TGA', rate = rate, life = {0.3, 0.7}, size = {2, 5}, speed = {4, 18}, spread = 180, radius = 4, height = 0,
        color_start = c0, color_end = c1, alpha = 1, fade_in = 0.1, fade_out = 0.6, max = 40})
end
mist(E.dark, 'Black veil', 0x2A1640, 0x040008, {4, 7}, 0.9)
sparks(E.dark_spark, 'Dark sparks', 0xB060FF, 0x300060, 10)
mist(E.frost, 'Frost veil', 0xD8F0FF, 0x70B0FF, {2.5, 5}, 0.7)
sparks(E.frost_spark, 'Frost glints', 0xFFFFFF, 0x80C0FF, 16)
mist(E.blood, 'Blood mist', 0xD01414, 0x500000, {2, 4}, 0.7, {gravity = -6, speed = {1, 4}, life = {0.8, 1.4}})
mist(E.poison, 'Poison mist', 0x70F030, 0x205010, {3, 6}, 0.7)

local function text(id, en, de) return gear.text.key('weapon-veils.' .. id, {en = en, de = de}) end

-- The game's type table exists only once the game runs: the types are defined as soon as it does, every session.
local defined = false
local function ensure_types()
    if defined then return end
    for key, t in pairs(TYPES) do
        local ok, err = gear.inv.define_type(t, BASES[key], text(key, NAMES[key][1], NAMES[key][2]))
        if not ok then
            if not tostring(err):find('type table is not there', 1, true) then
                defined = true
                gear.log('weapon-veils: could not define ' .. key .. ': ' .. tostring(err))
            end
            return
        end
    end
    defined = true
end
ensure_types()
gear.every(0.5, gear.guard('types', ensure_types))
gear.on('session.start', ensure_types)

-- `spots` are distances along the weapon's long axis (negative: along -z), `emitter` the effect there.
local function along(key, emitter, spots, id, axis)
    for i, d in ipairs(spots) do
        gear.pfx.item_effect({id = key .. '_' .. id .. i, item = TYPES[key], emitter = emitter, offset = {[axis or 'z'] = d}})
    end
end
along('sword', E.dark, {-6, -18, -30, -42, -52}, 'veil')
along('sword', E.dark_spark, {-14, -34, -50}, 'spark')
along('ice', E.frost, {-6, -18, -30, -42, -52}, 'veil')
along('ice', E.frost_spark, {-10, -26, -40, -54}, 'glint')
along('whip', E.blood, {8, 22, 36, 50, 64, 78}, 'mist', 'x')      -- the spear model used for the whip runs along +x from the grip
along('bow', E.poison, {-40, -20, 0, 20, 40}, 'mist')

gear.keys.on('give', gear.guard('give', function()
    if not defined or not gear.world.can_change() then return end
    local hero = gear.world.hero()
    local x, y = hero:position()
    local i = 0
    for _, key in ipairs({'sword', 'ice', 'whip', 'bow'}) do
        i = i + 1
        gear.world.spawn(TYPES[key], x + 30 * i, y + 40)
    end
end))
