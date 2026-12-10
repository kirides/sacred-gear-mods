-- In-game test of spell-tuning: the hero (a wood elf in savegame 10) casts the root spell (40) on a foe at 100 % and at 50 % of the
-- duration for "the hero you play"; the record and the time the game gives the effect on the foe (effect.start) must follow.
-- Monsters' casts are random and not tested here (see docs/mods/spell-tuning.md).
-- Run: Sacred.exe -gear-auto -gear-load=10 -gear-mods=spell-tuning,spell-tuning_selftest (in a copy of the game folder).
local AU = gear.auto
local abil = gear.data.abilities
local failures = 0
local function check(c, name) print((c and 'PASS ' or 'FAIL ') .. name) if not c then failures = failures + 1 end end
local function dist(a, b, c, d) return math.sqrt((a - c) ^ 2 + (b - d) ^ 2) end

local function pick_foe(h)
    local x, y, layer = h:position()
    for _, c in ipairs(gear.world.creatures_near(x, y, 3000, {layer = layer, limit = 80})) do
        if not c:is_dead() and h:is_enemy(c) and not c:is_hero() and (c:type_name() or ''):lower():find('darkelve') then
            return c
        end
    end
end

local given     -- seconds of the root's effect, as the game puts it on the foe
gear.on('effect.start', function(e) if e.source == 40 then given = e.seconds end end)

-- Casts the root: the seconds the game gave its effect and the record's duration.
local function root(h, caster)
    caster = caster or h
    local foe = pick_foe(h)
    if not foe then print('no foe') return nil end
    foe:set_modifiers({health = 5000, damage = 0})
    local x, y = h:position()
    foe:teleport(x + 130, y - 130)
    gear.wait(2)
    -- the spell regenerates for about 80 s: wait until the caster may cast it
    local waited = 0
    while waited < 120 do
        local a = caster:ability(40)
        if a and a.ready then break end
        gear.wait(1) waited = waited + 1
    end
    print(('caster %d ready after %d s'):format(caster.id, waited))
    given = nil
    caster:order_ability(40, foe)
    gear.wait(4)
    local rec = abil[40].param0_base
    foe:set_modifiers({health = 5000, damage = 0})
    return given, rec
end

-- What a hero's cast must last at `percent`.
local function expected(caster, base, per, percent)
    local v = math.min(base + per * caster:ability(40).level, 30)
    if percent == 100 then return v end
    return math.floor(v * percent / 100 + 0.5)
end

local function main()
    AU.wait_for_menu(120)
    if not AU.wait_for_game(180) then AU.quit(1) return end
    gear.wait(4)
    local h = gear.party.leader()
    h:learn(40, 5)
    gear.wait(1)
    local base, per = abil[40].param0_base, abil[40].param0_per_level
    local function try(caster, role, percent, name)
        gear.emit('spell-tuning.configure', {hero_duration = 100, companion_duration = 100})
        gear.emit('spell-tuning.configure', {[role .. '_duration'] = percent})
        gear.wait(22)       -- a root still on the foe would be renewed without a new effect
        local seconds, rec = root(h, caster)
        local want = expected(caster, base, per, percent)
        local record = percent == 100 and base or want
        check(rec == record and seconds == want, ('%s at %d %%: effect %s s (want %d), record %s (want %d)'):format(name, percent, tostring(seconds), want, tostring(rec), record))
    end
    try(h, 'hero', 100, 'hero root')
    try(h, 'hero', 50, 'hero root')

    -- A companion casts the same root: its role is 'companion', so only companion_duration counts (hero_duration stays 100).
    local comp = gear.party.recruit('woodelf', {experience = h:experience() or 0})
    if comp then
        gear.wait(3)
        local px, py, pl = h:position()
        comp:teleport(px + 60, py + 60, pl)
        comp:learn(40, 5)
        gear.wait(2)
        try(comp, 'companion', 100, 'companion root')
        try(comp, 'companion', 50, 'companion root')
    else
        print('no companion recruited')
    end
    gear.emit('spell-tuning.configure', {hero_duration = 100, companion_duration = 100})
    AU.quit(failures == 0 and 0 or 1)
end
gear.task(function() local ok, e = pcall(main) if not ok then print('ERROR ' .. tostring(e)) AU.quit(2) end end)
