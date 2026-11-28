local Draw = module.load(header.id, "core/draw")

local M = {}

function M.init(menu)
  Draw.init(menu, {
    tools = {
      { bind = menu.semiauto and menu.semiauto.w, label = "半自动W", slot = _W, bar = false },
      { bind = menu.semiauto and menu.semiauto.r, label = "半自动R", slot = _R },
    },
  }, "烬")
end

return M
