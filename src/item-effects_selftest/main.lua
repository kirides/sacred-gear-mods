-- Self test of item-effects (Sacred.exe -gear-auto -gear-load=N -gear-mods=item-effects,item-effects_selftest): a gladiator that carries the Thunderbringer has thunder
-- on the hammer's model, a wolf with one and then with all four Pest Lord pieces gets the mist only with all four.
if not gear.auto then return end
local A, W = gear.auto, gear.world
local res = {passed = 0, failed = 0}
local function check(n, ok, d)
    if ok then res.passed = res.passed + 1 else res.failed = res.failed + 1 end
    print((ok and 'PASS ' or 'FAIL ') .. n .. (d ~= nil and (': ' .. tostring(d)) or ''))
end
local function has(c, key)
    for _, a in ipairs(gear.pfx.attached(c)) do if a.key == key then return true end end
    return false
end
local S = W.ENUMS.equipment_slot
gear.task(function()
    A.wait_for_menu(120)
    if not A.wait_for_game(180) then A.quit(1) return end
    gear.wait(3)
    local hx, hy = W.hero():position()
    local wolf = assert(W.spawn('WOLF.GRN', hx + 150, hy + 100))
    local wolf2 = assert(W.spawn(8, hx + 150, hy - 100))   -- a dwarf wears the set
    local function give(c, t, slot)
        local item, err = W.spawn(t, hx + 40, hy + 40)
        check('spawn ' .. t, item ~= nil, err)
        if item then check('carry ' .. t, c:carry(slot, item)) end
        gear.wait(1.2)
    end
    -- the hammer in the hands of a gladiator: the thunder is placed on the model
    local glad = assert(W.spawn(2, hx + 260, hy + 60))
    local before = gear.pfx.item_effect_stats()
    give(glad, 6180, S.WEAPON)
    gear.wait(1)
    local after = gear.pfx.item_effect_stats()
    check('thunder placed on the hammer model', after.placed > before.placed and after.created >= 2, gear.json.encode(after))
    check('the hammer model has the root bone', after.no_bone == before.no_bone, gear.json.encode(after))
    A.screenshot('thunderbringer')
    gear.wait(0.3)
    A.screenshot('thunderbringer-2')
    gear.wait(0.3)
    A.screenshot('thunderbringer-3')
    give(wolf2, 6181, S.HEAD)
    give(wolf2, 6182, S.BODY)
    give(wolf2, 6183, S.GLOVES)
    check('no mist with three pieces', not has(wolf2, 'bind:item-effects:set:pest-lord:4'))
    give(wolf2, 6184, S.SHOULDER)
    check('mist with four pieces', has(wolf2, 'bind:item-effects:set:pest-lord:4'))
    gear.wait(2)
    A.screenshot('pest-lord')
    print(('PASSED %d FAILED %d'):format(res.passed, res.failed))
    A.quit(res.failed == 0 and 0 or 1)
end)
