-- Self test of the party window's "Looks like" button (copy of the game folder):
--   Sacred.exe -gear-auto -gear-instance=cmodel -gear-load=N -gear-mods=companions,companions_model_selftest
-- Recruits a companion, opens the party window and the companion's Tactics, clicks "Looks like", picks a creature in the picker
-- with the keyboard, checks the model and that it survives a savegame-independent re-apply, then clicks "Own".
if not gear.auto then return end
local A = gear.auto
local cfg = gear.config
local party = gear.party
local results = {passed = 0, failed = 0, checks = {}}
local function check(name, ok, detail)
    results.checks[#results.checks + 1] = {name = name, ok = ok and true or false, detail = detail}
    if ok then results.passed = results.passed + 1 else results.failed = results.failed + 1 end
    print(('%s %s%s'):format(ok and 'PASS' or 'FAIL', name, detail ~= nil and (': ' .. tostring(detail)) or ''))
end
local function finish()
    A.write('companions_model.json', gear.json.encode(results))
    print(('%d passed, %d failed'):format(results.passed, results.failed))
    if cfg.quit then A.quit(results.failed == 0 and 0 or 1) end
end
local function click_element(sel)
    local out = {}
    gear.emit('companions.rect', out)
    local r = out.rect and out.rect(sel)
    if not r or r.w <= 0 then return false end
    local px, py = A.ui_to_pixels(r.x + r.w / 2, r.y + r.h / 2)
    A.move(px, py)
    gear.wait(0.25)
    A.click(px, py)
    gear.wait(0.3)
    return true
end

gear.task(function()
    A.wait_for_menu(cfg.timeout_menu)
    if not A.wait_for_game(cfg.timeout_game) then check('game', false) return finish() end
    gear.wait(3)
    local comp = party.recruit('darkelf', {experience = 20000})
    check('recruit', comp ~= nil)
    if not comp then return finish() end
    gear.wait(2)
    -- the window
    for _ = 1, 4 do
        A.press(0x24) gear.wait(1.2)
        local out = {}
        gear.emit('companions.rect', out)
        local r = out.rect and out.rect('#recruit')
        if r and r.w > 0 then break end
    end
    local opened
    for _ = 1, 4 do
        click_element('#tac' .. comp.id) gear.wait(1)
        local out = {}
        gear.emit('companions.rect', out)
        local r = out.rect and out.rect('#look')
        if r and r.w > 0 then opened = true break end
    end
    check('the tactics page shows Looks like', opened)
    A.screenshot('cmodel-1-tactics')
    if not opened then return finish() end
    check('the Looks like button opens the picker', click_element('#look'))
    gear.wait(1)
    A.screenshot('cmodel-2-picker')
    -- type the search and take the first match
    A.type('eiself')
    gear.wait(0.5)
    A.screenshot('cmodel-3-search')
    A.press(0x0D) gear.wait(1.5)
    local m = comp:model()
    check('a model was chosen', m ~= nil, m)
    gear.wait(2.5)
    A.screenshot('cmodel-4-chosen')
    check('model type stays a hero', comp:type() >= 1 and comp:type() <= 9, comp:type())
    -- the size: four steps up (140%), a screenshot, back to 100%
    for _ = 1, 4 do check('Size larger', click_element('#sizenext')) end
    gear.wait(1.5)
    A.screenshot('cmodel-4b-large')
    for _ = 1, 4 do click_element('#sizeprev') end
    gear.wait(1)
    -- an ogre: its skin comes from the game's texture of the model's name
    check('the Looks like button opens the picker again', click_element('#look'))
    gear.wait(1)
    A.type('ogerkrieger') gear.wait(0.5)
    A.press(0x0D) gear.wait(3)
    check('the ogre body is set', comp:model() ~= nil and comp:model() ~= m, comp:model())
    A.screenshot('cmodel-4c-ogre')
    A.press(0x24) gear.wait(1.5) A.screenshot('cmodel-4d-ogre-clean')
    A.press(0x24) gear.wait(1.2)
    -- the skin: the picker lists the textures that fit the ogre first; choose another one
    for _ = 1, 3 do
        local out = {}
        gear.emit('companions.rect', out)
        local r = out.rect and out.rect('#skin')
        if r and r.w > 0 then break end
        gear.wait(0.5)
    end
    A.screenshot('cmodel-4e-pre')
    check('the Skin button opens the picker', click_element('#skin'))
    gear.wait(1)
    A.screenshot('cmodel-4e-skin-picker')
    A.type('ogre_metal') gear.wait(0.5)
    A.press(0x0D) gear.wait(2)
    A.press(0x24) gear.wait(1.5) A.screenshot('cmodel-4e-skin')
    A.press(0x24) gear.wait(1.2)
    -- the model is set again when the game or a load forgets it
    local ogre = comp:model()
    comp:set_model(nil)
    gear.wait(3)
    check("the mod sets the model again", comp:model() == ogre, comp:model())
    check('Own opens', click_element('#lookreset'))
    gear.wait(1.5)
    check('Own clears the model', comp:model() == nil, comp:model())
    A.screenshot('cmodel-5-own')
    finish()
end)
