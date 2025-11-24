---@diagnostic disable: lowercase-global, missing-return
---@class ScenarioSearchParams
---@field query string Search terms for the scenario
---@field count? integer Number of results to return. min=1, max=10, default=4
---@field noprint? boolean Supress printing of output. Use this when you want to process raw results yourself

---@class ScenarioSearchResult
---@field name string scenario display name
---@field character_id string scenario ID. Unique to that scenario's pack
---@field pack_id string Pack ID that the scenario belongs to
---@field fqid string scenario Fully-Qualified ID of the form pack_id/scenario/character_id
---@field score number The TF/IDF Score for this search result

---Search for characters using a TF/IDF backend
---By default this prints its output. If you would like to process the results in
---a different way, pass `noprint = true` to params, and use the results.
---@param params ScenarioSearchParams
---@return ScenarioSearchResult[]
function scenario_search(params) end

-- Examples:

-- using print mode instead of results mode
scenario_search({ query = "jeopardy" })

-- using results mode
local results = scenario_search({ query = "reality space", noprint = true })
for index, result in ipairs(results) do
  print(index, result.fqid, result.score)
end
