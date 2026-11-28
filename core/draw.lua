-- Original WMAIO key panel (bottom-left) and QWER range rings.

local M = {}

local S = {
  menu = nil,
  pool = {},
  used = 0,
  watches = {},
  hero = "",
  slots = {},
  muted = false,
  sprites = nil,
}

local COL = {
  frame = { 18, 18, 20 },
  edge = { 58, 58, 62 },
  inset = { 6, 7, 8 },
  rule = { 42, 48, 52 },
  mute = { 132, 136, 140 },
  key = { 188, 194, 200 },
  ink = { 250, 250, 250 },
  ice = { 140, 198, 220 },
  ice_hi = { 196, 232, 244 },
  shade = { 4, 5, 6 },
}

local KEY_MAP = {
  Space = "Space", SPACE = "Space", LMB = "LMB", RMB = "RMB",
  X1MB = "后侧", X2MB = "前侧", ["5"] = "后侧", ["6"] = "前侧",
  None = "-",
}

local FS = 14
local TITLE_FS = 15
local GLYPH = 24
local IN = 13
local BAR_H = 4
local BAR_GAP = 6
local HEAD = IN + GLYPH + IN
local TEXT_ROW = IN + GLYPH + IN
local ROW = IN + GLYPH + BAR_GAP + BAR_H + IN
local PAD = 16
local GAP = 18
local KEY_MIN = 24
local ST_MIN = 22
local ICON = 16
local ICON_GAP = 6
local R = 10
local TEXT_NUDGE = 6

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

local function rgba(rgb, a)
  return argb(a or 255, rgb[1], rgb[2], rgb[3])
end

local function on(node, fallback)
  if not node or not node.get then return fallback and true or false end
  local v = node:get()
  if v == nil then return fallback and true or false end
  return v and true or false
end

local function fill(x, y, w, h, rgb, a, rad)
  if not graphics or not graphics.draw_rectangle_2D or w <= 0 or h <= 0 then return end
  graphics.draw_rectangle_2D(x, y, w, h, 1, rgba(rgb, a), true, rad or 0)
end

local function stroke(x, y, w, h, rgb, a, rad)
  if not graphics or not graphics.draw_rectangle_2D or w <= 0 or h <= 0 then return end
  graphics.draw_rectangle_2D(x, y, w, h, 1, rgba(rgb, a), false, rad or 0)
end

local function text(str, size, x, y, rgb, a)
  if not graphics or not graphics.draw_text_2D then return end
  graphics.draw_text_2D(str, size, x + 1, y + 1, rgba(COL.shade, 210))
  graphics.draw_text_2D(str, size, x, y, rgba(rgb, a or 255))
end

local function text_w(str, size)
  if graphics and graphics.text_area then
    local w = graphics.text_area(str, size, 9999)
    if type(w) == "number" and w > 0 then return math.ceil(w) end
  end
  local w = 0
  local i = 1
  local n = #str
  while i <= n do
    local c = str:byte(i)
    if c < 128 then
      w = w + size * 0.55
      i = i + 1
    elseif c < 224 then
      w = w + size * 0.7
      i = i + 2
    elseif c < 240 then
      w = w + size
      i = i + 3
    else
      w = w + size
      i = i + 4
    end
  end
  return math.ceil(w)
end

local function screen()
  local w = val(graphics and graphics.width)
  local h = val(graphics and graphics.height)
  if type(w) == "number" and w > 0 and type(h) == "number" and h > 0 then
    return w, h
  end
  local r = graphics and val(graphics.res)
  if r and type(r.x) == "number" and r.x > 0 then return r.x, r.y end
  return 1920, 1080
end

local function panel_xy(w, h, sw, sh)
  local x = math.max(0, math.min(PAD, math.max(0, sw - w)))
  local y = math.max(0, math.min(sh - h - 22, math.max(0, sh - h)))
  return x, y
end

local function bind_raw(bind)
  if not bind then return nil end
  local function take(v)
    if type(v) == "number" then
      if v == 0 then return nil end
      return v
    end
    if type(v) ~= "string" then return nil end
    if v == "" or v == "None" or v == "?" or v == "-" then return nil end
    return v
  end
  local raw = take(bind.key)
  if not raw and type(bind.get_key) == "function" then
    raw = take(bind:get_key())
  end
  if not raw then raw = take(bind.toggle) end
  if not raw and type(bind.get_toggle) == "function" then
    raw = take(bind:get_toggle())
  end
  return raw
end

function M.key_label(bind)
  if not bind then return "-" end
  local raw = bind_raw(bind)
  if type(raw) == "number" then
    if raw == 5 then return "后侧" end
    if raw == 6 then return "前侧" end
    if keyboard and keyboard.keyCodeToString then
      raw = keyboard.keyCodeToString(raw) or raw
    end
  end
  raw = tostring(raw or "-")
  if KEY_MAP[raw] then return KEY_MAP[raw] end
  if raw:match("^%d+$") and #raw > 2 then return "-" end
  if #raw == 1 then return raw:upper() end
  if #raw > 4 then return raw:sub(1, 3) end
  return raw
end

local function shows_key(s)
  return s and s.show_key ~= false
end

local function spell_of(slot)
  if not player or slot == nil or not player.spellSlot then return nil end
  return player:spellSlot(slot)
end

local function held(s)
  return s and s.bind and s.bind.get and s.bind:get() and true or false
end

local function row_state(s)
  if type(s.status) == "function" then
    local text_s = s.status()
    if text_s and text_s ~= "" then return "on", text_s end
    return "off", "关"
  end
  if held(s) then return "on", "开" end
  if s.slot ~= nil then
    local sp = spell_of(s.slot)
    local cd = sp and tonumber(sp.cooldown) or 0
    local level = sp and tonumber(sp.level) or 0
    if not sp or level <= 0 then return "off", "关" end
    if cd > 0.05 then return "cd", string.format("%.1f", cd) end
  end
  return "off", "关"
end

local function cd_ratio(slot)
  local sp = spell_of(slot)
  if not sp then return 0 end
  local level = tonumber(sp.level) or 0
  if level <= 0 then return 0 end
  local cd = tonumber(sp.cooldown) or 0
  if cd <= 0.05 then return 1 end
  local total = tonumber(sp.totalCooldown) or 0
  if total < cd then total = cd end
  if total <= 0 then return 0 end
  local left = 1 - (cd / total)
  if left < 0 then return 0 end
  if left > 1 then return 1 end
  return left
end

local function bar_slot(s)
  if not s or s.bar == false then return nil end
  return s.bar or s.slot
end

local function slot_label(s)
  local label = s.label or ""
  if type(label) == "function" then label = label() end
  return label
end

local function row_fill(s)
  if type(s.fill) ~= "function" then return nil end
  local r = tonumber(s.fill())
  if not r then return 0 end
  if r < 0 then return 0 end
  if r > 1 then return 1 end
  return r
end

local function has_bar(s)
  if type(s.fill) == "function" then return true end
  return bar_slot(s) ~= nil
end

local function row_h(s)
  if has_bar(s) then return ROW end
  return TEXT_ROW
end

local function brand_title()
  local name = S.hero
  if name == "" then name = "WM" end
  return "无名缓存-" .. name
end

local function cols(list)
  local label_w = 0
  local key_w = 0
  local st_w = text_w("关", FS)
  local i = 1
  while i <= #list do
    local s = list[i]
    local lw = text_w(slot_label(s), FS)
    if lw > label_w then label_w = lw end
    if shows_key(s) then
      local kw = text_w(s.key or "-", FS)
      if kw > key_w then key_w = kw end
    end
    local _, st = row_state(s)
    local tw = text_w(st or "", FS)
    if tw > st_w then st_w = tw end
    i = i + 1
  end
  if key_w > 0 and key_w < KEY_MIN then key_w = KEY_MIN end
  if st_w < ST_MIN then st_w = ST_MIN end
  return label_w, key_w, st_w
end

local function panel_size(list)
  local label_w, key_w, st_w = cols(list)
  local key_gap = key_w > 0 and GAP or 0
  local inner = label_w + key_gap + key_w + GAP + st_w
  local tw = text_w(brand_title(), TITLE_FS) + 8
  if tw > inner then inner = tw end
  local h = HEAD
  local i = 1
  while i <= #list do
    h = h + row_h(list[i])
    i = i + 1
  end
  return inner + PAD * 2, h
end

local function hrule(x, y, w)
  fill(x + PAD, y, w - PAD * 2, 1, COL.rule, 90, 0)
end

local function draw_head(x, y)
  local ty = y + IN + TEXT_NUDGE
  local bar_h = TITLE_FS - 4
  if bar_h < 8 then bar_h = 8 end
  fill(x + PAD, ty, 2, bar_h, COL.ice, 200, 0)
  text(brand_title(), TITLE_FS, x + PAD + 4, ty, COL.ink, 255)
end

local function draw_cd_bar(x, y, w, ratio)
  local inset = 6
  local bx = x + inset
  local bw = w - inset * 2
  fill(bx, y, bw, BAR_H, COL.inset, 220, 0)
  fill(bx, y, bw, 1, COL.rule, 120, 0)
  local fw = math.floor(bw * (ratio or 0) + 0.5)
  if fw > 0 then
    fill(bx, y, fw, BAR_H, COL.ice, 240, 0)
    fill(bx, y, fw, 1, COL.ice_hi, 220, 0)
  end
end

local function draw_item(x, y, w, s)
  local kind, st = row_state(s)
  local lab = COL.mute
  local accent = COL.mute
  if kind == "on" then
    lab = COL.ink
    accent = COL.ice_hi
  elseif kind == "cd" then
    lab = COL.ink
    accent = COL.ice
  end
  local ty = y + IN + TEXT_NUDGE
  text(slot_label(s), FS, x + PAD, ty, lab, 240)
  local st_x = x + w - PAD - text_w(st, FS)
  text(st, FS, st_x, ty, accent, 255)
  if shows_key(s) then
    local key = s.key or "-"
    local key_rgb = kind == "on" and COL.ice or COL.key
    text(key, FS, st_x - GAP - text_w(key, FS), ty, key_rgb, 240)
  end
  local ratio = row_fill(s)
  if not ratio then
    local slot = bar_slot(s)
    if slot ~= nil then ratio = cd_ratio(slot) end
  end
  if ratio then
    draw_cd_bar(x, y + IN + GLYPH + BAR_GAP, w, ratio)
  end
end

local function draw_panel(list)
  if #list == 0 or not graphics or not graphics.draw_text_2D then return end
  local w, h = panel_size(list)
  local sw, sh = screen()
  local x, y = panel_xy(w, h, sw, sh)
  fill(x + 6, y + h - 2, w - 12, 4, COL.shade, 46, 4)
  fill(x, y, w, h, COL.frame, 232, R)
  stroke(x, y, w, h, COL.edge, 100, R)
  draw_head(x, y)
  hrule(x, y + HEAD, w)
  local cy = y + HEAD
  local i = 1
  while i <= #list do
    local s = list[i]
    local rh = row_h(s)
    draw_item(x, cy, w, s)
    if i < #list then hrule(x, cy + rh, w) end
    cy = cy + rh
    i = i + 1
  end
end

local function push_slot(s)
  S.slots[#S.slots + 1] = s
end

local function ingest(layout)
  S.slots = {}
  if not layout then return end
  if layout.modes or layout.tools then
    local modes = layout.modes or {}
    local i = 1
    while i <= #modes do
      local s = modes[i]
      if s.show_key == nil then s.show_key = false end
      push_slot(s)
      i = i + 1
    end
    local tools = layout.tools or {}
    i = 1
    while i <= #tools do
      push_slot(tools[i])
      i = i + 1
    end
    return
  end
  local i = 1
  while i <= #layout do
    push_slot(layout[i])
    i = i + 1
  end
end

local function cache_keys()
  local i = 1
  while i <= #S.slots do
    S.slots[i].key = M.key_label(S.slots[i].bind)
    i = i + 1
  end
end

local function mute(bind)
  if bind and bind.permashow then bind:permashow(false) end
end

local function watermark_on()
  local draws = S.menu and S.menu.draws
  if not draws or not draws.showWatermark then return true end
  return on(draws.showWatermark, true)
end

local function hide_permashow()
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
  if not ps and module and module.internal then
    ps = module.internal("permashow")
  end
  if not ps then return end
  if ps.enable then ps.enable(false) end
  if ps.set_alpha then ps.set_alpha(0) end
  if ps.set_pos then ps.set_pos(-10000, -10000) end
end

local function sync_permashow()
  if S.muted or not S.menu then return end
  S.muted = true
  local keys = S.menu.keys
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
  if watermark_on() then hide_permashow() end
end

local function style_index()
  local draws = S.menu and S.menu.draws
  if not draws or not draws.circleStyle or not draws.circleStyle.get then return 7 end
  local v = draws.circleStyle:get()
  if type(v) ~= "number" then return 7 end
  return v
end

local function spell_range(slot)
  if not player or not player.spellSlot then return 0 end
  local sp = player:spellSlot(slot)
  if not sp then return 0 end
  local r = sp.displayRange
  if type(r) ~= "number" or r <= 0 then return 0 end
  return r
end

local function take_effect(kind)
  S.used = S.used + 1
  local slot = S.pool[S.used]
  if slot and slot.kind == kind and slot.obj then
    if slot.obj.show then slot.obj:show() end
    return slot.obj
  end
  if slot and slot.obj and slot.obj.hide then slot.obj:hide() end
  if not graphics or not graphics.create_effect or not kind then
    S.pool[S.used] = nil
    return nil
  end
  local obj = graphics.create_effect(kind)
  if not obj then
    S.pool[S.used] = nil
    return nil
  end
  if obj.attach and player then obj:attach(player) end
  if obj.show then obj:show() end
  S.pool[S.used] = { kind = kind, obj = obj }
  return obj
end

local function hide_rest()
  local i = S.used + 1
  while S.pool[i] do
    local slot = S.pool[i]
    if slot.obj and slot.obj.hide then slot.obj:hide() end
    i = i + 1
  end
end

local function ring(pos, radius, color, style)
  if not pos or not radius or radius <= 0 then return end
  local kind = graphics and (
    (style == 1 and graphics.CIRCLE_GLOW_LIGHT)
    or (style == 2 and graphics.CIRCLE_GLOW)
    or (style == 3 and graphics.CIRCLE_GLOW_BOLD)
    or (style == 4 and graphics.CIRCLE_GLOW_LIGHT)
    or (style == 5 and graphics.CIRCLE_FILL)
    or (style == 6 and graphics.CIRCLE_FIRE)
    or (style == 7 and graphics.CIRCLE_RAINBOW)
    or (style == 8 and graphics.CIRCLE_GLOW_RAINBOW)
    or (style == 9 and graphics.CIRCLE_RAINBOW_BOLD)
  )
  if kind then
    local fx = take_effect(kind)
    if fx and fx.update then
      fx:update(pos, radius)
      return
    end
  end
  if graphics and graphics.draw_circle then
    local n = 72
    if radius > 1200 then n = 96 end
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

function M.init(menu, layout, hero_title)
  S.menu = menu
  S.hero = hero_title or ""
  S.muted = false
  S.watches = {}
  ingest(layout)
  cache_keys()
  local draws = menu and menu.draws
  if draws then
    watch(draws.killRange)
    watch(draws.eTrackRange)
  end
end

function M.paint()
  if not player then return end
  S.used = 0
  sync_permashow()
  paint_ranges()
  paint_slider()
  if not player.isDead and watermark_on() then
    draw_panel(S.slots)
  end
  hide_rest()
end

return M
