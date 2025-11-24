---@diagnostic disable: lowercase-global, missing-return
---@class PackSearchParams
---@field query string Search terms for the pack
---@field count? integer Number of results to return. min=1, max=10, default=4
---@field noprint? boolean Supress printing of output. Use this when you want to process raw results yourself

---@class PackSearchResult
---@field name string Pack display name
---@field description string Description of the pack
---@field pack_id string Pack ID
---@field score number The TF/IDF Score for this search result

---Search for packs using a TF/IDF backend
---By default this prints its output. If you would like to process the results in
---a different way, pass `noprint = true` to params, and use the results.
---@param params PackSearchParams
---@return PackSearchResult[]
function pack_search(params) end

-- Examples:

-- using print mode instead of results mode
pack_search({ query = "shoggoth" })

-- using results mode
local results = pack_search({ query = "lovecraft", noprint = true })
for index, result in ipairs(results) do
  print(index, result.pack_id, result.score)
end
