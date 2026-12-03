-- Damaging areas on the ground (dragon fire, meteors, poison clouds, walls of fire ...): which ones there are, and where is safe.
-- The game makes each of them as an effect object; Gear tells the mod about it when it is made (`pfx.select`, with the object
-- since Gear's pfx context has it), and the area is active while that object exists. Nothing is searched for: an area enters the
-- list when the game makes it and leaves it when its object is gone.

local M = {}

-- effect type -> radius in world units. `always`: only enemies make it. Others count when an enemy made them, or, where the
-- game keeps no maker (ownerless clouds), once a party hero was hurt inside one.
M.TYPES = {
    [923] = {radius = 100, always = true},  -- dragon ground fire (measured: hits up to ~90 from a patch, which lasts ~4.6 s)
    [790] = {radius = 120},     -- fire circle
    [792] = {radius = 120},     -- ground poison (Poison Mist)
    [809] = {radius = 120},     -- cloud
    [820] = {radius = 120},     -- hellfire
    [823] = {radius = 130},     -- meteor
    [1006] = {radius = 80},     -- wall of fire
    [1007] = {radius = 80},
    [1008] = {radius = 130},    -- ring of poison
}

M.MARGIN = 20           -- kept between a companion and an area's edge
M.LIFETIME = 20         -- an area is dropped after this long whatever its object says
M.CONFIRM = 3           -- a hit confirms the ownerless areas of the same type made within this many seconds of the one hit

local areas = {}        -- object id -> {object, fx, radius, born, x, y, layer, hostile}

function M.reset() areas = {} end

local function party_hero(c) return c and c:is_hero() end

-- ctx: GearPfxContext. `hero`: the hero the player controls, whose enemies are the party's.
function M.effect(ctx, hero, now)
    local kind = M.TYPES[ctx.fx]
    local o = ctx.object
    if not kind or not o or not hero then return end
    local maker = ctx.creature
    local hostile = kind.always or false
    if not hostile and maker then
        if party_hero(maker) or not hero:is_enemy(maker) then return end
        hostile = true
    end
    areas[o.id] = {object = o, fx = ctx.fx, radius = kind.radius, born = now, hostile = hostile}
end

-- A hit on a party hero: ownerless areas it stands in are hostile.
function M.hit(victim)
    if not next(areas) or not party_hero(victim) then return end
    local vx, vy, vl = victim:position()
    if not vx then return end
    local found = {}
    for _, a in pairs(areas) do
        if not a.hostile and a.x and a.layer == vl and (a.x - vx) ^ 2 + (a.y - vy) ^ 2 <= a.radius ^ 2 then found[#found + 1] = a end
    end
    for _, hit in ipairs(found) do
        for _, a in pairs(areas) do
            if a.fx == hit.fx and math.abs(a.born - hit.born) <= M.CONFIRM then a.hostile = true end
        end
    end
end

-- Drops the areas whose effect is over and reads where the others are. Once per think round.
function M.update(now)
    for id, a in pairs(areas) do
        local x, y, l
        if now - a.born <= M.LIFETIME and a.object:exists() then x, y, l = a.object:position() end
        if x then a.x, a.y, a.layer = x, y, l else areas[id] = nil end
    end
end

function M.any()
    for _, a in pairs(areas) do if a.hostile and a.x then return true end end
    return false
end

-- How deep (x, y) lies in hostile areas: 0 outside all of them.
function M.depth(x, y, layer)
    local d = 0
    for _, a in pairs(areas) do
        if a.hostile and a.x and a.layer == layer then
            local r = a.radius + M.MARGIN
            local q = (a.x - x) ^ 2 + (a.y - y) ^ 2
            if q < r * r then d = d + r - math.sqrt(q) end
        end
    end
    return d
end

function M.safe(x, y, layer) return M.depth(x, y, layer) == 0 end

-- Whether the straight way from one point to the other stays out of the areas (a start inside one does not count).
function M.clear_way(ax, ay, bx, by, layer)
    local len = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
    local steps = math.max(1, math.ceil(len / 50))
    local left = M.safe(ax, ay, layer)
    for i = 1, steps do
        local safe = M.safe(ax + (bx - ax) * i / steps, ay + (by - ay) * i / steps, layer)
        if safe then left = true elseif left then return false end
    end
    return true
end

-- A safe spot near (x, y): the cheapest by `cost(px, py)` (default: the way there) among rings around it. nil when there is none.
function M.safe_spot(x, y, layer, cost, radii)
    local best, bx, by
    for _, r in ipairs(radii or {70, 130, 190, 260, 340}) do
        for k = 0, 15 do
            local a = k * math.pi / 8
            local px, py = x + math.cos(a) * r, y + math.sin(a) * r
            if M.safe(px, py, layer) then
                local c = cost and cost(px, py) or r
                if not best or c < best then best, bx, by = c, px, py end
            end
        end
    end
    return bx, by
end

return M
