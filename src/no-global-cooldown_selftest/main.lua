-- A self test of the no-global-cooldown mod, for runs without a player:
--
--     Sacred.exe -gear-auto -gear-instance=nogcd -gear-load=10 -gear-mods=no-global-cooldown,no-global-cooldown_selftest
--
-- The hero uses one combat art (or spell) and the test looks at the regeneration of all his abilities afterwards: with the mod only the
-- ability in use regenerates (its `regen` is above 0), without it (config expect_separate = false, mod not loaded) the abilities of its
-- group do as well. Results: GearAutomation\<instance>\no-global-cooldown.json.

if not gear.auto then
    print('no automation (start the game with -gear-auto): nothing to do')
    return
end

local A, cfg, W = gear.auto, gear.config, gear.world
local results = {passed = 0, failed = 0, notes = {}}
local function check(name, ok, detail)
    if ok then results.passed = results.passed + 1 else results.failed = results.failed + 1 end
    print(('%s %s%s'):format(ok and 'PASS' or 'FAIL', name, detail ~= nil and (': ' .. tostring(detail)) or ''))
end
local function note(key, value) results.notes[key] = value; print(('NOTE %s = %s'):format(key, gear.json.encode(value))) end
local function finish()
    print(('%d passed, %d failed'):format(results.passed, results.failed))
    A.write('no-global-cooldown.json', gear.json.encode(results))
    if cfg.quit then A.quit(results.failed == 0 and 0 or 1) end
end

local function cooling(hero)
    local out = {}
    for _, a in ipairs(hero:abilities() or {}) do
        if (a.regen or 0) > 0.5 then out[#out + 1] = a.id end
    end
    return out
end

gear.task(function()
    A.wait_for_menu(cfg.timeout_menu)
    if not A.wait_for_game(cfg.timeout_game) then
        check('game with a hero', false)
        return finish()
    end
    gear.wait(3)
    -- a battle mage companion: many spells that need no target, whatever hero the savegame has
    local hero = gear.party.recruit('battlemage', {experience = 2000000})
    if not hero then
        check('a battle mage joins the party', false)
        return finish()
    end
    gear.wait(2)
    local x, y, layer = hero:position()
    -- teach it some spells that need no target
    local taught = 0
    for id = 1, 60 do
        local d = gear.data.abilities[id]
        if d and (d.target_mode == 0 or d.target_mode == 2 or d.target_mode == 3 or d.target_mode == 5) and (d.regen_base or 0) >= 4 and taught < 10 then
            -- read a rune, as a player does (`hero:learn` files the art in the other group); a rune of another class stays unread
            local rune = not hero:ability(id) and gear.classes.runes()[id]
            local item = rune and W.spawn(rune[1], x, y)
            if item then
                hero:pickup(item.id)
                hero:use_item(item.id)
                gear.wait(0.2)
                if hero:ability(id) then taught = taught + 1 end
            end
        end
    end
    note('taught', taught)
    -- new spells start out regenerating: wait until all are ready
    for _ = 1, 100 do
        gear.wait(1)
        if #cooling(hero) == 0 then break end
    end
    local abilities = hero:abilities() or {}
    local arts = {}
    for _, a in ipairs(abilities) do
        local d = gear.data.abilities[a.id]
        if a.ready and (a.regen_max or 0) > 3 and d and (d.target_mode == 0 or d.target_mode == 3) then arts[#arts + 1] = a.id end
    end
    do local l = {} for _, a in ipairs(abilities) do local d = gear.data.abilities[a.id]; l[#l+1] = {a.id, a.art, a.ready, a.regen_max, d and d.target_mode} end note('abilities', l) end
    note('arts', arts)
    check('the hero knows arts that can be used without a target', #arts >= 2, #arts)
    if #arts < 2 then return finish() end
    local used
    local before = cooling(hero)
    note('cooling before', before)
    for _, id in ipairs(arts) do
        local ok = hero:order_ability(id, x + 300, y + 300)
        gear.wait(1.2)
        local now = cooling(hero)
        if #now > 0 then used = id; note('used', id); note('cooling after', now); break end
    end
    check('an art was used and went on cooldown', used ~= nil)
    if used then
        local now = cooling(hero)
        local others = 0
        for _, id in ipairs(now) do if id ~= used then others = others + 1 end end
        if cfg.scope == 'buffs' then
            -- setting scope = 'buffs': an attack still starts the group's cooldown, but not that of the buffs of the group
            local buffs_cooling, attacks_cooling = 0, 0
            for _, id in ipairs(now) do
                local d = gear.data.abilities[id]
                if id ~= used then
                    if d and d.target_mode == 2 then buffs_cooling = buffs_cooling + 1 else attacks_cooling = attacks_cooling + 1 end
                end
            end
            note('cooling', {buffs = buffs_cooling, attacks = attacks_cooling})
            check('an attack puts no buff on cooldown', buffs_cooling == 0, buffs_cooling)
            check('an attack still shares the cooldown with the other attacks of its group', attacks_cooling > 0, attacks_cooling)
            -- a buff then goes on cooldown alone (the auras of the hero switch on and off: they show a cooldown only when they were cast)
            local candidates = {}
            for _, a in ipairs(hero:abilities() or {}) do
                local d = gear.data.abilities[a.id]
                if a.ready and d and d.target_mode == 2 and (a.regen_max or 0) > 3 then candidates[#candidates + 1] = a.id end
            end
            note('buffs', candidates)
            check('the hero has buffs that are still ready after the attack', #candidates > 0)
            local cast
            for _, buff in ipairs(candidates) do
                gear.wait(3)
                hero:order_ability(buff, x, y)
                for _ = 1, 6 do
                    gear.wait(0.7)
                    local now2, own = cooling(hero), false
                    for _, id in ipairs(now2) do if id == buff then own = true end end
                    if own then
                        cast = buff
                        local buffs2 = 0
                        for _, id in ipairs(now2) do
                            local d = gear.data.abilities[id]
                            if id ~= buff and d and d.target_mode == 2 then buffs2 = buffs2 + 1 end
                        end
                        note('buff cooling', {buff = buff, cooling = now2})
                        check('a buff goes on cooldown, and no other buff does', buffs2 == 0, buffs2)
                        break
                    end
                end
                if cast then break end
            end
            note('buff that showed a cooldown', cast)
        elseif cfg.expect_separate then
            check('only the art in use regenerates', others == 0, #now .. ' cooling, others ' .. others)
            local own = hero:ability(used)
            check('the art in use has its own full cooldown, and no more', own.regen <= own.regen_max + 0.05 and own.regen > own.regen_max - 3,
                ('%.1f of %.1f'):format(own.regen, own.regen_max))
            -- a second art of the arts list can be used at once
            local second
            for _, id in ipairs(arts) do if id ~= used then second = id; break end end
            local a2 = second and hero:ability(second)
            check('another art is still ready right after', a2 ~= nil and a2.ready == true, a2 and a2.regen)
        else
            note('baseline: others cooling', others)
            check('baseline: the group cooldown shows (others cool too)', others > 0, others)
        end
    end
    finish()
end)
