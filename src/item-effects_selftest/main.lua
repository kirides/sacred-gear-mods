-- Self test of item-effects (Sacred.exe -gear-auto -gear-load=N -gear-mods=item-effects,item-effects_selftest): a wolf that carries the Thunderbringer gets the
-- thunder emitter, a wolf with one and then with all four Pest Lord pieces gets the mist only with all four.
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
    local wolf2 = assert(W.spawn('WOLF.GRN', hx + 150, hy - 100))
    local function give(c, t, slot)
        local item, err = W.spawn(t, hx + 40, hy + 40)
        check('spawn ' .. t, item ~= nil, err)
        if item then check('carry ' .. t, c:carry(slot, item)) end
        gear.wait(1.2)
    end
    give(wolf, 6180, S.WEAPON)
    check('thunder on the wolf with the hammer', has(wolf, 'bind:item-effects:thunderbringer'))
    A.screenshot('thunderbringer')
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
