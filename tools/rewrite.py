# Refresh the WM-AIO shell. Heroes stay empty.
# menu.lua is the original WMAIO menu, byte for byte.

from __future__ import annotations

import hashlib
import shutil
from pathlib import Path

SRC_MENU = Path(r"F:\无名缓存\WMAIO 工作区\plugin\menu.lua")
SRC_ICON = Path(r"F:\无名缓存\WMAIO 工作区\plugin\menu_icon.png")
SRC_ICONS = Path(r"F:\无名缓存\WMAIO 工作区\plugin\icons")
DST = Path(r"F:\无名缓存\WMAIO")
KEEP_ICONS = (
    "debug_q.png",
    "draws_rainbow.png",
    "keys.png",
    "ks.png",
)


def write_utf8(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    data = text.replace("\r\n", "\n").replace("\n", "\r\n").encode("utf-8")
    path.write_bytes(data)


def quote_list(keys: list[str], indent: str) -> str:
    return ",\r\n".join(f'{indent}"{key}"' for key in keys)


def write_roster(pairs: list[tuple[str, str]]) -> None:
    rows = ",\r\n".join(f'  {{ id = "{name}", cn = "{cn}" }}' for name, cn in pairs)
    write_utf8(DST / "core" / "roster.lua", f"""-- Support list for the original menu toggle 显示支持列表.

local M = {{}}

local LIST = {{
{rows},
}}

local S = {{ menu = nil }}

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
""")


def write_main(pairs: list[tuple[str, str]]) -> None:
    champs = ",\r\n".join(f"  {name} = true" for name, _cn in pairs)
    write_utf8(DST / "main.lua", f"""-- WM-AIO entry. Only a hero listed below is loaded.
-- The list is empty until that hero is written.

local ID = header.id

local HEROES = {{
{champs},
}}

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
""")


def write_header(pairs: list[tuple[str, str]]) -> None:
    champs = ",\r\n".join(f"  {name} = true" for name, _cn in pairs)
    lua_keys = []
    for file in sorted(DST.rglob("*.lua")):
        if "tools" in file.parts:
            continue
        rel = file.relative_to(DST).as_posix()
        if rel == "header.lua":
            continue
        lua_keys.append(rel[:-4])
    head = [key for key in ("main", "menu") if key in lua_keys]
    lua_keys = head + [key for key in lua_keys if key not in head]
    resources = []
    for file in sorted(DST.rglob("*.png")):
        if "tools" in file.parts:
            continue
        resources.append(file.relative_to(DST).as_posix())
    write_utf8(DST / "header.lua", f"""-- header.lua is scanned before the local player exists.
-- Heroes are added when they are written. An empty table loads nothing.

local isCN = hanbot and hanbot.language == 1

local champs = {{
{champs},
}}

return {{
  id = "WM-AIO",
  name = "无名缓存",
  author = "无名缓存",
  description = isCN
      and "WM-AIO 合集：一个脚本，按当前英雄加载"
      or "WM-AIO: one script, loads the current hero",
  shard = {{
{quote_list(lua_keys, "    ")},
  }},
  resources = {{
{quote_list(resources, "    ")},
  }},
  type = "Champion",
  riot = true,
  flag = {{
    text = "[WM]AIO",
    color = {{
      text = 0xFFFFD700,
      background1 = 0xFF4169E1,
      background2 = 0xFF1E3A8A,
    }},
  }},
  load = function()
    return player ~= nil and champs[player.charName] == true
  end,
}}
""")
    return len(lua_keys), len(resources)


def main() -> None:
    assemble = DST / "tools" / "assemble.py"
    if assemble.exists():
        assemble.unlink()
    hero_root = DST / "heroes"
    if hero_root.exists():
        shutil.rmtree(hero_root)
    pairs: list[tuple[str, str]] = []
    shutil.copy2(SRC_MENU, DST / "menu.lua")
    src_hash = hashlib.md5(SRC_MENU.read_bytes()).hexdigest()
    dst_hash = hashlib.md5((DST / "menu.lua").read_bytes()).hexdigest()
    if src_hash != dst_hash:
        raise SystemExit("menu.lua was not copied byte for byte")
    if SRC_ICON.is_file():
        shutil.copy2(SRC_ICON, DST / "menu_icon.png")
    icon_dst = DST / "icons"
    if icon_dst.exists():
        shutil.rmtree(icon_dst)
    icon_dst.mkdir(parents=True, exist_ok=True)
    for name in KEEP_ICONS:
        src = SRC_ICONS / name
        if not src.is_file():
            raise SystemExit(f"menu icon missing: {src}")
        shutil.copy2(src, icon_dst / name)
    write_roster(pairs)
    write_main(pairs)
    lua_n, png_n = write_header(pairs)
    # header.lua itself is not in the shard count.
    print(f"heroes={len(pairs)} lua={lua_n + 1} png={png_n} menu={dst_hash}")


if __name__ == "__main__":
    main()
