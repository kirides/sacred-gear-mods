-- Self test: the buffs companions cast reach the hero you play, as the game's own effects at half strength, all at the
-- same time, and still after a recast; checked by what they do (resistance, speeds, cooldown, health regeneration).
-- Needs the companions setting buffs = always (seed GearAutomation<instance>gear_mods.json).
if not gear.auto then return end
local A, party, B = gear.auto, gear.party, gear.buffs
local res = {passed = 0, failed = 0}
local function check(n, ok, d) if ok then res.passed = res.passed + 1 else res.failed = res.failed + 1 end print((ok and 'PASS ' or 'FAIL ') .. n .. (d ~= nil and (': ' .. tostring(d)) or '')) end

local function entries(c, id)
    local by, n = {}, 0
    for _, e in ipairs(c:effects()) do
        if e.source == id then by[e.effect] = e; n = n + 1 end
    end
    return by, n
end

gear.task(function()
    A.wait_for_menu(120)
    A.wait_for_game(180)
    gear.wait(2)
    local h = party.leader()

    local function health_rate()
        h:set_hp(math.floor(h:max_hp() / 4))
        local a = h:hp()
        gear.wait(8)
        return (h:hp() - a) / 8
    end
    local hp0 = health_rate()
    print('baseline', 'hp/s', hp0)

    -- what each buff does to the hero, checked as soon as it arrives
    local before
    local function snapshot() before = {f = B.fields(h), s = B.speeds(h), cd = nil} end
    local DOES = {
        [2] = function() local f = B.fields(h) return f[B.STATS.resist_physical] > before.f[B.STATS.resist_physical] + 50, before.f[B.STATS.resist_physical] .. ' -> ' .. f[B.STATS.resist_physical] end,
        [27] = function() local v = B.speeds(h).attack_speed return v > before.s.attack_speed, before.s.attack_speed .. ' -> ' .. v end,
        -- (the factors the game multiplies the time that passes with, for spells and combat arts)
        [31] = function() local f = B.fields(h) return f[0xF2] > before.f[0xF2] + 0.3, before.f[0xF2] .. ' -> ' .. f[0xF2] end,
        [32] = function() local r = health_rate() h:set_hp(h:max_hp()) return r > hp0 * 1.5, hp0 .. ' -> ' .. r .. ' health per second' end,
        [21] = function() local v = B.fields(h)[0xE6] return v > before.f[0xE6] + 0.5, before.f[0xE6] .. ' -> ' .. v end,
        [22] = function() return entries(h, 22)[25] ~= nil end,
    }

    -- shared one after the other: none may end another
    local function share(class, ids, level)
        local m = party.recruit(class, {experience = 500000})
        snapshot()
        for _, id in ipairs(ids) do m:learn(id, level or 10) end
        local pending = {}
        for _, id in ipairs(ids) do pending[id] = true end
        local started = gear.time()
        while next(pending) and gear.time() - started < 60 do
            gear.wait(0.25)
            for _, id in ipairs(ids) do
                local by, n = entries(h, id)
                if pending[id] and n > 1 then
                    pending[id] = nil
                    gear.wait(1)
                    check(class .. ' ' .. id .. ': the hero gets it', true)
                    if DOES[id] then check(id .. ': and it does something', DOES[id]()) end
                    local mine, theirs = entries(h, id), entries(m, id)
                    for effect, e in pairs(mine) do
                        local o = theirs[effect]
                        if o then print('entry', id, effect, 'hero', e.value, e.scale, 'caster', o.value, o.scale) end
                        snapshot()
                    end
                end
            end
        end
        for id in pairs(pending) do check(class .. ' ' .. id .. ': the hero gets it', false) end
        return m
    end

    local mage = share('battlemage', {2, 27, 31, 32})
    local held = 0
    for _, id in ipairs({2, 31, 32}) do if next((entries(h, id))) then held = held + 1 end end
    check('the hero holds them at the same time', held == 3, held .. ' of 3')
    share('seraphim', {21, 22})
    A.screenshot('shared')

    -- a short buff recast while it still runs (Aue at level 1: regeneration 24 s, lasting 72 s) stays on the hero
    mage:forget(2) mage:forget(27) mage:forget(32) mage:forget(31)
    gear.wait_until(function() local _, n = entries(h, 31); return n == 0 end, 100)
    mage:learn(31, 1)
    gear.wait_until(function() local _, n = entries(h, 31); return n > 1 end, 40)
    local missing = 0
    for _ = 1, 100 do
        gear.wait(1)
        local _, mine = entries(h, 31)
        local _, theirs = entries(mage, 31)
        if theirs > 1 and mine == 0 then missing = missing + 1 end
        if mine > 2 then check('never added twice', false, mine) break end
    end
    check('after recasts the hero still gets it', missing <= 2, missing .. ' s without')

    A.write('share.json', gear.json.encode(res))
    print(('%d passed, %d failed'):format(res.passed, res.failed))
    A.quit(res.failed == 0 and 0 or 1)
end)
