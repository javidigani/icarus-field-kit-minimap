-- IcarusVanillaPlus_Minimap
-- * Draws a minimap at the top of the game screen (overlay.lua).
-- * Also writes your position to position.json for the optional browser viewer.
-- * Shows distances on the game's compass (compass.lua).
-- It only reads game state. It changes nothing in the game world.
-- The menu (F2) shows or hides the minimap and opens the settings window (window.lua).

local Renamed = require("renamed")
if Renamed.oldCopyIsOn(debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)[/\\][Ss]cripts[/\\]") or ".") then
    print("[IcarusVanillaPlus_Minimap] " .. Renamed.MESSAGE .. "\n")
    return
end

local VIEWER_INTERVAL_MS = 200

local Overlay = require("overlay")
local Bar = require("bar")
local Identity = require("identity")
local Settings = require("settings")
local Window = require("window")
local Compass = require("compass")
local Menu = require("menu")
local Fog = require("fog")
local MapData = require("mapdata")

local function modDir()
    local src = debug.getinfo(1, "S").source:gsub("^@", "")
    return src:match("^(.*)[/\\][Ss]cripts[/\\]") or "."
end

local OUT = modDir() .. "\\position.json"
local TMP = OUT .. ".tmp"
local seq = 0
local lastError = nil

local function log(msg) print("[IcarusVanillaPlus_Minimap] " .. msg .. "\n") end
Overlay.log = log
Identity.log = log
Settings.log = log
Window.log = log
require("fonts").log = log
Compass.log = log
Settings.load(modDir() .. "\\settings.txt")
Fog.log = log
Fog.file = modDir() .. "\\fog.png"

local function esc(s)
    return (tostring(s):gsub('[%c"\\]', function(c) return string.format("\\u%04x", c:byte()) end))
end

local function f1(v) return string.format("%.1f", v or 0) end

local function valid(o) return o ~= nil and o.IsValid ~= nil and o:IsValid() end

-- Prefers the in-game character name (ActiveCharacter.CharacterName on the Icarus
-- player state), then the Steam name.
local function playerName(ps)
    for _, get in ipairs({
        function() return ps.ActiveCharacter.CharacterName:ToString() end,
        function() return ps:GetActiveCharacter().CharacterName:ToString() end,
    }) do
        local okC, n = pcall(get)
        if okC and type(n) == "string" and n ~= "" then return n end
    end
    local ok, name = pcall(function() return ps.PlayerNamePrivate:ToString() end)
    if ok and name and name ~= "" then return name end
    ok, name = pcall(function() return ps:GetPlayerName():ToString() end)
    if ok and name then return name end
    return "?"
end

-- UEHelpers.GetPlayerController() returns the first player controller, which on a
-- hosted game can belong to another player, so find the local one.
-- Never keep UObject references between frames: the game frees actors on map changes,
-- respawns and loads, and touching a freed object crashes the game (IsValid can't
-- catch it). Everything is looked up fresh on each call instead.
-- The engine object lives as long as the game, so it is the one reference that is
-- safe to keep. Walking Engine -> viewport -> local player each frame is cheap,
-- unlike scanning every object with FindAllOf.
local engine = nil
local function localController()
    if not valid(engine) then engine = FindFirstOf("GameEngine") end
    if valid(engine) then
        local ok, pc = pcall(function()
            return engine.GameViewport.GameInstance.LocalPlayers[1].PlayerController
        end)
        if ok and valid(pc) then return pc end
    end
    local all = FindAllOf("PlayerController")
    if all then
        for _, c in ipairs(all) do
            if valid(c) and c:IsLocalPlayerController() then return c end
        end
    end
    return nil
end

-- Tamed animals: mounts, pets and livestock are all IcarusMountCharacter actors.
local Tracker = require("tracker")
local Buildings = require("buildings")
local Infra = require("infrastructure")
Tracker.log = log
Buildings.log = log
Infra.log = log

local loggedFailure = {}
local function logFailure(what, err)
    if not loggedFailure[what] then loggedFailure[what] = true; log(what .. " failed: " .. tostring(err)) end
end

local loggedTame = {}
local function str(v)
    if v == nil then return nil end
    local ok, s = pcall(function() return v:ToString() end)
    if ok and type(s) == "string" and s ~= "" then return s end
    if type(v) == "string" and v ~= "" then return v end
    return nil
end
local function tameName(a, cls)
    for _, get in ipairs({
        function() return a.MountName end,
        function() return a.ActorState.MountName end,
    }) do
        local ok, v = pcall(get)
        local s = ok and str(v)
        if s then return s end
    end
    -- Fall back to the species from the class name, e.g. BP_Mount_Horse_C -> Horse.
    local n = cls:gsub("_C$", ""):gsub("^BP_", ""):gsub("^Mount_", ""):gsub("^Tame_", "")
    return (n:gsub("_", " "))
end
-- Returns nil when they could not be read right now.
local function readTames(pc)
    local list = {}
    local read = Tracker.each(pc, "/Script/Icarus.IcarusMountCharacter", "IcarusMountCharacter", function(a)
        local okC, cls = pcall(function() return a:GetClass():GetFName():ToString() end)
        cls = okC and cls or "?"
        local l = a:K2_GetActorLocation()
        local name = tameName(a, cls)
        if not loggedTame[cls] then
            loggedTame[cls] = true
            log(string.format("tame found: %s name=%s", cls, name))
        end
        local okR, r = pcall(function() return a:K2_GetActorRotation() end)
        list[#list + 1] = { name = name, x = l.X, y = l.Y, z = l.Z, yaw = okR and r.Yaw or 0 }
    end)
    return read and list or nil
end

-- True while a widget is actually on screen: it and every parent are visible.
local function widgetShown(w, depth)
    depth = depth or 0
    if depth > 12 or not valid(w) then return false end
    local ok, vis = pcall(function() return w:IsVisible() end)
    if not ok or not vis then return false end
    local okO, op = pcall(function() return w:GetRenderOpacity() end)
    if okO and type(op) == "number" and op < 0.05 then return false end
    local okP, parent = pcall(function() return w:GetParent() end)
    if okP and valid(parent) then return widgetShown(parent, depth + 1) end
    -- Top of this widget's own tree: in the viewport, or inside another user widget.
    local okV, inVp = pcall(function() return w:IsInViewport() end)
    if okV and inVp then return true end
    local okT, tree = pcall(function() return w:GetOuter() end)
    if okT and valid(tree) then
        local okU, owner = pcall(function() return tree:GetOuter() end)
        if okU and valid(owner) then return widgetShown(owner, depth + 1) end
    end
    return false
end

-- A popup lasts a few seconds. If one seems to stay up much longer, it's probably a
-- hidden-but-"visible" container rather than a real popup, so stop hiding for it.
local POPUP_MAX_SECONDS = 20
local popupWasShown, popupSince, popupIgnored = false, 0, false
local function achievementShowing(pc)
    -- Only the in-prospect controller has the game HUD (not the main menu's).
    if not pc:IsA("/Script/Icarus.IcarusPlayerControllerSurvival") then return false end
    local hud = pc.UserInterface
    local shown = valid(hud) and widgetShown(hud.UMG_AccoladePopup)
    if shown ~= popupWasShown then
        popupWasShown, popupSince, popupIgnored = shown, os.time(), false
        log("achievement popup " .. (shown and "shown, hiding minimap" or "gone, minimap back"))
    end
    if shown and not popupIgnored and os.time() - popupSince > POPUP_MAX_SECONDS then
        popupIgnored = true
        log("achievement popup still 'visible' after " .. POPUP_MAX_SECONDS .. " s, showing the minimap anyway")
    end
    return shown and not popupIgnored
end

-- Map waypoints that players place (the game replicates everyone's), coloured like the player
-- who placed them. slotByPs: player state address -> place in the player list.
-- Returns nil when they could not be read right now.
local function readWaypoints(pc, slotByPs)
    local list = {}
    local read = Tracker.each(pc, "/Script/Icarus.IcarusWaypointActor", "IcarusWaypointActor", function(wp)
        local l = wp:K2_GetActorLocation()
        local okO, owner = pcall(function() return wp:GetOwningPlayerState() end)
        local w = { x = l.X, y = l.Y, z = l.Z, name = "Waypoint" }
        if okO and valid(owner) then
            w.name = playerName(owner)
            w.color = { Identity.color({ ps = owner, name = w.name }, slotByPs[owner:GetAddress()] or 1) }
        else
            w.color = { 255, 255, 255 }
        end
        list[#list + 1] = w
    end)
    return read and list or nil
end

-- Animals and waypoints are read ten times a second and drawn from this in between.
local READ_FRAMES = 6
local seen = { world = nil, tames = {}, waypoints = {} }
local frames = 0

-- Reads everything both outputs need. Returns nil when not in a game world.
local function gather()
    local pc = localController()
    if not valid(pc) then return nil end
    local world = pc:GetWorld()
    local info = {
        pc = pc, enabled = Settings.get("minimap"), zoom = Settings.get("zoom"),
        playerNames = Settings.get("playerNames"), tameNames = Settings.get("animalNames"),
    }
    Infra.enabled = Settings.get("infrastructure")
    info.world = valid(world) and world:GetAddress() or nil
    info.map = valid(world) and world:GetFName():ToString() or "unknown"
    local pawn = pc.Pawn
    if not valid(pawn) then info.noPawn = true; return info end

    -- Menus, inventory and other windows show the mouse cursor. The settings window does
    -- too, but the map stays up behind it so you see what each option does.
    local okM, cursor = pcall(function() return pc.bShowMouseCursor end)
    info.menuOpen = okM and cursor == true and not Window.isOpen() and not Menu.isOpen()

    local loc = pawn:K2_GetActorLocation()
    local rot = pc:GetControlRotation()
    info.x, info.y, info.z, info.yaw = loc.X, loc.Y, loc.Z, rot.Yaw
    local myPs = nil
    pcall(function() myPs = pc.PlayerState end)

    if seen.world ~= info.world then seen = { world = info.world, tames = {}, waypoints = {} }; frames = 0 end
    local readNow = frames % READ_FRAMES == 0
    frames = frames + 1
    if readNow then
        local okT, list = pcall(readTames, pc)
        if okT then seen.tames = list or seen.tames else logFailure("tames", list) end
    end
    info.tames = seen.tames
    local okP, popup = pcall(achievementShowing, pc)
    info.popup = okP and popup or false
    if info.world then
        local okB, b = true, nil
        if Settings.get("buildings") then okB, b = pcall(Buildings.get, info.world, pc, info.x, info.y) end
        if okB then info.buildings = b
        else logFailure("building outlines", b) end
        local okI, inf = pcall(Infra.get, info.world, pc, info.x, info.y)
        if okI then info.infra = inf
        else logFailure("infrastructure", inf) end
    end

    info.others = {}
    local mySlot = 1
    local slotByPs = {}
    local okGs, gs = pcall(function() return world.GameState end)
    if okGs and valid(gs) then
        local me = pawn:GetAddress()
        local myPsAddr = valid(myPs) and myPs:GetAddress() or nil
        local slot = 0
        slotByPs = {}
        gs.PlayerArray:ForEach(function(_, elem)
            slot = slot + 1
            local ps = elem:get()
            if not valid(ps) then return end
            if ps:GetAddress() == myPsAddr then mySlot = slot end
            slotByPs[ps:GetAddress()] = slot
            local p = ps.PawnPrivate
            if valid(p) and p:GetAddress() ~= me then
                local l = p:K2_GetActorLocation()
                local okR, r = pcall(function() return p:K2_GetActorRotation() end)
                info.others[#info.others + 1] = {
                    name = playerName(ps), x = l.X, y = l.Y, z = l.Z,
                    yaw = okR and r.Yaw or 0,
                    color = { Identity.color({ ps = ps, pawn = p, name = playerName(ps) }, slot) },
                }
            end
        end)
    end
    -- Your own colour: the game's identity for you, or your place in the player list.
    info.color = { Identity.color({ ps = myPs, pawn = pawn, pc = pc, name = "you" }, mySlot) }

    if readNow then
        local okW, list = pcall(readWaypoints, pc, slotByPs)
        if okW then seen.waypoints = list or seen.waypoints else logFailure("waypoints", list) end
    end
    info.waypoints = seen.waypoints
    return info
end

local function hex(c)
    if not c or not c[1] then return "#ff5d5d" end
    return string.format("#%02x%02x%02x", c[1], c[2], c[3])
end

local function toJson(info)
    seq = seq + 1
    if not info.enabled or info.noPawn then
        return string.format('{"seq":%d,"time":%d,"hidden":true}', seq, os.time())
    end
    local others = {}
    for _, o in ipairs(info.others) do
        others[#others + 1] = string.format('{"name":"%s","x":%s,"y":%s,"z":%s,"yaw":%s,"color":"%s"}',
            esc(o.name), f1(o.x), f1(o.y), f1(o.z), f1(o.yaw), hex(o.color))
    end
    local tl = {}
    for _, t in ipairs(info.tames or {}) do
        tl[#tl + 1] = string.format('{"name":"%s","x":%s,"y":%s,"z":%s}', esc(t.name), f1(t.x), f1(t.y), f1(t.z))
    end
    return string.format('{"seq":%d,"time":%d,"map":"%s","x":%s,"y":%s,"z":%s,"yaw":%s,"color":"%s","fog":%d,"others":[%s],"tames":[%s]}',
        seq, os.time(), esc(info.map),
        f1(info.x), f1(info.y), f1(info.z), f1(info.yaw), hex(info.color), Fog.image(info.world) or 0, table.concat(others, ","), table.concat(tl, ","))
end

local function write(json)
    local fh = io.open(TMP, "w")
    if not fh then return end
    fh:write(json)
    fh:close()
    os.remove(OUT)
    os.rename(TMP, OUT)
end

local function reportError(where, err)
    local msg = where .. ": " .. tostring(err)
    if msg ~= lastError then
        lastError = msg
        log(msg)
    end
end

-- Overlay: update every frame when possible, otherwise ~60 times a second.
local function overlayTick()
    local ok, info = pcall(gather)
    if not ok then return reportError("gather failed", info) end
    local pc = info and info.pc
    local ok2, err = pcall(Window.update, pc, info and info.world, info ~= nil and not info.noPawn)
    if not ok2 then reportError("settings window failed", err) end
    Menu.setWindow(Window.isOpen())
    Compass.update(pc, Settings.get("compass"))
    if not info or info.enabled then
        ok2, err = pcall(Fog.update, info and info.world, info and MapData[info.map], pc)
        if not ok2 then reportError("fog failed", err) end
    end
    ok2, err = pcall(Overlay.update, info)
    if not ok2 then reportError("overlay failed", err) end
end
-- Writes down when this mod held the game up, so that stutter can be traced.
local SLOW_MS = 20
local slowLines = 50
local function timedTick()
    local start = os.clock()
    overlayTick()
    local ms = (os.clock() - start) * 1000
    if ms >= SLOW_MS and slowLines > 0 then
        slowLines = slowLines - 1
        log(string.format("slow: %.0f ms in one frame", ms))
    end
end
if EngineTickAvailable then
    LoopInGameThreadAfterFrames(1, timedTick)
else
    LoopInGameThreadWithDelay(16, timedTick)
end

-- Browser viewer file, a few times a second.
if Settings.get("viewerFile") then
    LoopInGameThreadWithDelay(VIEWER_INTERVAL_MS, function()
        local ok, info = pcall(gather)
        if ok and info then
            local okJ, json = pcall(toJson, info)
            if okJ then write(json) else reportError("viewer file failed", json) end
        end
    end)
end

Bar.start()
Menu.start({ mod = "Minimap", folder = modDir(), log = log,
    onKey = function()
        if not Window.isOpen() then return false end
        Window.requestClose()
        return true
    end,
    entries = {
        { id = "minimap", name = "Minimap", icon = "minimap",
            showing = function() return Settings.get("minimap") end, choose = function() Settings.toggle("minimap") end },
        { id = "settings", name = "Minimap settings", icon = "settings", choose = Window.requestOpen },
    } })
Overlay.setMenuKey(Menu.key)

-- These only do something while the settings window is open.
RegisterKeyBind(Key.ESCAPE, Window.requestClose)
local NUMBER_KEYS = { Key.ONE, Key.TWO, Key.THREE, Key.FOUR, Key.FIVE, Key.SIX, Key.SEVEN, Key.EIGHT }
for n = 1, Window.KEY_COUNT do
    RegisterKeyBind(NUMBER_KEYS[n], function() Window.requestNumber(n) end)
end

log("loaded (overlay + viewer file at " .. OUT .. ")")
