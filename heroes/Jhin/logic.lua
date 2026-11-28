-- Jhin combo Q. Dancing Grenade is unit-targeted.
-- Cast 550 with bounding boxes, bounce 450, cast time 0.25, missile 1800 then 600.
-- Four hits. Each unit killed after a hit adds 35% of the base damage to later hits.
-- Combo sends Q along the bounce that hits the target selector's champion for the most damage.
-- Equal damage casts the champion directly. A ready fourth shot is not delayed.
-- Between the other shots, a kill-bounce is taken immediately. A plain Q waits for the attack.

local orb = module.internal("orb")
local ts = module.internal("TS")
local pred = module.internal("pred")
local dmg = module.internal("damagelib")
local Units = module.load(header.id, "core/units")
local HeroDraw = module.load(header.id, "heroes/Jhin/draw")

local CAST_TIME = 0.25
local BOUNCE = 450
local FIRST_SPEED = 1800
local BOUNCE_SPEED = 600
local AMP = 0.35
local HITS = 4
local BASE = { 44, 69, 94, 119, 144 }
local AD_RATIO = { 0.44, 0.515, 0.59, 0.665, 0.74 }
local AP_RATIO = 0.60

local present = {
  delay = CAST_TIME,
  radius = 550,
  dashRadius = 0,
  boundingRadiusModSource = 1,
  boundingRadiusModTarget = 1,
}

local menu
local pool = {}
local farmable = {}
local heroes = {}

local function on(node)
  if not node or not node.get then return false end
  local v = node:get()
  if v == nil then return false end
  return v and true or false
end

local function gap(a, b)
  if not a or not b or not a.dist then return 99999 end
  return a:dist(b)
end

local spot_cache = {}

local function spot(obj, time)
  local bucket = 0
  if time and time > 0 then bucket = math.floor(time * 20 + 0.5) end
  local row = spot_cache[obj]
  if row and row[bucket] then return row[bucket] end
  local p
  if bucket > 0 and pred.core and pred.core.get_pos_after_time then
    p = pred.core.get_pos_after_time(obj, bucket / 20)
  end
  if not p or not p.dist then p = obj.pos2D or obj.pos end
  if not row then
    row = {}
    spot_cache[obj] = row
  end
  row[bucket] = p
  return p
end

local function q_slot()
  if not player or not player.spellSlot then return nil end
  return player:spellSlot(_Q)
end

local function cast_range()
  local sp = q_slot()
  local r = sp and sp.displayRange
  if type(r) ~= "number" or r <= 0 then return 550 end
  return r
end

local function first_speed()
  local sp = q_slot()
  local s = sp and sp.static and sp.static.missileSpeed
  if type(s) == "number" and s > 0 then return s end
  return FIRST_SPEED
end

local function ready()
  local sp = q_slot()
  return sp and (sp.level or 0) > 0 and sp.state == 0
end

local function raw_hit()
  local sp = q_slot()
  local level = sp and sp.level or 1
  if level < 1 then level = 1 end
  if level > 5 then level = 5 end
  local ad = player.totalAd or 0
  local ap = player.totalAp or 0
  return BASE[level] + ad * AD_RATIO[level] + ap * AP_RATIO
end

local total_hash
local fourth_hash

local function spell_hash(name)
  if game and game.fnvhash then return game.fnvhash(name) end
  return nil
end

local function raw_from_spell()
  local sp = q_slot()
  if not total_hash then total_hash = spell_hash("TotalDamage") end
  if not sp or not sp.calculate or not total_hash then return nil end
  local raw = sp:calculate(0, total_hash)
  if type(raw) == "number" and raw > 0 then return raw end
  return nil
end

local function q_hit(target, deaths)
  local raw = (raw_from_spell() or raw_hit()) * (1 + AMP * deaths)
  if dmg and dmg.calc_physical_damage then
    local dealt = dmg.calc_physical_damage(player, target, raw)
    if type(dealt) == "number" and dealt > 0 then return dealt end
  end
  return raw
end

local function fourth_ready()
  if not fourth_hash then fourth_hash = spell_hash("jhinpassiveattackbuff") end
  if not fourth_hash or not player.findBuff then return false end
  local buff = player:findBuff(fourth_hash)
  if not buff or buff.valid == false then return false end
  local t = game and game.time
  if type(t) == "function" then t = t() end
  if type(buff.endTime) == "number" and type(t) == "number" and buff.endTime > 0 and buff.endTime < t then
    return false
  end
  return true
end

local function hp_at(obj, time)
  if farmable[obj] and orb.farm and orb.farm.predict_hp then
    local hp = orb.farm.predict_hp(obj, time or 0)
    if type(hp) == "number" then return hp end
  end
  return obj.health or 0
end

local function wipe(list)
  local n = #list
  while n > 0 do
    list[n] = nil
    n = n - 1
  end
end

local function reset_marks()
  farmable = {}
  heroes = {}
end

local function add_list(list, kind)
  local i = 1
  while list and i <= #list do
    local obj = list[i]
    if obj and not obj.isDead and obj.isVisible and obj.isTargetable and (obj.pos2D or obj.pos) then
      pool[#pool + 1] = obj
      if kind == "farm" then farmable[obj] = true end
      if kind == "hero" then heroes[obj] = true end
    end
    i = i + 1
  end
end

local function build_pool()
  wipe(pool)
  reset_marks()
  spot_cache = {}
  add_list(Units.enemies(), "hero")
  add_list(Units.lane_enemy(), "farm")
  add_list(Units.pets_enemy(), "farm")
  add_list(Units.jungle(), "farm")
  add_list(Units.barrels(), nil)
end

local function in_cast(obj, range)
  if heroes[obj] then
    present.radius = range
    if pred.present.get_prediction(present, obj) then return true end
    return false
  end
  local extra = (player.boundingRadius or 0) + (obj.boundingRadius or 0)
  return gap(spot(player, 0), spot(obj, 0)) <= range + extra
end

local function in_aa(obj)
  local range = player.attackRange or 0
  local extra = (player.boundingRadius or 0) + (obj.boundingRadius or 0)
  return gap(spot(player, 0), spot(obj, 0)) <= range + extra
end

local function closest(from, from_time, hit)
  local best
  local best_d = 0
  local i = 1
  while i <= #pool do
    local obj = pool[i]
    if obj ~= from and not hit[obj] then
      local d = gap(spot(from, from_time), spot(obj, from_time))
      local reach = BOUNCE + (obj.boundingRadius or 0)
      if d <= reach then
        local arrive = from_time + d / BOUNCE_SPEED
        if hp_at(obj, arrive) > 0 and (not best or d < best_d) then
          best = obj
          best_d = d
        end
      end
    end
    i = i + 1
  end
  return best, best_d
end

local function champion_damage(first, champ, range)
  if not in_cast(first, range) then return nil end
  local speed = first_speed()
  if speed <= 0 then speed = FIRST_SPEED end
  local travel = CAST_TIME + gap(spot(player, CAST_TIME), spot(first, CAST_TIME)) / speed
  if hp_at(first, travel) <= 0 then return nil end
  local hit = {}
  local cur = first
  local deaths = 0
  local dealt_to_champ = nil
  local n = 1
  while n <= HITS do
    local hp = hp_at(cur, travel)
    if hp <= 0 then break end
    local dealt = q_hit(cur, deaths)
    if cur == champ then dealt_to_champ = dealt end
    if dealt >= hp then deaths = deaths + 1 end
    if n == HITS then break end
    hit[cur] = true
    local nxt, hop = closest(cur, travel, hit)
    if not nxt then break end
    travel = travel + hop / BOUNCE_SPEED
    cur = nxt
    n = n + 1
  end
  return dealt_to_champ
end

local function pick_cast(champ, range)
  local best
  local best_dmg = 0
  local best_direct = false
  local best_gap = 0
  local i = 1
  while i <= #pool do
    local obj = pool[i]
    local dealt = champion_damage(obj, champ, range)
    if dealt then
      local direct = obj == champ
      local g = gap(spot(player, 0), spot(obj, 0))
      local better = not best or dealt > best_dmg + 0.5
      if not better and direct and not best_direct and dealt >= best_dmg - 0.5 then
        better = true
      end
      if not better and not best_direct and not direct and g + 0.5 < best_gap and dealt >= best_dmg - 0.5 then
        better = true
      end
      if better then
        best = obj
        best_dmg = dealt
        best_direct = direct
        best_gap = g
      end
    end
    i = i + 1
  end
  return best
end

local function focus_hero(reach)
  local res = ts.get_result(function(out, obj, dist)
    if dist > reach then return false end
    if not obj or obj.isDead or not obj.isVisible or not obj.isTargetable then return false end
    out.obj = obj
    return true
  end)
  if res and res.obj then return res.obj end
  return nil
end

local function combo_q()
  if not player or player.isDead then return end
  if not orb.combat or not orb.combat.is_active or not orb.combat.is_active() then return end
  if not menu or not menu.combo or not on(menu.combo.q) then return end
  if not orb.core or orb.core.is_paused() or not orb.core.can_action() then return end
  if orb.core.is_spell_locked and orb.core.is_spell_locked() then return end
  if not ready() then return end
  Units.tick()
  build_pool()
  local range = cast_range()
  local champ = focus_hero(range + BOUNCE * 3)
  if not champ then return end
  local unit = pick_cast(champ, range)
  if not unit then return end
  if in_aa(champ) and orb.core.can_attack() then
    if fourth_ready() or unit == champ then return end
  end
  player:castSpell("obj", _Q, unit)
  orb.core.set_server_pause()
end

local M = {}

function M.init(m)
  menu = m
  HeroDraw.init(menu)
  if orb and orb.combat and orb.combat.register_f_pre_tick then
    orb.combat.register_f_pre_tick(combo_q)
  end
end

return M
