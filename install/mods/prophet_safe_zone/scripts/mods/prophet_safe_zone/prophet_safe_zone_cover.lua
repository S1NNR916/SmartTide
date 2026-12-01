-- Geometry shared by cover painting, pathfinding and optional movement safety.
-- Matches WizardShockwaveStageHazard._is_protected_by_tooth in Darktide 1.13.4.
local M = {}

local DEFAULT = {half_width_near = 0.625, half_width_far = 6.25, length = 25}

function M.tooth(center, tooth)
    if not center or not tooth then return nil end
    local dx, dy = tooth.x - center.x, tooth.y - center.y
    local d = math.sqrt(dx * dx + dy * dy)
    if d < 0.001 then return nil end
    return {x=tooth.x, y=tooth.y, z=tooth.z or 0,
        ux=dx/d, uy=dy/d, vx=-dy/d, vy=dx/d}
end

function M.half_width(along, cover, margin)
    cover = cover or DEFAULT
    margin = margin or 0
    return math.max(0, cover.half_width_near +
        (cover.half_width_far - cover.half_width_near) * along / cover.length - margin)
end

function M.point(shape, along, lateral)
    if not shape then return nil end
    return {x=shape.x + shape.ux * along + shape.vx * lateral,
        y=shape.y + shape.uy * along + shape.vy * lateral, z=shape.z}
end

function M.inside(px, py, shape, cover, margin)
    if not shape then return false end
    cover = cover or DEFAULT
    margin = margin or 0
    local rx, ry = px - shape.x, py - shape.y
    local along = rx * shape.ux + ry * shape.uy
    if along < margin or along > cover.length - margin then return false end
    local lateral = math.abs(rx * shape.vx + ry * shape.vy)
    return lateral <= M.half_width(along, cover, margin)
end

function M.in_any(px, py, center, tooth_positions, cover, margin)
    for i = 1, #(tooth_positions or {}) do
        local sh = M.tooth(center, tooth_positions[i])
        if M.inside(px, py, sh, cover, margin) then return true, sh end
    end
    return false
end

-- Discrete, interior targets. Navmesh/path checks decide which one is reachable.
function M.candidates(px, py, center, teeth, cover, margin)
    cover = cover or DEFAULT
    margin = margin or 0.35
    local result = {}
    local samples = {1.4, 3, 5, 8, 12, 18, 23}
    for i = 1, #(teeth or {}) do
        local sh = M.tooth(center, teeth[i])
        if sh then
            for j = 1, #samples do
                local a = samples[j]
                local h = M.half_width(a, cover, margin)
                for _, fraction in ipairs({0, -0.48, 0.48}) do
                    local p = M.point(sh, a, h*fraction)
                    if M.inside(p.x, p.y, sh, cover, margin) then
                        local dx, dy = p.x - px, p.y - py
                        p.dist2 = dx*dx + dy*dy
                        p.tooth_index = i
                        result[#result+1] = p
                    end
                end
            end
        end
    end
    table.sort(result, function(a,b) return a.dist2 < b.dist2 end)
    return result
end

-- A strictly local estimate, never an authoritative path through obstacles.
function M.euclid(a,b)
    local dx,dy,dz=a.x-b.x,a.y-b.y,(a.z or 0)-(b.z or 0)
    return math.sqrt(dx*dx+dy*dy+dz*dz)
end

return M
