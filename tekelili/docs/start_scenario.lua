---@diagnostic disable: lowercase-global, missing-return
---@class StartScenario
---@field scenario? string the scenario to sign in as. use "$RANDOM" or do not pass to get a random scenario
---@field character_ids? string[] up to 6 character ids. not all scenarios support this many. random characters will be added if you don't provide enough, if you provide too many than the later ones won't be added

---Start a Scenario. Scenarios vary between 1-6 characters and
---You may want to use the `character_search()`, `list_packs()`, or `list_characters_in_pack()` api calls to find
---characters to roleplay as before calling `start_scenario()`
---@param opts StartScenario Scenario Options
function start_scenario(opts)
  -- implemented in native code
end

-- Examples

-- random scenario
start_scenario({ scenario = "$RANDOM" })

-- also random scenario
start_scenario({})

-- a specific scenario
start_scenario({ scenario = "jeopardy-contestants" })

-- pick two characters
start_scenario({ character_ids = { "mall-fountain-ghost", "dagon" } })
