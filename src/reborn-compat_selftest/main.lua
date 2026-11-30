-- ReBorn compatibility suite (see mod.lua). Every step prints `RBC START <id>` and then `RBC PASS|WARN|FAIL|SKIP <id> <detail>`; a START without
-- an answer is a crash or a hang, which the runner (tools/reborn-compat.ps1) reads from the log, puts into skip.txt and restarts the game, so a
-- run always reaches the end. Files next to this one, written by the runner: skip.txt (step ids not to run, one per line) and only.txt (when
-- present: only the steps whose id starts with one of its lines).
if not gear.auto then
    print('no automation (start the game with -gear-auto): nothing to do')
    return
end
local A, cfg = gear.auto, gear.config
local OT = gear.data.object_types

local counts = {PASS = 0, WARN = 0, FAIL = 0, SKIP = 0}
local results = {}

local function lines(name)
    local text = gear.read(name)
    local set, list = {}, {}
    for line in (text or ''):gmatch('[^\r\n]+') do
        line = line:gsub('^%s+', ''):gsub('%s+$', '')
        if line ~= '' then set[line] = true list[#list + 1] = line end
    end
    return set, list
end
local skip = lines('skip.txt')
local _, only = lines('only.txt')
local split = lines('split.txt')

local function wanted(id)
    if #only == 0 then return true end
    for _, prefix in ipairs(only) do if id:sub(1, #prefix) == prefix then return true end end
    return false
end

local function hero_ok()
    local h = gear.world.hero()
    return h ~= nil and not h:is_dead()
end

-- A game with a living hero and no dialog: closes message boxes, loads the savegame again after a death or a return to the menu.
local function ensure_game()
    for _ = 1, 3 do
        local s = A.state()
        if s.in_game and hero_ok() then
            if s.dialog then A.press('escape') gear.wait(0.3) else return true end
        else
            A.load_save(1)
            A.wait_for_game(90)
            gear.wait(3)
        end
    end
    return hero_ok()
end

local function close_windows()
    for _, w in ipairs(gear.ui.windows()) do
        if w.visible and w.name ~= 'UI_WND_TASKBAR' then A.show_window(w.name, false) end
    end
    gear.wait(0.3)
end

local function step(id, fn)
    if not wanted(id) then return end
    if skip[id] then
        counts.SKIP = counts.SKIP + 1
        print(('RBC SKIP %s'):format(id))
        return
    end
    print(('RBC START %s'):format(id))
    local ok, status, detail = pcall(function() ensure_game() return fn() end)
    if not ok then status, detail = 'FAIL', tostring(status) end
    status = status or 'PASS'
    counts[status] = (counts[status] or 0) + 1
    results[#results + 1] = {id = id, status = status, detail = detail}
    print(('RBC %s %s %s'):format(status, id, detail and tostring(detail) or ''))
end

local function near_hero(dx, dy)
    local x, y, layer = gear.world.hero():position()
    return x + (dx or 0), y + (dy or 0), layer
end

---------------------------------------------------------------------------------------------------------------------------------
-- Windows: open each one, click every control that appeared with it
---------------------------------------------------------------------------------------------------------------------------------
-- Not clicked: what ends or damages the run (the menu's quit, the savegame window's delete), the HUD that is always there.
local WINDOW_SKIP = {UI_WND_TASKBAR = true, UI_WND_ESCMENU = true, UI_WND_SAVEGAME = true, UI_WND_NETINFO = true, UI_WND_NETPORTRAIT = true}

local function node_key(n)
    return ('%s|%d|%d|%d|%d|%d'):format(n.group, n.vtable, math.floor(n.x), math.floor(n.y), math.floor(n.width), math.floor(n.height))
end

local function window_step(name)
    close_windows()
    local before = {}
    for _, n in ipairs(A.ui()) do before[node_key(n)] = true end
    if not A.show_window(name, true) then return 'WARN', 'the window could not be opened' end
    gear.wait(0.8)
    A.screenshot('win-' .. name)
    local nodes = A.ui()
    local parent_of = {}
    for _, n in ipairs(nodes) do if n.parent > 0 then parent_of[n.parent] = true end end
    local targets, seen = {}, {}
    for _, n in ipairs(nodes) do
        if n.parent > 0 and not parent_of[n.index] and n.width > 3 and n.height > 3 and not before[node_key(n)] then
            local key = math.floor(n.x + n.width / 2) .. ',' .. math.floor(n.y + n.height / 2)
            if not seen[key] then seen[key] = true targets[#targets + 1] = n end
        end
    end
    local clicked, popups = 0, 0
    for i, n in ipairs(targets) do
        if i > 80 then break end
        A.ui_click(n)
        clicked = clicked + 1
        gear.wait(0.25)
        local s = A.state()
        if s.dialog then popups = popups + 1 A.press('escape') gear.wait(0.25) end
        if not s.in_game or not hero_ok() then
            return 'FAIL', ('left the game after %d clicks (control at %d,%d)'):format(clicked, n.x, n.y)
        end
        local w = gear.ui.window(name)
        if w and not w.visible then A.show_window(name, true) gear.wait(0.3) end
    end
    for i, n in ipairs(targets) do
        if i > 40 then break end
        A.ui_click(n, nil, 'rbutton')
        gear.wait(0.2)
        if A.state().dialog then A.press('escape') gear.wait(0.2) end
        if not hero_ok() then return 'FAIL', 'hero lost after a right click' end
    end
    close_windows()
    return 'PASS', ('%d controls, %d message boxes'):format(clicked, popups)
end

---------------------------------------------------------------------------------------------------------------------------------
-- Creature types, item types
---------------------------------------------------------------------------------------------------------------------------------
local ITEM_KINDS = {[5] = true, [6] = true, [8] = true, [9] = true, [13] = true, [16] = true, [17] = true, [18] = true, [19] = true,
                    [20] = true, [21] = true, [22] = true, [23] = true, [24] = true, [27] = true}
local function type_lists()
    local creatures, items = {}, {}
    for id = 1, 0x7E5F do
        local k = OT:kind(id)
        if k == 3 then creatures[#creatures + 1] = id elseif k and ITEM_KINDS[k] then items[#items + 1] = id end
    end
    return creatures, items
end

-- Fixed windows of type ids (the same steps on every build, so runs can be compared); a window that crashed the game is run again one type at a
-- time (the runner lists it in split.txt), which names the type.
local function batches(list, size, prefix)
    local out, by = {}, {}
    for _, id in ipairs(list) do
        local w = math.floor((id - 1) / size) * size + 1
        if not by[w] then by[w] = {first = w, ids = {}} out[#out + 1] = by[w] end
        local ids = by[w].ids
        ids[#ids + 1] = id
    end
    return out
end

local function creature_batch(b)
    local made, errors = {}, {}
    local x, y = near_hero(0, 0)
    for i, id in ipairs(b.ids) do
        local c, err = gear.world.spawn(id, x + 200 + (i % 8) * 40, y - 200 + math.floor(i / 8) * 40, {})
        if c then made[#made + 1] = c else errors[#errors + 1] = id .. ':' .. tostring(err) end
        if not hero_ok() then break end
    end
    gear.wait(0.4)
    for _, c in ipairs(made) do pcall(function() c:remove() end) end
    gear.wait(0.2)
    local status = #errors == 0 and 'PASS' or 'WARN'
    return status, ('%d of %d spawned%s'):format(#made, #b.ids, #errors > 0 and ('; refused: ' .. table.concat(errors, ' ', 1, math.min(#errors, 6))) or '')
end

local function item_batch(b)
    local x, y = near_hero(0, 0)
    local spawned, errors = 0, {}
    for i, id in ipairs(b.ids) do
        local c, err = gear.world.spawn(id, x + 150 + (i % 8) * 30, y + math.floor(i / 8) * 30, {})
        if c then spawned = spawned + 1 else errors[#errors + 1] = id .. ':' .. tostring(err) end
    end
    gear.wait(0.4)
    local found, exported = 0, 0
    for _, it in ipairs(gear.world.items_near(x + 250, y + 100, 700, {limit = 200})) do
        found = found + 1
        local okx, bytes = pcall(gear.inv.export, it.id)
        if okx and bytes then exported = exported + 1 end
        pcall(gear.inv.destroy, it.id)
    end
    gear.wait(0.2)
    local status = (#errors == 0 and found >= spawned) and 'PASS' or 'WARN'
    return status, ('%d spawned, %d found on the ground, %d exported%s'):format(spawned, found, exported,
        #errors > 0 and ('; refused: ' .. table.concat(errors, ' ', 1, math.min(#errors, 6))) or '')
end

---------------------------------------------------------------------------------------------------------------------------------
-- Abilities: learn, use on a foe, forget
---------------------------------------------------------------------------------------------------------------------------------
local routed = {}
gear.on('ability.route', function(t, art) routed[art] = (routed[art] or 0) + 1 end)
local foe

local function get_foe(h)
    if foe and not foe:is_dead() then return foe end
    local x, y, layer = h:position()
    for _, c in ipairs(gear.world.creatures_near(x, y, 3500, {layer = layer})) do
        if not c:is_dead() and h:is_enemy(c) and not c:is_hero() then foe = c return c end
    end
    for _, m in ipairs(OT:search('wolf', 20)) do
        if OT:kind(m.id) == 3 then
            local c = gear.world.spawn(m.id, x + 200, y, {})
            if c then foe = c return c end
        end
    end
end

local function ability_step(id)
    local h = gear.world.hero()
    local rec = gear.data.abilities[id]
    if not rec then return 'WARN', 'no record' end
    pcall(function() h:forget(id) end)
    local learned = h:learn(id, 1)
    gear.wait(0.2)
    local f = get_foe(h)
    local x, y = h:position()
    if f then
        pcall(function() f:set_modifiers({health = 40, taken = 0.5}) f:teleport(x + 60, y - 60) end)
        gear.wait(0.3)
    end
    routed[id] = nil
    local ordered = h:order_ability(id, f or h)
    local acted = false
    for _ = 1, 10 do
        gear.wait(0.15)
        local act = h:action()
        if act == 'busy' or act == 'ability' then acted = true end
    end
    h:order_move(x, y)
    gear.wait(0.3)
    pcall(function() h:forget(id) end)
    local detail = ('learned %s, ordered %s, ran %s, routed %s'):format(tostring(learned), tostring(ordered), tostring(acted), tostring(routed[id] or 0))
    if not hero_ok() then return 'FAIL', 'hero died: ' .. detail end
    return (ordered and (acted or (routed[id] or 0) > 0)) and 'PASS' or 'WARN', detail
end

---------------------------------------------------------------------------------------------------------------------------------
gear.task(function()
    A.wait_for_menu(cfg.timeout_menu)
    if not A.wait_for_game(cfg.timeout_game) then
        print('RBC FAIL game no hero after the savegame loaded')
        if cfg.quit then A.quit(1) end
        return
    end
    gear.wait(4)
    step('game', function() return 'PASS', 'hero ' .. tostring(gear.world.hero():type()) end)

    for _, w in ipairs(gear.ui.windows()) do
        if not WINDOW_SKIP[w.name] then step('win:' .. w.name, function() return window_step(w.name) end) end
    end

    local creatures, items = type_lists()
    local function type_steps(prefix, list, size, fn)
        for _, b in ipairs(batches(list, size)) do
            local id = ('%s:%05d'):format(prefix, b.first)
            if split[id] then
                for _, t in ipairs(b.ids) do
                    step(('%s/%05d'):format(id, t), function() return fn({first = t, ids = {t}}) end)
                end
            else
                step(id, function() return fn(b) end)
            end
        end
    end
    type_steps('crt', creatures, 64, creature_batch)
    type_steps('itm', items, 64, item_batch)

    local ids = gear.data.abilities:ids()
    for _, id in ipairs(ids) do
        if id >= 1000 then step(('art:%04d'):format(id), function() return ability_step(id) end) end
    end
    for _, id in ipairs(ids) do
        if id < 1000 then step(('spl:%04d'):format(id), function() return ability_step(id) end) end
    end

    A.write('reborn-compat.json', gear.json.encode({counts = counts, results = results}))
    print(('RBC END %d pass, %d warn, %d fail, %d skipped'):format(counts.PASS, counts.WARN, counts.FAIL, counts.SKIP))
    if cfg.quit then A.quit(counts.FAIL == 0 and 0 or 1) end
end)
