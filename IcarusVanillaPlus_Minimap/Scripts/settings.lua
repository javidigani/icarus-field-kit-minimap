-- The options in the settings window, and the file that remembers them between games: one
-- "name=value" per line in IcarusVanillaPlus_Minimap_settings.txt in ue4ss\Mods (keep.lua).
-- Deleting it brings the defaults back.

local Keep = require("keep")

local Settings = { log = function(_) end }

Settings.ZOOMS = { 300, 600, 1200 }   -- metres shown across the minimap

-- Current values, starting from the defaults.
local values = {
    minimap = true,
    playerNames = false,
    animalNames = false,
    buildings = true,
    infrastructure = true,
    compass = true,
    zoom = 600,
    viewerFile = true,        -- write position.json for the browser viewer; only in the file
}
local ORDER = { "minimap", "playerNames", "animalNames", "buildings", "infrastructure", "compass", "zoom", "viewerFile" }

local path = nil

local function parse(key, text)
    if type(values[key]) == "boolean" then
        if text == "true" then return true elseif text == "false" then return false end
    elseif key == "zoom" then
        for _, z in ipairs(Settings.ZOOMS) do if tostring(z) == text then return z end end
    end
    return nil
end

local function save()
    if not path then return end
    local fh, err = io.open(path, "w")
    if not fh then return Settings.log("could not save the settings: " .. tostring(err)) end
    for _, key in ipairs(ORDER) do fh:write(key, "=", tostring(values[key]), "\n") end
    fh:close()
end

-- old: settings.txt in the mod's folder, where earlier versions kept the file.
function Settings.load(old)
    local folder = old:match("^(.*)[/\\][^/\\]+$") or "."
    Keep.log = Settings.log
    path = Keep.path(folder, "settings.txt")
    local name = Keep.find(path, folder .. "/settings.txt")
    local fh = name and io.open(name, "r")
    if not fh then return save() end      -- so that the file is there to edit
    local found = {}
    for line in fh:lines() do
        local key, text = line:match("^%s*(%w+)%s*=%s*(%w+)%s*$")
        local value = nil
        if key and values[key] ~= nil then value = parse(key, text) end
        if value ~= nil then values[key], found[key] = value, true end
    end
    fh:close()
    for _, key in ipairs(ORDER) do if not found[key] then return save() end end      -- adds new options
end

function Settings.get(key) return values[key] end

function Settings.set(key, value)
    if values[key] == value then return end
    values[key] = value
    Settings.log(key .. " = " .. tostring(value))
    save()
end

function Settings.toggle(key) Settings.set(key, not values[key]) end

function Settings.nextZoom()
    for i, z in ipairs(Settings.ZOOMS) do
        if z == values.zoom then return Settings.set("zoom", Settings.ZOOMS[i % #Settings.ZOOMS + 1]) end
    end
end

return Settings
