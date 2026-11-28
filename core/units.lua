-- One read of the official objManager buckets per tick.
-- Lists are replaced every tick. Do not keep an entry after the next tick.

local M = {}

local S = {
  t = -1,
  enemies = {},
  allies = {},
  lane_enemy = {},
  lane_ally = {},
  pets_enemy = {},
  pets_ally = {},
  jungle = {},
  plants = {},
  barrels = {},
  others = {},
  farm = {},
  neutral = {},
  turrets_enemy = {},
  turrets_ally = {},
  enemy = {},
}

local seen = {}
local seen_ids = {}

local function now()
  local t = game and game.time
  if type(t) == "function" then t = t() end
  if type(t) ~= "number" then return 0 end
  return t
end

local function wipe(arr)
  local n = #arr
  while n > 0 do
    arr[n] = nil
    n = n - 1
  end
end

local function reset_seen()
  local n = #seen_ids
  while n > 0 do
    seen[seen_ids[n]] = nil
    seen_ids[n] = nil
    n = n - 1
  end
end

local function remember(obj)
  local id = obj.networkID
  if type(id) ~= "number" or id == 0 then return true end
  if seen[id] then return false end
  seen[id] = true
  seen_ids[#seen_ids + 1] = id
  return true
end

local function group_count(bucket, key, group)
  local sizes = bucket.size
  local n = sizes and sizes[key]
  if type(n) ~= "number" then n = group.size end
  if type(n) ~= "number" then return 0 end
  return n
end

local function copy_minions(key, out)
  local bucket = objManager and objManager.minions
  if not bucket then return end
  local group = bucket[key]
  if not group then return end
  local n = group_count(bucket, key, group)
  local i = 0
  while i < n do
    local obj = group[i]
    if obj and not obj.isDead then
      out[#out + 1] = obj
    end
    i = i + 1
  end
end

local function copy_turrets(key, out)
  local bucket = objManager and objManager.turrets
  if not bucket then return end
  local group = bucket[key]
  if not group then return end
  local n = group_count(bucket, key, group)
  local i = 0
  while i < n do
    local obj = group[i]
    if obj and not obj.isDead then
      out[#out + 1] = obj
    end
    i = i + 1
  end
end

local function copy_heroes(list, count, out, skip_self)
  if type(list) ~= "table" or type(count) ~= "number" then return end
  local self_id = skip_self and player and player.networkID
  local i = 0
  while i < count do
    local obj = list[i]
    if obj and obj.networkID ~= self_id then
      out[#out + 1] = obj
    end
    i = i + 1
  end
end

local function append_unique(src, dst, living_only)
  local i = 1
  while i <= #src do
    local obj = src[i]
    if obj and (not living_only or not obj.isDead) and remember(obj) then
      dst[#dst + 1] = obj
    end
    i = i + 1
  end
end

local function refresh()
  wipe(S.enemies)
  wipe(S.allies)
  wipe(S.lane_enemy)
  wipe(S.lane_ally)
  wipe(S.pets_enemy)
  wipe(S.pets_ally)
  wipe(S.jungle)
  wipe(S.plants)
  wipe(S.barrels)
  wipe(S.others)
  wipe(S.farm)
  wipe(S.neutral)
  wipe(S.turrets_enemy)
  wipe(S.turrets_ally)
  wipe(S.enemy)
  reset_seen()

  copy_heroes(objManager.enemies, objManager.enemies_n, S.enemies, false)
  copy_heroes(objManager.allies, objManager.allies_n, S.allies, true)
  copy_minions("lane_enemy", S.lane_enemy)
  copy_minions("lane_ally", S.lane_ally)
  copy_minions("pets_enemy", S.pets_enemy)
  copy_minions("pets_ally", S.pets_ally)
  copy_minions("plants", S.plants)
  copy_minions(TEAM_NEUTRAL, S.jungle)
  copy_minions("barrels", S.barrels)
  copy_minions("others", S.others)
  copy_minions("farm", S.farm)
  copy_turrets(TEAM_ENEMY, S.turrets_enemy)
  copy_turrets(TEAM_ALLY, S.turrets_ally)

  local i = 1
  while i <= #S.plants do
    remember(S.plants[i])
    i = i + 1
  end
  i = #S.jungle
  while i > 0 do
    local obj = S.jungle[i]
    local id = obj and obj.networkID
    if type(id) == "number" and seen[id] then
      table.remove(S.jungle, i)
    end
    i = i - 1
  end

  reset_seen()
  append_unique(S.jungle, S.neutral, false)
  append_unique(S.plants, S.neutral, false)
  append_unique(S.others, S.neutral, false)

  reset_seen()
  append_unique(S.enemies, S.enemy, true)
  append_unique(S.lane_enemy, S.enemy, false)
  append_unique(S.pets_enemy, S.enemy, false)
end

function M.tick()
  if not objManager or not player then return end
  local t = now()
  if t == S.t then return end
  S.t = t
  refresh()
end

function M.enemies()
  return S.enemies
end

function M.allies()
  return S.allies
end

function M.lane_enemy()
  return S.lane_enemy
end

function M.lane_ally()
  return S.lane_ally
end

function M.pets_enemy()
  return S.pets_enemy
end

function M.pets_ally()
  return S.pets_ally
end

function M.jungle()
  return S.jungle
end

function M.plants()
  return S.plants
end

function M.barrels()
  return S.barrels
end

function M.neutral()
  return S.neutral
end

function M.farm()
  return S.farm
end

function M.turrets_enemy()
  return S.turrets_enemy
end

function M.turrets_ally()
  return S.turrets_ally
end

function M.enemy_units()
  return S.enemy
end

return M
