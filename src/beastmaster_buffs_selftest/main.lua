-- A battle mage companion's Steinhaut (shared by the companions mod with the hero you play) also reaches a Beastmaster ally and ends with it.
-- Needs the companions setting buffs = always (seed GearAutomation\<instance>\gear_mods.json: {"mods":{"companions":{"settings":{"buffs":"always"}}}}):
--     Sacred.exe -gear-auto -gear-instance=bbuffs -gear-load=10 -gear-mods=sacred-theme,companions,beastmaster,beastmaster_buffs_selftest
if not gear.auto then return end
local A, party = gear.auto, gear.party
local res = {passed = 0, failed = 0}
local function check(n, ok, d)
    if ok then res.passed = res.passed + 1 else res.failed = res.failed + 1 end
    print((ok and 'PASS ' or 'FAIL ') .. n .. (d ~= nil and (': ' .. tostring(d)) or ''))
end
local function entry(c, effect)
    for _, e in ipairs(c and c:effects() or {}) do
        if e.source == 2 and e.effect == effect then return e end
    end
end
local PHYSICAL = 7      -- Steinhaut's physical resistance entry
gear.task(function()
    A.wait_for_menu(120)
    A.wait_for_game(180)
    gear.wait(2)
    local h = party.leader()
    local ally_id, pet_id
    gear.emit('beastmaster.recruit', 567, 'ally', function(i) ally_id = i end)
    gear.emit('beastmaster.recruit', 516, 'pet', function(i) pet_id = i end)
    check('an ally and a pet were taken along', ally_id ~= nil and pet_id ~= nil)
    local m = party.recruit('battlemage', {experience = 500000})
    gear.wait(1)
    m:learn(2, 10)
    local got = gear.wait_until(function() return entry(h, PHYSICAL) end, 60)
    check('the hero gets the mage\'s Steinhaut', got)
    gear.wait(1)
    local ally = ally_id and gear.world.object(ally_id)
    local pet = pet_id and gear.world.object(pet_id)
    local mine, theirs = entry(ally, PHYSICAL), entry(m, PHYSICAL)
    check('the ally gets it too', mine ~= nil)
    check('the pet does not (no speed part in Steinhaut)', pet ~= nil and not entry(pet, PHYSICAL))
    check('the ally\'s is half as strong as the mage\'s',mine and theirs and math.abs(mine.value - theirs.value / 2) < 1,
        mine and theirs and (mine.value .. ' / ' .. theirs.value))
    A.screenshot('beasts-stone')
    local gone = gear.wait_until(function() return not entry(m, PHYSICAL) end, 90)
    gear.wait(2)
    check('it ends for the ally with the mage\'s own',gone and not entry(ally, PHYSICAL))
    A.write('beastmaster-buffs.json', gear.json.encode(res))
    print(('%d passed, %d failed'):format(res.passed, res.failed))
    A.quit(res.failed == 0 and 0 or 1)
end)
