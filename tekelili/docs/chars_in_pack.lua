---@diagnostic disable: lowercase-global, missing-return
---@class CharactersInPackParams
---@field pack string pack id
---@field noprint? boolean Supress printing of output. Use this when you want to process raw results yourself

---@class CharactersInPackResult
---@field name string Character display name
---@field description string Description of the character
---@field character_id string Character ID. Unique to that character's pack
---@field pack_id string Pack ID that the character belongs to
---@field fqid string Character Fully-Qualified ID of the form pack_id/character/character_id

---List all characters in a specific content pack
---By default this prints its output. If you would like to process the results in
---a different way, pass `noprint = true` to params, and use the results.
---@param params CharactersInPackParams
---@return CharactersInPackResult[]
function characters_in_pack(params) end

-- Examples:

-- using print mode instead of results mode
characters_in_pack({ pack = "shoggoths-team" })

-- using results mode
local results = characters_in_pack({ pack = "shoggoths-team", noprint = true })
for index, result in ipairs(results) do
  print(index, result.fqid, result.name, result.description)
end
