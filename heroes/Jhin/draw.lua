local Draw = module.load(header.id, "core/draw")

local M = {}

function M.init(menu)
  Draw.init(menu, {
    {
      label = menu.isCN and "半自动W" or "Semi W",
      bind = menu.semiauto and menu.semiauto.w,
      slot = _W,
      bar = true,
    },
    {
      label = menu.isCN and "半自动R" or "Semi R",
      bind = menu.semiauto and menu.semiauto.r,
      slot = _R,
      bar = true,
    },
  }, "戏命师")
end

return M
