if not gear.auto then return end
local A = gear.auto
local passed, failed, results = 0, 0, {}
local function check(name, ok, detail)
    if ok then passed = passed + 1 else failed = failed + 1 end
    local line = ('%s %s%s'):format(ok and 'PASS' or 'FAIL', name, detail ~= nil and (': ' .. tostring(detail)) or '')
    results[#results + 1] = line
    print('CCZN ' .. line)
end
local function finish()
    A.write('custom-classes-zones_selftest.json', gear.json.encode({passed = passed, failed = failed, results = results}))
    print(('CCZN %d passed, %d failed'):format(passed, failed))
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
    gear.emit('custom-classes.take', ser.id, 'zonetest')
    gear.wait(3)
    party.control(ser)
    gear.wait(3)
    check('the copy exists', gear.data.abilities[2012] ~= nil and gear.data.abilities[2012].base == 1052)
    check('hero knows the copy', ser:ability(2012) ~= nil)

    local x, y = ser:position()
    -- a hostile creature to copy the allegiance from, and a sturdy foe in front of the caster
    local template
    for _, c in ipairs(gear.world.creatures_near(x, y, 4000, {limit = 300})) do
        if c.id ~= ser.id and ser:is_enemy(c) and not c:is_hero() then template = c break end
    end
    check('a hostile creature to copy', template ~= nil)
    if not template then return finish() end
    local wolf_type = gear.data.object_types:search('wolf', 5)[1].id
    local foe = assert(gear.world.spawn(wolf_type, x + 120, y + 20, {like = template}))
    foe:set_modifiers{health = 60, damage = 0}
    gear.wait(1)
    local hp0 = foe:hp()

    for _ = 1, 60 do
        local a = ser:ability(2012)
        if a and a.ready then break end
        gear.wait(0.5)
    end
    local z0 = gear.zones.stats()
    check('cast the copy', ser:order_ability(2012, x + 250, y))
    gear.wait(2)
    A.screenshot('zone-2s')
    check('the art made a zone', #gear.zones.list() >= 1, #gear.zones.list())
    check('and a sentry', #gear.zones.sentries() >= 1, #gear.zones.sentries())
    gear.wait(3)
    A.screenshot('zone-5s')
    local z1 = gear.zones.stats()
    check('the zone ticked', z1.ticks > z0.ticks, z1.ticks - z0.ticks)
    check('the sentry fired', z1.volleys > z0.volleys, z1.volleys - z0.volleys)
    check('the foe lost health', foe:hp() < hp0, hp0 .. ' -> ' .. foe:hp())
    gear.wait(8)
    check('zone and sentry ended', #gear.zones.list() == 0 and #gear.zones.sentries() == 0)
    party.control(main)
    finish()
end)
