---@diagnostic disable: lowercase-global, missing-return
---@class ScenariosInPackParams
---@field pack string pack id
---@field noprint? boolean Supress printing of output. Use this when you want to process raw results yourself

---@class ScenariosInPackResult
---@field name string scenario display name
---@field description string Description of the scenario
---@field scenario_id string scenario ID. Unique to that scenario's pack
---@field pack_id string Pack ID that the scenario belongs to
---@field fqid string scenario Fully-Qualified ID of the form pack_id/scenario/scenario_id
---@field character_min integer minimum number of characters in scenario
---@field character_max integer maximum number of characters in scenario

---List all Scenarios in a specific content pack
---By default this prints its output. If you would like to process the results in
---a different way, pass `noprint = true` to params, and use the results.
---@param params ScenariosInPackParams
---@return ScenariosInPackResult[]
function list_scenarios_in_pack(params) end

-- Examples:

-- using print mode instead of results mode
list_scenarios_in_pack({ pack = "shoggoths-team" })

-- using results mode
local results = list_scenarios_in_pack({ pack = "shoggoths-team", noprint = true })
for index, result in ipairs(results) do
  print(index, result.fqid, result.name, result.description, result.character_min, result.character_max)
end
