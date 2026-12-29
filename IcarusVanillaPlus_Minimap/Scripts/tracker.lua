-- Finds actors of a class by asking the game for the living ones each time they are needed.
-- The game keeps them sorted by class, so this is quick, unlike looking through every object
-- (FindAllOf). Nothing is remembered between calls, neither the object, which the game can
-- free, nor its name: looking up the name of a deleted object stops the game for 50 ms.

local Tracker = { log = function(_) end }

local SLOW_SECONDS = 5      -- time between scans when only the slow way works

local works = nil           -- nil: not tried yet
local wrapped = false       -- list entries are parameters, with the object inside
local scannedAt = {}        -- class path -> time of the last slow scan
local watched = {}          -- class path -> { version, changedAt }

local function valid(o) return o ~= nil and o.IsValid ~= nil and o:IsValid() end

-- The raw list of living actors. context: any object in the world, such as the controller.
local function ask(context, classPath)
    local out = {}
    StaticFindObject("/Script/Engine.Default__GameplayStatics")
        :GetAllActorsOfClass(context, StaticFindObject(classPath), out)
    out = out.OutActors or out
    if type(out) == "table" then return out end
    local list = {}
    out:ForEach(function(i, entry) list[i] = entry end)
    return list
end

-- Tries it with a class that always has an actor: the controller itself.
local function try(context)
    local ok, err = pcall(function()
        local me = context:GetAddress()
        for _, entry in ipairs(ask(context, "/Script/Engine.PlayerController")) do
            wrapped = tostring(entry:type()):find("UnrealParam") ~= nil
            local actor = entry
            if wrapped then actor = entry:get() end
            if actor:GetAddress() == me then return end
        end
        error("the list doesn't hold the controller")
    end)
    works = ok
    Tracker.log(ok and "actor lists: from the game"
        or "actor lists: full scan every " .. SLOW_SECONDS .. " s, because: " .. tostring(err))
end

-- Calls fn(actor) for every living actor of a native class. short: the class name without its
-- path. Returns false when it didn't look, because the slow way was used a moment ago.
function Tracker.each(context, classPath, short, fn)
    if works == nil then try(context) end
    if works then
        for _, entry in ipairs(ask(context, classPath)) do
            local actor = entry
            if wrapped then actor = entry:get() end
            if valid(actor) then fn(actor) end
        end
        return true
    end
    local now = os.time()
    if now - (scannedAt[classPath] or 0) < SLOW_SECONDS then return false end
    scannedAt[classPath] = now
    for _, actor in ipairs(FindAllOf(short) or {}) do
        if valid(actor) then fn(actor) end
    end
    return true
end

-- A function that tells an actor's class name. Reads each class only once, so make a new one
-- for every pass over a list.
function Tracker.classNames()
    local names = {}
    return function(actor)
        local class = actor:GetClass()
        local address = class:GetAddress()
        local name = names[address]
        if not name then
            name = class:GetFName():ToString()
            names[address] = name
        end
        return name
    end
end

-- Counts new actors of a class. filter(className): which ones to count.
function Tracker.watch(classPath, filter)
    local w = { version = 0, changedAt = 0 }
    watched[classPath] = w
    local ok, err = pcall(NotifyOnNewObject, classPath, function(obj)
        pcall(function()
            if filter(obj:GetClass():GetFName():ToString()) then
                w.version, w.changedAt = w.version + 1, os.time()
            end
        end)
    end)
    if not ok then Tracker.log("cannot watch " .. classPath .. ": " .. tostring(err)) end
end

function Tracker.version(classPath) return watched[classPath].version end
function Tracker.changedAt(classPath) return watched[classPath].changedAt end

return Tracker
