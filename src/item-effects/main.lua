-- Item effects (Sacred Gear with gear.pfx.bind). Two things a mod can now do that the game only does for its own fire weapons:
--   * the unique warhammer "Thunderbringer" has thunder on its own model (gear.pfx.item_effect), wherever the hammer is drawn;
--   * the "Pest Lord" set (four pieces of Daemonia armour) keeps a green mist around the hero while all four are worn (the `pfx` of a gear.sets tier).
-- The emitters are gear.pfx.emitter definitions. The hammer's effects need no state at all (they are drawn with the item); the set's mist is looked at when a hero's
-- equipment changes or a savegame is loaded, so nothing is polled and it is back after a load. In a network game the other players see both (the mod runs on every computer).
local EMITTER_MIST, EMITTER_THUNDER, EMITTER_FLASH, EMITTER_BOLT = 7401, 7402, 7403, 7404    -- this mod's emitter ids
local HAMMER_TYPE = 6180                            -- item types of this mod (gear.inv.TYPE_FIRST .. TYPE_LAST), kept stable: a savegame keeps the id
local PEST = {                                      -- type, the game's item it is a copy of, name
    {6181, 1230, 'Pest Lord\'s Crown', 'Krone des Seuchenfürsten'},
    {6182, 1228, 'Pest Lord\'s Plate', 'Plattenpanzer des Seuchenfürsten'},
    {6183, 1229, 'Pest Lord\'s Gauntlets', 'Panzerhandschuhe des Seuchenfürsten'},
    {6184, 1233, 'Pest Lord\'s Pauldrons', 'Schulterpanzer des Seuchenfürsten'},
}
local HAMMER_BASE = 1711                            -- DWARF_WARHAMMER

gear.pfx.emitter({id = EMITTER_MIST, name = 'Pest mist', file = 'textures/mist.png', additive = false, rate = 22, life = {1.6, 2.6}, size = {10, 17}, size_end = 1.7,
    speed = {4, 14}, elevation = 70, spread = 70, radius = 30, height = 6, color_start = 0x6FD23A, color_end = 0x1E3A12, alpha = 0.55, fade_in = 0.25, fade_out = 0.6,
    rotation = {0, 360}, spin = 25, max = 120})
-- Thunder: bolts (the game's lightning sprite, turned at random, flashing for a tenth of a second), blue-white sparks and a faint glow, all drawn over the hammer.
gear.pfx.emitter({id = EMITTER_BOLT, name = 'Thunder bolts', texture = 'FX_LIGHTSTRIKE01.TGA', rate = 40, life = {0.06, 0.16}, size = {8, 14}, speed = 0, radius = 3, height = 0,
    rotation = {0, 360}, color_start = 0xF0F8FF, color_end = 0x6080FF, alpha = 1, fade_in = 0.1, fade_out = 0.5, max = 24})
gear.pfx.emitter({id = EMITTER_THUNDER, name = 'Thunder sparks', texture = 'PARTICLE_SPARK03.TGA', rate = 70, life = {0.12, 0.4}, size = {3, 9}, speed = {10, 45}, spread = 180,
    radius = 3, height = 0, color_start = 0xE8F4FF, color_end = 0x3050FF, alpha = 1, fade_in = 0.05, fade_out = 0.6, max = 80})
gear.pfx.emitter({id = EMITTER_FLASH, name = 'Thunder glow', texture = 'PARTICLE_GLOW01.TGA', rate = 18, life = {0.08, 0.2}, size = {9, 14}, speed = 0, radius = 3, height = 0,
    color_start = 0xA0B8FF, color_end = 0x4050FF, alpha = 0.65, fade_in = 0.1, fade_out = 0.6, max = 8})

local function text(id, en, de) return gear.text.key('item-effects.' .. id, {en = en, de = de}) end

-- The game's type table exists only once the game runs: the types are defined as soon as it does, every session.
local defined = false
local function ensure_types()
    if defined then return end
    local ok, err = gear.inv.define_type(HAMMER_TYPE, HAMMER_BASE, text('thunderbringer', 'Thunderbringer', 'Donnerbringer'))
    if not ok then
        if not tostring(err):find('type table is not there', 1, true) then
            defined = true
            gear.log('item-effects: could not define the hammer: ' .. tostring(err))
        end
        return
    end
    for _, p in ipairs(PEST) do
        local pok, perr = gear.inv.define_type(p[1], p[2], text('pest' .. p[1], p[3], p[4]))
        if not pok then gear.log('item-effects: could not define piece ' .. p[1] .. ': ' .. tostring(perr)) end
    end
    defined = true
end
ensure_types()
gear.every(0.5, gear.guard('types', ensure_types))
gear.on('session.start', ensure_types)

-- Thunder on the hammer's own model, like the game's fire swords: the emitters sit at the model's root bone (the grip: a copy of a plain warhammer has no `weapon_fx` bones) and
-- move with it, in the hands of a hero or a monster, on the ground, in another player's hands. Nothing is kept: they exist while the item is drawn.
-- The effects sit along the hammer: the offsets are in the frame of the weapon bone the hammer is held by, so they turn with the hammer through every swing. For this
-- hammer (a copy of the dwarf warhammer) +z runs from the grip (0) to the far end of the head (about 46); another model has its axis elsewhere (docs/GearPfx.md).
for i, z in ipairs({4, 14, 24, 34, 44}) do
    gear.pfx.item_effect({id = 'sparks' .. i, item = HAMMER_TYPE, emitter = EMITTER_THUNDER, offset = {z = z}})
end
for i, z in ipairs({8, 22, 36, 46}) do
    gear.pfx.item_effect({id = 'bolts' .. i, item = HAMMER_TYPE, emitter = EMITTER_BOLT, offset = {z = z}})
end
gear.pfx.item_effect({id = 'glow_head', item = HAMMER_TYPE, emitter = EMITTER_FLASH, offset = {z = 40}})
gear.pfx.item_effect({id = 'glow_shaft', item = HAMMER_TYPE, emitter = EMITTER_FLASH, offset = {z = 18}})

-- The set: the second piece already resists poison, the four together add damage and the mist.
local pieces = {}
for _, p in ipairs(PEST) do pieces[#pieces + 1] = {type = p[1], name = p[3]} end
gear.sets.define({id = 'pest-lord', name = 'Pest Lord', pieces = pieces, color = gear.ui.rgba(150, 220, 90, 255), bonuses = {
    [2] = {stats = {resist_poison = 25}},
    [4] = {stats = {resist_poison = 60, damage_max_poison = 40}, text = {'+60 poison resistance, +40 poison damage', 'A green mist follows you'}, pfx = {emitter = EMITTER_MIST, height = 10}},
}})

-- The items at the hero's feet.
gear.keys.on('give', gear.guard('give', function()
    if not defined or not gear.world.can_change() then return end
    local hero = gear.world.hero()
    local x, y = hero:position()
    local types = {HAMMER_TYPE}
    for _, p in ipairs(PEST) do types[#types + 1] = p[1] end
    for i, t in ipairs(types) do gear.world.spawn(t, x + 30 * i, y + 40) end
end))
