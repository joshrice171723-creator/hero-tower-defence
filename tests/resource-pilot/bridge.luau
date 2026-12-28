-- Model only the ModuleScript lookups used by TestEZ and one leaf spec.
local nativeRequire = require
local _G, tick, warn = {}, os.clock, print
local game = {}
function game:GetService(name)
    assert(name == "TestService")
    return {Error = function(_, message) print(message) end}
end

local packageRoot = {Reporters = {}}
packageRoot.Reporters.Parent = packageRoot
local function module(parent, name, factory)
    local node = {Name = name, Parent = parent, factory = factory}
    parent[name] = node
    return node
end
local function require(node)
    if node.value == nil then node.value = node.factory(node) end
    return node.value
end

-- TESTEZ_FACTORIES

local spec = module({}, "regression.spec", function()
    return nativeRequire("./regression.spec")
end)
function spec:IsA(class) return class == "ModuleScript" end
function spec:GetDescendants() return {} end

local results = require(packageRoot.TestBootstrap):run({spec})
assert(results.successCount == 8 and results.failureCount == 0
    and results.skippedCount == 0 and #results.errors == 0, "Incomplete or failing suite")
