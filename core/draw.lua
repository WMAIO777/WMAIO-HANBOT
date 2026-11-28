-- QWER range rings. The key panel is not part of this collection.

local M = {}

local S = {
  menu = nil,
  pool = {},
  used = 0,
  watches = {},
}

local function val(v)
  if type(v) == "function" then return v() end
  return v
end

local function now()
  local t = game and game.time
  t = val(t)
  if type(t) ~= "number" then return 0 end
  return t
end

local function argb(a, r, g, b)
  if graphics and graphics.argb then return graphics.argb(a, r, g, b) end
  return a * 16777216 + r * 65536 + g * 256 + b
end

local function on(node, fallback)
  if not node or not node.get then return fallback and true or false end
  local v = node:get()
  if v == nil then return fallback and true or false end
  return v and true or false
end

local function style_index()
  local node = S.menu and S.menu.draws and S.menu.draws.circleStyle
  local v = tonumber(node and node.get and node:get()) or 7
  if v < 1 then return 1 end
  if v > 9 then return 9 end
  return v
end

local function spell_range(slot)
  if not player or not player.spellSlot or not slot then return 0 end
  local sp = player:spellSlot(slot)
  if not sp then return 0 end
  local r = tonumber(sp.displayRange) or 0
  if r < 50 then return 0 end
  return r
end

local function effect_type(style)
  if not graphics then return nil end
  if style == 2 then return graphics.CIRCLE_GLOW end
  if style == 3 then return graphics.CIRCLE_GLOW_BOLD end
  if style == 4 then return graphics.CIRCLE_GLOW_LIGHT end
  if style == 5 then return graphics.CIRCLE_FILL end
  if style == 6 then return graphics.CIRCLE_FIRE end
  if style == 7 then return graphics.CIRCLE_RAINBOW end
  if style == 8 then return graphics.CIRCLE_GLOW_RAINBOW end
  if style == 9 then return graphics.CIRCLE_RAINBOW_BOLD end
  return nil
end

local function hide_rest()
  local i = S.used + 1
  while S.pool[i] do
    local obj = S.pool[i].obj
    if obj and obj.hide then obj:hide() end
    i = i + 1
  end
end

local function ring(pos, radius, color, style)
  if not pos or not radius or radius <= 0 or not graphics then return end
  S.used = S.used + 1
  local slot = S.pool[S.used]
  if not slot then
    slot = {}
    S.pool[S.used] = slot
  end
  local kind = effect_type(style)
  if kind and graphics.create_effect then
    if slot.kind ~= kind or not slot.obj then
      if slot.obj and slot.obj.hide then slot.obj:hide() end
      slot.obj = graphics.create_effect(kind)
      slot.kind = kind
      if slot.obj and slot.obj.show then slot.obj:show() end
    end
    if slot.obj and slot.obj.update_circle then
      slot.obj:update_circle(pos, radius, 8, color)
      return
    end
  end
  if slot.obj and slot.obj.hide then slot.obj:hide() end
  if graphics.draw_circle then
    local n = 48
    if radius > 800 then n = 80 end
    if radius > 2000 then n = 112 end
    graphics.draw_circle(pos, radius, 2, color, n)
  end
end

local function paint_ranges()
  local draws = S.menu and S.menu.draws
  if not draws or not player or not player.pos or player.isDead then return end
  local style = style_index()
  local spots = {
    { draws.rangeQ, _Q, argb(180, 120, 200, 255) },
    { draws.rangeW, _W, argb(180, 120, 230, 140) },
    { draws.rangeE, _E, argb(180, 255, 210, 120) },
    { draws.rangeR or draws.rangeRSelf, _R, argb(180, 255, 120, 150) },
  }
  local i = 1
  while i <= #spots do
    local row = spots[i]
    if on(row[1], false) then
      ring(player.pos, spell_range(row[2]), row[3], style)
    end
    i = i + 1
  end
end

local function paint_slider()
  local t = now()
  local i = 1
  while i <= #S.watches do
    local w = S.watches[i]
    local v = tonumber(w.node:get())
    if v and v ~= w.last then
      w.last = v
      w.radius = v
      w.until_t = t + 0.45
    end
    local left = w.until_t - t
    if left > 0 and w.radius and w.radius > 0 and player and player.pos and not player.isDead then
      local a = math.floor(180 * (left / 0.45))
      if a < 0 then a = 0 end
      ring(player.pos, w.radius, argb(a, 180, 220, 255), style_index())
    end
    i = i + 1
  end
end

local function watch(node)
  if not node or not node.get then return end
  S.watches[#S.watches + 1] = { node = node, last = tonumber(node:get()), until_t = 0, radius = 0 }
end

function M.init(menu)
  S.menu = menu
  S.watches = {}
  local draws = menu and menu.draws
  if draws then
    watch(draws.killRange)
    watch(draws.eTrackRange)
  end
end

function M.paint()
  if not player then return end
  S.used = 0
  paint_ranges()
  paint_slider()
  hide_rest()
end

return M
