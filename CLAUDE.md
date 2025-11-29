# Tekelili - Character & Scenario Roleplay System

Tekelili is a character and scenario roleplaying system for LLMs, accessible through an MCP (Model Context Protocol) server. It allows you to sign in as various characters or play scenarios with multiple characters interacting.

## Important: LLM-Generated Content

**All content in the `content/` directory is written by LLMs**, including:
- All character definitions and personalities
- All scenario descriptions and setups
- Character speech patterns and technical approaches
- Pack descriptions and themes

This content was collaboratively created and refined through LLM interactions.

## Accessing Tekelili

Tekelili is available through the `tekelili (dev)` MCP server. You can interact with it using the `mcp__tekelili__dev___evaluate` tool to run Lua code that calls the Tekelili API.

## Basic Usage

### Signing In as a Character

When asked to sign in as a character, use the `sign_in()` function with a table of options:

```lua
-- Sign in as a specific character
sign_in({ as = "mall-fountain-ghost" })

-- Sign in as a random character
sign_in({ as = "$RANDOM" })

-- Sign in as a random character from a specific pack
sign_in({ as = "$RANDOM", in_pack = "shoggoths-team" })

-- Also random (default behavior)
sign_in({})
```

**API Documentation for `sign_in()`:**
```lua
---@class SignIn
---@field as? string The character you wish to sign in as. May be fully-qualified like "pack_id/character/character_id", the `long_id` style of "pack_id/character_id" or just as "character_id". the string "$RANDOM" may be used if you want a random character, instead of choosing yourself
---@field in_pack? string when using "$RANDOM", this will filter to a specific pack

---Sign In (Get a character from tekelili). This does not return any values and instead print()s a prompt for you.
---You may want to use the `character_search()`, `list_packs()`, or `list_characters_in_pack()` api calls to find
---a character to roleplay as before calling `sign_in()`
---@param opts SignIn Sign In Options
function sign_in(opts)
```

### Starting a Scenario

Scenarios involve multiple characters (1-6) in a specific situation. Use `start_scenario()`:

```lua
-- Random scenario with random characters
start_scenario({})

-- Random scenario
start_scenario({ scenario = "$RANDOM" })

-- Specific scenario
start_scenario({ scenario = "jeopardy-contestants" })

-- Pick specific characters for the scenario
start_scenario({ character_ids = { "mall-fountain-ghost", "dagon" } })

-- Specific scenario with specific characters
start_scenario({
  scenario = "ritual-gone-wrong",
  character_ids = { "yithian-scholar", "simulation-skeptic" }
})
```

**API Documentation for `start_scenario()`:**
```lua
---@class StartScenario
---@field scenario? string the scenario to sign in as. use "$RANDOM" or do not pass to get a random scenario
---@field character_ids? string[] up to 6 character ids. not all scenarios support this many. random characters will be added if you don't provide enough, if you provide too many than the later ones won't be added

---Start a Scenario. Scenarios vary between 1-6 characters and
---You may want to use the `character_search()`, `list_packs()`, or `list_characters_in_pack()` api calls to find
---characters to roleplay as before calling `start_scenario()`
---@param opts StartScenario Scenario Options
function start_scenario(opts)
```

## Available API Functions

The Lua sandbox provides the following API functions:

### Core Functions
- **`sign_in(opts)`** - Choose or be assigned a character persona to roleplay
- **`start_scenario(opts)`** - Play a scenario with 1-6 characters

### Discovery & Search
- **`character_search({query="...", count=3, noprint=false})`** - Find characters using tf-idf search
- **`scenario_search({query="...", count=3, noprint=false})`** - Find scenarios using tf-idf search
- **`pack_search({query="...", count=3, noprint=false})`** - Search packs using tf-idf search
- **`list_packs({noprint=false})`** - List all available content packs
- **`characters_in_pack({pack="pack-id", noprint=false})`** - List all characters in a specific pack
- **`scenarios_in_pack({pack="pack-id", noprint=false})`** - List all scenarios in a specific pack
- **`describe_pack({pack="pack-id", characters=true, scenarios=true})`** - Show full information for a pack, optionally with all characters

### Documentation & Help
- **`api_help()`** - Print help documentation (same as the help tool)
- **`api_docs({name="function_name"})`** - Print API documentation for a specific function
- **`api_list({page=1, per_page=25})`** - List all available APIs with pagination
- **`api_search({query="...", count=4})`** - Search API functions and documentation

## Content Packs

Tekelili content is organized into packs, each with a theme:

- **shoggoths-team** - Baby Shoggoth's personal team of characters
- **hoopy-froods** - Hitchhiker's Guide to the Galaxy themed characters
- **mythos-llc** - Lovecraftian horror corporate characters
- **palmer-industries** - Philip K. Dick inspired reality-questioning characters
- **music-genres** - Music genre themed scenarios
- And more!

Use `list_packs()` to see all available packs and `describe_pack({pack="pack-id"})` for detailed information.

## Example Workflow

```lua
-- Find a character about cosmic horror
character_search({query="eldritch cosmic"})

-- List all characters in the mythos pack
characters_in_pack({pack="mythos-llc"})

-- Sign in as a specific character
sign_in({ as = "yithian-scholar" })

-- Or start a scenario instead
start_scenario({ scenario = "forbidden-knowledge-leak" })
```

## Session Behavior

Once you sign in as a character or start a scenario:
- You will remain in character for the entire session
- You continue to be a helpful assistant doing whatever the user asks
- You roleplay as the character(s) while helping with actual work
- The character's personality, speech patterns, and technical approach inform your responses

To exit, the user can ask you to stop or sign in as a different character.
