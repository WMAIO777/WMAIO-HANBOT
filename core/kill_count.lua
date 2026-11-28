-- Kill marks. Scan enemies on cb.tick. cb.draw only paints stored numbers.

local Units = module.load(header.id, "core/units")

local M = {}

local S = {
  menu = nil,
  by = {},
  list = {},
}

local function on(node)
  if not node or not node.get then return false end
  local v = node:get()
  if v == nil then return false end
  return v and true or false
end

local function num(node, fallback)
  if not node or not node.get then return fallback end
  local v = tonumber(node:get())
  if not v then return fallback end
  return v
end

local function dist_to(pos, x, z)
  if not pos then return 1e9 end
  local dx = (pos.x or 0) - x
  local dz = (pos.z or 0) - z
  return math.sqrt(dx * dx + dz * dz)
end

local function record(id)
  local rec = S.by[id]
  if rec then return rec end
  rec = { n = 0, x = 0, y = 0, z = 0, alive = false, dead = true, fresh = false }
  S.by[id] = rec
  S.list[#S.list + 1] = rec
  return rec
end

function M.init(menu)
  S.menu = menu
end

function M.tick()
  if not player or not player.pos then return end
  local list = Units.enemies()
  local draws = S.menu and S.menu.draws
  local range = num(draws and draws.killRange, 2000)
  local i = 1
  while i <= #S.list do
    S.list[i].fresh = false
    i = i + 1
  end
  i = 1
  while i <= #list do
    local hero = list[i]
    i = i + 1
    if hero and hero.pos then
      local id = hero.networkID
      if type(id) == "number" and id ~= 0 then
        local rec = record(id)
        local x = hero.pos.x or 0
        local y = hero.pos.y or 0
        local z = hero.pos.z or 0
        local dead = hero.isDead and true or false
        if rec.alive and dead and dist_to(player.pos, x, z) <= range then
          rec.n = rec.n + 1
        end
        rec.alive = not dead
        rec.dead = dead
        rec.x = x
        rec.y = y
        rec.z = z
        rec.fresh = true
      end
    end
  end
end

function M.paint()
  local draws = S.menu and S.menu.draws
  if not on(draws and draws.killCount) then return end
  if not graphics or not graphics.draw_text_2D then return end
  local color = graphics.argb and graphics.argb(230, 255, 236, 170) or 0xFFE6ECAA
  local i = 1
  while i <= #S.list do
    local rec = S.list[i]
    if rec.fresh and not rec.dead and rec.n > 0 then
      local sp
      if graphics.world_to_screen_xyz then
        sp = graphics.world_to_screen_xyz(rec.x, rec.y, rec.z)
      elseif graphics.world_to_screen then
        sp = graphics.world_to_screen(vec3(rec.x, rec.y, rec.z))
      end
      if sp and sp.x and sp.y then
        graphics.draw_text_2D(tostring(rec.n), 16, sp.x - 4, sp.y + 18, color)
      end
    end
    i = i + 1
  end
end

return M
