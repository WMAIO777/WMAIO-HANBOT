-- Shared menu shell. Hero files append QWER groups first.
-- finish() then adds draws, debug, keys, and the author tag.

local isCN = hanbot and hanbot.language == 1

local function T(cn, en)
  return isCN and cn or en
end

local HERO_TITLE = {
  Alistar = "牛头",
  Ahri = "阿狸",
  Ashe = "寒冰射手",
  Blitzcrank = "机器人",
  Briar = "贝蕾亚",
  Ezreal = "伊泽瑞尔",
  Graves = "男枪",
  Irelia = "艾瑞莉娅",
  Yasuo = "亚索",
  Camille = "卡蜜尔",
  Cassiopeia = "蛇女",
  Aphelios = "厄斐琉斯",
  Kalista = "卡莉斯塔",
  Karthus = "死歌",
  Katarina = "卡特",
  Orianna = "发条魔灵",
  Jhin = "烬",
  Jinx = "金克丝",
  LeeSin = "盲僧",
  MasterYi = "剑圣",
  Nunu = "雪人骑士",
  Pyke = "派克",
  Qiyana = "奇亚娜",
  Riven = "瑞文",
  Samira = "沙弥拉",
  Singed = "炼金术士",
  Soraka = "索拉卡",
  Sylas = "塞拉斯",
  Xerath = "泽拉斯",
  Viego = "佛耶戈",
  Viktor = "机械先驱",
  Zeri = "泽丽",
  Tristana = "麦林炮手",
  Twitch = "图奇",
  TwistedFate = "卡牌",
  Vayne = "薇恩",
  MissFortune = "赏金猎人",
  Nidalee = "豹女",
  Ekko = "艾克",
  Draven = "德莱文",
  Fiora = "剑姬",
  AurelionSol = "龙王",
  Syndra = "暗黑元首",
  Locke = "洛克",
  Tryndamere = "蛮王",
  Belveth = "虚空女皇",
  Ambessa = "铁血狼母",
  Teemo = "提莫",
  Talon = "泰隆",
  Kaisa = "卡沙",
  Lux = "光辉",
  Illaoi = "海兽祭司",
  Heimerdinger = "大发明家",
  Yone = "永恩",
  Thresh = "锤石",
  Lillia = "莉莉娅",
  Yuumi = "猫咪",
  Seraphine = "萨勒芬妮",
  Mordekaiser = "铁铠冥魂",
  Caitlyn = "女警",
  Corki = "英勇投弹手",
  Kled = "克烈",
  Xayah = "霞",
  KogMaw = "克莫格",
  Smolder = "炽炎雏龙",
}
local HeroIcons = module.load(header.id, "core/hero_icons")
local shown = HERO_TITLE[player.charName] or player.charName
local M = menu(header.id .. "-" .. player.charName, "无名缓存-" .. shown)
M.T = T
M.isCN = isCN
-- Mouse back button. All semi-auto ultimates default to this.
M.SEMI_ULT_KEY = "X1MB"

function M.set_menu_icon(node, resource_path)
  if not node or not node.set or not resource_path then return end
  if not graphics or not graphics.sprite then return end
  local tex = graphics.sprite(header.id .. "/" .. resource_path)
  if not tex then
    tex = graphics.sprite(resource_path)
  end
  if tex then
    node:set("icon", tex)
  end
end

function M.set_pred_icon(node)
  if not node or not node.set then return end
  local cn = player.charName
  if not cn then return end
  local path = "heroes/" .. cn .. "/icons/champion.png"
  if graphics and graphics.sprite then
    local tex = graphics.sprite(header.id .. "/" .. path)
    if not tex then tex = graphics.sprite(path) end
    if tex then
      node:set("icon", tex)
      return
    end
  end
  if graphics and graphics.game_sprite then
    local tex = graphics.game_sprite("ASSETS/Characters/" .. cn .. "/HUD/" .. cn .. "_Circle.dds")
    if tex then node:set("icon", tex) end
  end
end


function M.apply_menu_icons()
  M.set_menu_icon(M, "menu_icon.png")
  M.set_pred_icon(M.pred)
  M.set_menu_icon(M.draws, "icons/draws_rainbow.png")
  M.set_menu_icon(M.debug, "icons/debug_q.png")
  if M.ks then M.set_menu_icon(M.ks, "icons/ks.png") end
  if M.keys then
    M.set_menu_icon(M.keys, "icons/keys.png")
  end
  local skill = HeroIcons.menu_paths(player.charName)
  if skill then
    for key, path in pairs(skill) do
      if M[key] then M.set_menu_icon(M[key], path) end
    end
  end
end

-- Heroes rewritten on the official pred build their own 预判 group (heroes/<Name>/pred_menu.lua),
-- in the same spot so the menu order stays the same.
local OWN_PRED = { Jinx = true }
if OWN_PRED[player.charName] then
  module.load(header.id, "heroes/" .. player.charName .. "/pred_menu")(M, T)
else
  M:menu("pred", T("预判", "Prediction"))
  M.pred:header("when", T("~~~出手时机~~~", "~~~When to fire~~~"))
  M.pred:boolean("walkFire", T("走路也放", "Fire while walking"), false)
  M.pred:boolean("pathFresh", T("刚改路先等", "Wait on fresh path"), true)
  M.pred:header("check", T("~~~检测~~~", "~~~Checks~~~"))
  M.pred:boolean("hardCCCover", T("硬控必须罩住", "CC must cover hit"), true)
  M.pred:boolean("collision", T("被挡住不放", "Collision reject"), true)
end

local TS = module.internal("TS")
if TS and TS.load_to_menu then
  TS.load_to_menu(M)
end

-- Draws / debug / keys / author go last so hero QWER groups sit above them.
function M.finish()
  if M._finished then return end
  M._finished = true

  M:menu("draws", T("绘制", "Drawings"))
  M.draws:boolean("showWatermark", T("显示自绘热键面板", "Show key watermark"), true)
  M.draws:boolean("showRoster", T("显示支持列表", "Show support list"), false)
  M.draws:boolean("rangeQ", T("显示 Q 范围", "Draw Q range"), false)
  M.draws:boolean("rangeW", T("显示 W 范围", "Draw W range"), false)
  M.draws:boolean("rangeE", T("显示 E 范围", "Draw E range"), false)
  if player.charName == "Orianna" then
    M.draws:boolean("rangeRSelf", T("显示自身R范围", "Draw self R range"), false)
    M.draws:boolean("rangeRBall", T("显示丢出R范围", "Draw ball R range"), false)
  else
    M.draws:boolean("rangeR", T("显示 R 范围", "Draw R range"), false)
  end
  if player.charName == "Yasuo" then
    M.draws:boolean("eAngle", T("显示 E 角度扇形", "Draw E cone"), true)
  end
  if player.charName == "Orianna" then
    M.draws:boolean("leashLine", T("显示球指引线", "Draw ball leash"), true)
    M.draws:boolean("ball3d", T("显示球3D绘制", "Draw ball 3D marker"), true)
  end
  if player.charName == "Singed" then
    M.draws:boolean("trail", T("显示毒雾范围", "Draw poison range"), true)
    M.draws:slider("trailAlpha", T("毒雾范围透明度", "Poison range transparency"), 55, 10, 90, 1)
  end
  if player.charName == "Nunu" then
    M.draws:boolean("snowLine", T("显示球轨道辅助驾驶线", "Draw snowball steer line"), true)
    M.draws:boolean("snowMap", T("大地图显示球最远点", "Minimap snowball max points"), true)
  end
  if player.charName == "Katarina" then
    M.draws:boolean("dagger", T("显示匕首范围", "Draw dagger range"), true)
  end
  if player.charName == "Lillia" then
    M.draws:boolean("qInner", T("显示Q内圈", "Draw Q inner"), false)
    M.draws:boolean("qOuter", T("显示Q外圈", "Draw Q outer ring"), false)
    M.draws:boolean("eTrack", T("绘制E轨道", "Draw E track"), true)
    M.draws:keybind("eTrackKey", T("E轨道指示器", "E track"), "T", nil)
    M.draws:slider("eTrackRange", T("E轨道长度", "E track length"), 8000, 700, 20000, 250)
    M.draws:slider("eTrackStep", T("E轨道间隔", "E track step"), 100, 50, 250, 25)
    M.draws:boolean("rDust", T("显示R可控制", "Draw R sleep list"), true)
    if M.draws.eTrackKey and M.draws.eTrackKey.permashow then
      M.draws.eTrackKey:permashow(false)
    end
  end
  M.draws:boolean("killCount", T("脚底击杀次数", "Kill count at feet"), true)
  M.draws:slider("killRange", T("击杀检测范围", "Kill check range"), 2000, 500, 4000, 50)
  local function sync_kill_range()
    local node = M.draws and M.draws.killRange
    local on = M.draws and M.draws.killCount
    if not node or not node.set then return end
    local show = true
    if on and on.get then
      local v = on:get()
      if v ~= nil then show = v and true or false end
    end
    node:set("visible", show)
  end
  if M.draws.killCount and M.draws.killCount.set then
    M.draws.killCount:set("callback", function()
      sync_kill_range()
    end)
  end
  sync_kill_range()
  M.draws:dropdown("circleStyle", T("线圈样式", "Range style"), 7, {
    T("柔光线", "Soft line"),
    T("发光", "Glow"),
    T("粗发光", "Bold glow"),
    T("淡发光", "Light glow"),
    T("填充", "Fill"),
    T("火焰", "Fire"),
    T("彩虹", "Rainbow"),
    T("彩虹发光", "Rainbow glow"),
    T("粗彩虹", "Bold rainbow"),
  })

  M:menu("debug", T("调试", "Debug"))
  M.debug:boolean("logWork", T("日志", "Log"), false)

  M:menu("keys", T("键位设置", "Keys"))
  M.keys:keybind("combo", T("连招", "Combo"), "Space", nil)
  M.keys:keybind("harass", T("骚扰", "Harass"), "C", nil)
  M.keys:keybind("clear", T("清线", "Clear"), "V", nil)
  M.keys:keybind("flee", T("逃跑", "Flee"), "Z", nil)

  local function hide(bind)
    if bind and bind.permashow then bind:permashow(false) end
  end
  hide(M.keys.combo)
  hide(M.keys.harass)
  hide(M.keys.clear)
  hide(M.keys.flee)

  M:header("author", T("作者：无名缓存", "Author: 无名缓存"))

  M.apply_menu_icons()
end

-- One debug log switch: pred file log only (WM-AIO-pred-英雄名.txt).
function M.log_on()
  local d = M.debug
  if d and d.logWork and d.logWork.get then
    local v = d.logWork:get()
    if v ~= nil then return v and true or false end
  end
  if d then
    for _, key in ipairs({ "whyOn", "aimOn", "eTag", "eScan", "enabled", "showPred" }) do
      local n = d[key]
      if n and n.get then
        local v = n:get()
        if v then return true end
      end
    end
  end
  local p = M.pred
  if p then
    for _, key in ipairs({ "logWork", "logPred" }) do
      local n = p[key]
      if n and n.get then
        local v = n:get()
        if v then return true end
      end
    end
  end
  return false
end

return M
