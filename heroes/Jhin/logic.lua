-- Jhin logic. Spells are added one at a time. Nothing is cast yet.

local HeroDraw = module.load(header.id, "heroes/Jhin/draw")

local M = {}

function M.init(menu)
  HeroDraw.init(menu)
end

return M
