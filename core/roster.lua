-- Support list for the original menu toggle 显示支持列表.
-- Empty until a hero is written.

local M = {}

local LIST = {
  { id = "Jhin", cn = "戏命师" },
}

local S = { menu = nil }

local function on(node)
  if not node or not node.get then return false end
  local v = node:get()
  if v == nil then return false end
  return v and true or false
end

function M.init(menu)
  S.menu = menu
end

function M.paint()
  local draws = S.menu and S.menu.draws
  if not on(draws and draws.showRoster) then return end
  if not graphics or not graphics.draw_text_2D then return end
  local color = graphics.argb and graphics.argb(230, 236, 232, 214) or 0xFFECE8D6
  local title = graphics.argb and graphics.argb(255, 255, 214, 120) or 0xFFFFD678
  local x, y = 24, 80
  graphics.draw_text_2D("支持列表", 16, x, y, title)
  local col = 0
  local row = 0
  local i = 1
  while i <= #LIST do
    local item = LIST[i]
    local px = x + col * 108
    local py = y + 24 + row * 16
    graphics.draw_text_2D(item.cn, 13, px, py, color)
    row = row + 1
    if row >= 18 then
      row = 0
      col = col + 1
    end
    i = i + 1
  end
end

return M
