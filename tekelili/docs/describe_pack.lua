---@diagnostic disable: lowercase-global, missing-return
---@class DescribePackParams
---@field pack string pack id
---@field characters? boolean Whether to also print characters in pack

---List all characters in a specific content pack
---this never returns results, only prints output
---@param params DescribePackParams
function describe_pack(params) end

-- Examples:

-- using print mode instead of results mode
describe_pack({ pack = "shoggoths-team" })
