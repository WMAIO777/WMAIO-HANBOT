-- Jhin menu. Spell casts are added one skill at a time. This file only builds the switches.

local Menu = module.load(header.id, "menu")
local T = Menu.T

local function bind(node, id, text, key)
  node:keybind(id, text, key, nil)
  if node[id] and node[id].permashow then
    node[id]:permashow(false)
  end
end

Menu:menu("combo", T("连招", "Combo"))
Menu.combo:header("hq", "Q")
Menu.combo:boolean("q", T("使用 Q", "Use Q"), true)
Menu.combo:header("hw", "W")
Menu.combo:boolean("w", T("使用 W", "Use W"), true)
Menu.combo:boolean("wMarked", T("只禁锢被标记的目标", "Root marked targets only"), true)
Menu.combo:header("he", "E")
Menu.combo:boolean("eCc", T("对硬控位置放 E", "Trap on hard crowd control"), true)
Menu.combo:boolean("eClose", T("被贴近时在脚下放 E", "Trap under self when dived"), true)
Menu.combo:header("hr", "R")
Menu.combo:boolean("r", T("使用 R", "Use R"), false)

Menu:menu("harass", T("骚扰", "Harass"))
Menu.harass:header("hq", "Q")
Menu.harass:boolean("q", T("使用 Q", "Use Q"), true)
Menu.harass:header("hw", "W")
Menu.harass:boolean("w", T("使用 W", "Use W"), true)
Menu.harass:boolean("wMarked", T("只禁锢被标记的目标", "Root marked targets only"), true)

Menu:menu("clear", T("清线", "Clear"))
Menu.clear:header("hq", "Q")
Menu.clear:boolean("qLane", T("兵线使用 Q", "Q on lane minions"), true)
Menu.clear:boolean("qJungle", T("野怪使用 Q", "Q on jungle monsters"), true)

Menu:menu("ks", T("斩杀", "Kill secure"))
Menu.ks:boolean("q", T("Q 收掉", "Kill with Q"), true)
Menu.ks:boolean("w", T("W 收掉", "Kill with W"), true)
Menu.ks:boolean("r", T("R 收掉", "Kill with R"), false)

Menu:menu("semiauto", T("半自动", "Semi-auto"))
bind(Menu.semiauto, "w", T("半自动 W", "Semi W"), nil)
bind(Menu.semiauto, "r", T("半自动 R", "Semi R"), Menu.SEMI_ULT_KEY)

Menu:menu("flee", T("逃跑", "Flee"))
Menu.flee:boolean("e", T("脚下放 E", "Drop E under self"), true)
