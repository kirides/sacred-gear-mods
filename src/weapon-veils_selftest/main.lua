-- Self test of weapon-veils (Sacred.exe -gear-auto -gear-load=N -gear-mods=weapon-veils,weapon-veils_selftest): four gladiators hold the four weapons and fight wolves; the effects must be placed
-- (item effect stats) and screenshots are taken idle and in the swings.
if not gear.auto then return end
local A, W = gear.auto, gear.world
local ONLY = nil      -- 1 to 4: show a single weapon (a fighter on its own, for pictures); nil: all four
local res = {passed = 0, failed = 0}
local function check(n, ok, d)
    if ok then res.passed = res.passed + 1 else res.failed = res.failed + 1 end
    print((ok and 'PASS ' or 'FAIL ') .. n .. (d ~= nil and (': ' .. tostring(d)) or ''))
end
gear.task(function()
    A.wait_for_menu(120)
    if not A.wait_for_game(180) then A.quit(1) return end
    gear.wait(4)
    local hero = W.hero()
    local hx, hy = hero:position()
    local fighters, wolves = {}, {}
    local ALL = {6190, 6191, 6192, 6193}
    local types = ONLY and {ALL[ONLY]} or ALL
    for i, t in ipairs(types) do
        local px, py = hx + 140 + 130 * ((i - 1) % 2), hy - 100 + 200 * math.floor((i - 1) / 2)
        if ONLY then px, py = hx + 200, hy + 60 end
        local g = assert(W.spawn(2, px, py))
        g:copy_allegiance(hero)
        local item = assert(W.spawn(t, hx + 40, hy + 40))
        check('carry ' .. t, g:carry(W.ENUMS.equipment_slot.WEAPON, item))
        local wolf = assert(W.spawn('WOLF.GRN', px + 70, py))
        wolf:set_modifiers{health = 60}
        for f = 0, 15 do wolf:set_allegiance{faction = f, aggressive = true}; if g:is_enemy(wolf) then break end end
        fighters[i], wolves[i] = g, wolf
    end
    gear.wait(2)
    local st = gear.pfx.item_effect_stats()
    check('the effects were placed', st.placed > 0 and st.created > 0, gear.json.encode(st))
    A.screenshot('idle')
    for i = 1, #types do fighters[i]:order_attack(wolves[i]); wolves[i]:order_attack(fighters[i]) end
    for frame = 1, 30 do
        gear.wait(0.1)
        A.screenshot(('swing-%02d'):format(frame))
    end
    print(('PASSED %d FAILED %d'):format(res.passed, res.failed))
    A.quit(res.failed == 0 and 0 or 1)
end)
