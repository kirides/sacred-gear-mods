if not gear.auto then return end
local A = gear.auto
local passed, failed, results = 0, 0, {}
local function check(name, ok, detail)
    if ok then passed = passed + 1 else failed = failed + 1 end
    local line = ('%s %s%s'):format(ok and 'PASS' or 'FAIL', name, detail ~= nil and (': ' .. tostring(detail)) or '')
    results[#results + 1] = line
    print('CCEM ' .. line)
end
local function finish()
    A.write('custom-classes-emit_selftest.json', gear.json.encode({passed = passed, failed = failed, results = results}))
    print(('CCEM %d passed, %d failed'):format(passed, failed))
    if gear.config.quit then A.quit(failed == 0 and 0 or 1) end
end

gear.task(function()
    A.wait_for_menu(120)
    if not A.wait_for_game(180) then check('game', false) return finish() end
    gear.wait(4)
    local party = gear.party
    local main = party.leader()
    local ser = party.recruit('seraphim', {experience = 120000})
    gear.wait(2)
    check('recruit seraphim', ser ~= nil)
    if not ser then return finish() end
    gear.emit('custom-classes.take', ser.id, 'emittest')
    gear.wait(3)
    party.control(ser)
    gear.wait(3)
    check('the copy exists', gear.data.abilities[2011] ~= nil and gear.data.abilities[2011].base == 1052)
    check('hero knows the copy', ser:ability(2011) ~= nil)
    local s0 = gear.pfx.stats().emitters_started or 0
    local x, y = ser:position()
    for _ = 1, 60 do
        local a = ser:ability(2011)
        if a and a.ready then break end
        gear.wait(0.5)
    end
    check('cast the copy', ser:order_ability(2011, x + 250, y))
    local t = 0
    for i, at in ipairs({0.6, 1.4, 2.4}) do
        gear.wait(at - t)
        t = at
        A.screenshot(('emit-%d'):format(i))
    end
    gear.wait(1)
    local started = (gear.pfx.stats().emitters_started or 0) - s0
    check('the art started its three emitters', started == 3, started)
    gear.wait(6)
    party.control(main)
    finish()
end)
