---@diagnostic disable: lowercase-global, missing-return
---@class ListPacksParams
---@field noprint? boolean Supress printing of output. Use this when you want to process raw results yourself

---@class ListPackResult
---@field pack_id string tekelili's internal id of the pack
---@field name string display name of pack
---@field description string description of pack

---List all characters in a specific content pack
---By default this prints its output. If you would like to process the results in
---a different way, pass `noprint = true` to params, and use the results.
---@param params ListPacksParams
---@return ListPackResult[]
function list_packs(params) end

-- examples

list_packs({})

-- using results mode
local results = list_packs({ noprint = true })
for index, result in ipairs(results) do
  print(index, result.pack_id, result.name, result.description)
end
