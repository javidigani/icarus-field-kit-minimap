-- Optional: the cairns that the Cairn Atlas mod draws on this map. That mod says through a shared
-- variable of UE4SS whether they are on, and reads from another one what the player chose here.

local Cairns = {}

local ON = "IcarusVanillaPlus_CairnAtlas.onMinimap"

-- true, false, or nil when the atlas isn't running.
function Cairns.get()
    local text = ModRef:GetSharedVariable(ON)
    if text == "1" then return true elseif text == "0" then return false end
    return nil
end

function Cairns.toggle()
    local last = ModRef:GetSharedVariable(ON .. ".pick")
    local number = tonumber(tostring(last):match("^%d+")) or 0
    ModRef:SetSharedVariable(ON .. ".pick", (number + 1) .. ";" .. (Cairns.get() and 0 or 1))
end

return Cairns
