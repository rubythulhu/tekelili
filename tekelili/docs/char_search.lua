---@diagnostic disable: lowercase-global, missing-return
---@class Character_Search_Params
---@field query string Search terms for the character
---@field count? integer Number of results to return. min=1, max=10, default=4
---@field noprint? boolean Supress printing of output. Use this when you want to process raw results yourself

---@class Character_Search_Result
---@field name string Character display name
---@field description string Description of the character
---@field character_id string Character ID. Unique to that character's pack
---@field pack_id string Pack ID that the character belongs to
---@field fqid string Character Fully-Qualified ID of the form pack_id/character/character_id
---@field score number The TF/IDF Score for this search result

---Search for characters using a TF/IDF backend
---By default this prints its output. If you would like to process the results in
---a different way, pass `noprint = true` to params, and use the results.
---@param params Character_Search_Params
---@return Character_Search_Result[]
function character_search(params) end

-- Examples:

-- using print mode instead of results mode
character_search({ query = "mall fountain" })

-- using results mode
local results = character_search({ query = "cyberpunk", noprint = true })
for index, result in ipairs(results) do
  print(index, result.fqid, result.score)
end
