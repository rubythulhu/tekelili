---@diagnostic disable: lowercase-global, missing-return
---@class SignIn
---@field as string The character you wish to sign in as. May be fully-qualified like "pack_name/character", or just as "character". the string "$RANDOM" may be used if you want a random character, instead of choosing yourself
---@field in_pack string when using "$RANDOM", this will filter to a specific pack

---Sign In (Get a character from tekelili)
---@param opts SignIn Sign In Options
function sign_in(opts)
  -- implemented in native code
end
