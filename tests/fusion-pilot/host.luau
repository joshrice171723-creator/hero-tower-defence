-- Local stand-ins required while loading Fusion's Roblox provider.
local task = {spawn = function(fn, ...) fn(...) end, defer = function() error("unexpected defer") end}
local warn = error
local Vector3 = {one = vector.create(1,1,1)}
local Color3 = {new = vector.create}
local Enum = {
    ZIndexBehavior = {Sibling = 1}, SurfaceGuiSizingMode = {PixelsPerStud = 1},
    SurfaceType = {Smooth = 1}, Font = {SourceSans = 1},
}
local services = {
    RunService = {
        IsStudio = function() return false end, IsClient = function() return false end,
        Heartbeat = {Connect = function() return {Disconnect = function() end} end},
    },
    HttpService = {}, TweenService = {},
}
local game = {GetService = function(_, key) return assert(services[key], key) end}
local root = {}
local loaders, loaded = {}, {}
local function register(path, factory)
    local node = root
    for segment in string.gmatch(path, "[^/]+") do
        node[segment] = node[segment] or {Parent = node}
        node = node[segment]
    end
    loaders[node] = factory
end
local function import(node)
    if loaded[node] == nil then
        loaded[node] = assert(loaders[node], "missing module")(node, import)
    end
    return loaded[node]
end
