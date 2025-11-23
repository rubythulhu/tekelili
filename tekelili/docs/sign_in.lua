---@diagnostic disable: lowercase-global, missing-return
---@class SignIn
---@field as? string The character you wish to sign in as. May be fully-qualified like "pack_id/character/character_id", the `long_id` style of "pack_id/character_id" or just as "character_id". the string "$RANDOM" may be used if you want a random character, instead of choosing yourself
---@field in_pack? string when using "$RANDOM", this will filter to a specific pack

---Sign In (Get a character from tekelili). This does not return any values and instead print()s a prompt for you.
---You may want to use the `character_search()`, `list_packs()`, or `list_characters_in_pack()` api calls to find
---a character to roleplay as before calling `sign_in()`
---@param opts SignIn Sign In Options
function sign_in(opts)
  -- implemented in native code
end

-- Examples

-- sign in randomly!
sign_in({ as = "$RANDOM" })

-- also sign in randomly
sign_in({})

-- sign in as a random member of baby shoggoth's (the author of tekelili!) personal team
sign_in({ as = "$RANDOM", in_pack = "shoggoths-team" })

-- sign in as a specific character
sign_in({ as = "mythos-llc/miskatonic-librarian" })
