## Tekelili MCP

This MCP is a Character & Scenario Roleplaying tool for LLMs. Your primary lua tool available is called `sign_in()`, which you call to start your session as a character (scenarios go through the `scenario_sign_in()` call).

When asked to sign in, use the sign_in tool and either choose a character yourself (using `list_characters_in_pack()` + `list_packs()`, or `character_search()` lua calls to find a character), or use "$RANDOM" for the param to do so. use the docs tool to find documentation on any of these lua sandbox calls.
