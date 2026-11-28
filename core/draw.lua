-- New HUD and QWER rings. Key labels are cached once at load.
-- Champion-specific marks (ball, poison, daggers, cones) wait for that hero's spells.

local M = {}

local KEY = {
  X1MB = "后侧",
  X2MB = "前侧",
  Space = "空格",
  LMB = "左键",
  RMB = "右键",
}

local S = {
  menu = nil,
  title = "",
  slots = {},
  pool = {},
  used = 0,
  watches = {},
  muted = false,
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

local function screen()
  local w = val(graphics and graphics.width)
  local h = val(graphics and graphics.height)
  if type(w) ~= "number" then w = 1920 end
  if type(h) ~= "number" then h = 1080 end
  return w, h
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

local function blank(v)
  return v == nil or v == "" or v == "None" or v == "?" or v == "-" or v == 0
end

local function key_label(bind)
  if not bind then return "-" end
  local raw = bind.key
  if blank(raw) and type(bind.get_key) == "function" then raw = bind:get_key() end
  if blank(raw) then
    raw = bind.toggle
    if blank(raw) and type(bind.get_toggle) == "function" then raw = bind:get_toggle() end
  end
  if blank(raw) then return "-" end
  if type(raw) == "number" then
    if raw == 5 then return "后侧" end
    if raw == 6 then return "前侧" end
    if keyboard and keyboard.keyCodeToString then
      raw = keyboard.keyCodeToString(raw) or raw
    end
  end
  raw = tostring(raw)
  if KEY[raw] then return KEY[raw] end
  if #raw == 1 then return string.upper(raw) end
  if #raw > 4 then return string.sub(raw, 1, 3) end
  return raw
end

local function mute(bind)
  if bind and bind.permashow then bind:permashow(false) end
end

local function mute_once()
  if S.muted then return end
  S.muted = true
  local keys = S.menu and S.menu.keys
  if keys then
    mute(keys.combo)
    mute(keys.harass)
    mute(keys.clear)
    mute(keys.flee)
  end
  local i = 1
  while i <= #S.slots do
    mute(S.slots[i].bind)
    i = i + 1
  end
  local ps = permashow
  if not ps and module and module.internal then ps = module.internal("permashow") end
  if ps and ps.enable then ps.enable(false) end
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

local function ready(slot)
  if not player or not player.spellSlot or not slot then return false end
  local sp = player:spellSlot(slot)
  return sp and sp.state == 0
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

local function paint_panel()
  local draws = S.menu and S.menu.draws
  if not on(draws and draws.showWatermark, true) then return end
  if #S.slots == 0 or not graphics or not graphics.draw_text_2D then return end
  local sw, sh = screen()
  local width = 168
  local head = 34
  local row_h = 32
  local height = head + (#S.slots * row_h) + 8
  local x = sw - width - 28
  local y = math.floor(sh * 0.36)
  if graphics.draw_rectangle_2D then
    graphics.draw_rectangle_2D(x, y, width, height, 1, argb(150, 12, 16, 24), true)
    graphics.draw_rectangle_2D(x, y, width, height, 1, argb(180, 212, 175, 55), false)
  end
  graphics.draw_text_2D("无名缓存-" .. S.title, 15, x + 12, y + 8, argb(255, 255, 236, 180))
  local i = 1
  while i <= #S.slots do
    local row = S.slots[i]
    local ry = y + head + (i - 1) * row_h
    local hot = row.bind and row.bind.get and row.bind:get()
    local state = ready(row.slot)
    local status = state and "就绪" or "冷却"
    local color = hot and argb(255, 255, 220, 120) or argb(230, 210, 214, 220)
    graphics.draw_text_2D(row.label or "", 14, x + 12, ry, color)
    graphics.draw_text_2D(row.key or "-", 14, x + 78, ry, argb(255, 255, 236, 180))
    graphics.draw_text_2D(status, 13, x + 118, ry, state and argb(255, 140, 220, 160) or argb(200, 160, 164, 170))
    if row.bar and row.slot and graphics.draw_rectangle_2D then
      local fill = state and 1 or 0
      graphics.draw_rectangle_2D(x + 12, ry + 16, width - 24, 3, 1, argb(80, 255, 255, 255), true)
      if fill > 0 then
        graphics.draw_rectangle_2D(x + 12, ry + 16, (width - 24) * fill, 3, 1, argb(220, 255, 196, 80), true)
      end
    end
    i = i + 1
  end
end

function M.init(menu, slots, title)
  S.menu = menu
  S.title = title or ""
  S.slots = slots or {}
  S.watches = {}
  local i = 1
  while i <= #S.slots do
    S.slots[i].key = key_label(S.slots[i].bind)
    i = i + 1
  end
  mute_once()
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
  paint_panel()
end

return M
