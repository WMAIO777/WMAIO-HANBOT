-- header.lua is scanned before the local player exists.
-- Heroes are added when they are written. An empty table loads nothing.

local isCN = hanbot and hanbot.language == 1

local champs = {
  Jhin = true,
}

return {
  id = "WM-AIO",
  name = "无名缓存",
  author = "无名缓存",
  description = isCN
      and "WM-AIO 合集：一个脚本，按当前英雄加载"
      or "WM-AIO: one script, loads the current hero",
  shard = {
    "main",
    "menu",
    "core/draw",
    "core/hero_icons",
    "core/kill_count",
    "core/roster",
    "core/units",
    "heroes/Jhin/draw",
    "heroes/Jhin/logic",
    "heroes/Jhin/menu",
  },
  resources = {
    "icons/debug_q.png",
    "icons/draws_rainbow.png",
    "icons/keys.png",
    "icons/ks.png",
    "menu_icon.png",
  },
  type = "Champion",
  riot = true,
  flag = {
    text = "[WM]AIO",
    color = {
      text = 0xFFFFD700,
      background1 = 0xFF4169E1,
      background2 = 0xFF1E3A8A,
    },
  },
  load = function()
    return player ~= nil and champs[player.charName] == true
  end,
}
