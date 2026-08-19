-- Mobile PC -- the storage system, from wherever you are standing.
--
-- One row, at the top of the START menu, that opens the same PC the game
-- opens in a Pokemon Center.  Nothing is reimplemented: the row hands off to
-- the engine's own PC and gets out of the way, so withdrawing, depositing,
-- MAIL and the box picker behave exactly as they do at the real machine.
--
-- Both generations from one file.  The engines differ in exactly two places,
-- and both are answered off the LIVE world at press time rather than from a
-- version flag:
--
--   * the handle.  Gen 1's overworld is a stack state hanging off
--     game.overworld; Gold's World is not a stack state at all and lives on
--     game.world for the whole run.  mod.world is the facade that resolves
--     either one (src/world/WorldAPI.lua and its src/world/gen2/WorldAPI.lua
--     twin), so :overworld() is the only lookup this file needs and
--     game.overworld -- which Gold's Game2 simply does not have -- is never
--     read.
--
--   * the method.  Gen 1 is OverworldState:openPC(onDone); Gold is
--     World:openPc(opts).  Probing for the METHOD rather than for the
--     generation keeps this working if a facade gains the other spelling, and
--     degrades to a message instead of erroring inside the START menu if a
--     build ever has neither.
--
-- The row's shape is the one both START menus already accept: a `label` and
-- an `onSelect`, and deliberately NO `value`.  That is the arm Gold's
-- src/ui/gen2/StartMenu.lua choose() takes for a hook-injected entry, and it
-- is what src/ui/StartMenu.lua has built its own rows out of all along.

local ROW_LABEL = "PC"

-- Gold draws two lines about the highlighted row in the MENU ACCOUNT panel at
-- the bottom-left, and leaves the PREVIOUS row's text standing for a row that
-- carries none -- so a row without `desc` looks like it belongs to whatever
-- was highlighted before it.  Gen 1's menu has no such panel and ignores it.
local ROW_DESC = { "Storage", "system" }

return function(mod)
  local Strings = require("src.core.Strings")

  -- The live overworld (Gen 1) or World (Gold), or nil when no map is up --
  -- during the boot cinema, or on a title screen.
  local function liveWorld()
    local api = mod.world
    if not (api and type(api.overworld) == "function") then return nil end
    local ok, world = pcall(api.overworld, api)
    if not ok then return nil end
    return world
  end

  -- true when the PC actually opened.
  --
  -- On Gold the PC pushes itself OVER the START menu and pops back to it,
  -- which is what PACK and POKEGEAR do there too, so B lands you back on this
  -- row.  On Gen 1 the START menu has already closed itself by the time a row
  -- runs, so the PC opens over the overworld.  Both match how the rest of
  -- that generation's menu behaves, which is the point.
  local function openPC()
    local world = liveWorld()
    if not world then return false end
    if type(world.openPc) == "function" then        -- Gen 2: Gold
      return (pcall(world.openPc, world, {}))
    end
    if type(world.openPC) == "function" then        -- Gen 1: Red/Blue/Yellow
      return (pcall(world.openPC, world))
    end
    return false
  end

  -- Only reachable if the world went away between the menu opening and the
  -- press, so this is a safety net and not a feature.  TextBox is the shared
  -- renderer both generations print dialogue with, so one push is right on
  -- either.
  local function sayUnavailable(game)
    if not (game and game.stack) then return end
    local ok, TextBox = pcall(require, "src.render.TextBox")
    if not (ok and TextBox) then return end
    game.stack:push(TextBox.new(game, Strings("The PC is not\navailable now.")))
  end

  mod.hooks:wrap("ui.start_menu.items", function(next, game, items)
    items = next(game, items) or items
    -- A hook that answered with something other than a list is the engine's
    -- problem to report; this one just declines to index it.
    if type(items) ~= "table" then return items end
    table.insert(items, 1, {
      label = Strings(ROW_LABEL),
      desc = ROW_DESC,
      -- Gold passes the game here; Gen 1 passes nothing.  `game` from the
      -- hook is the same object either way, so it is the fallback.
      onSelect = function(pressedGame)
        if not openPC() then sayUnavailable(pressedGame or game) end
      end,
    })
    return items
  end)

  mod.exports.version = "0.1.0"
  mod.log:info("mobile_pc 0.1.0")
end
