-- WM-AIO entry. Only a hero listed below is loaded.
-- The list is empty until that hero is written.

local ID = header.id

local HEROES = {
  Jhin = true,
}

if not player or not HEROES[player.charName] then
  return
end

local Menu = module.load(ID, "menu")
module.load(ID, "heroes/" .. player.charName .. "/menu")
Menu.finish()

local Draw = module.load(ID, "core/draw")
local Roster = module.load(ID, "core/roster")
local Units = module.load(ID, "core/units")
local Kills = module.load(ID, "core/kill_count")
local Logic = module.load(ID, "heroes/" .. player.charName .. "/logic")

Logic.init(Menu)
Roster.init(Menu)
Kills.init(Menu)

cb.add(cb.tick, function()
  Units.tick()
  Kills.tick()
end)

cb.add(cb.draw, function()
  Draw.paint()
  Roster.paint()
  Kills.paint()
end)

if chat and chat.print then
  chat.print("[" .. ID .. "] " .. player.charName .. " v1.0.0")
end
