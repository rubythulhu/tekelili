package tekelili_mcp

import mcp "../vendor/miskatonic-mcp/mcp" // vendor dir / submodule
// import mcp "../../miskatonic-mcp/mcp" // dev / unpushed
import lua "vendor:lua/5.4"

Tekelili_Content :: struct {
	characters: [dynamic]Character,
	scenarios:  [dynamic]Scenario,
	packs:      [dynamic]Pack,
}
Tekelili :: struct {
	tk_content: Tekelili_Content,
	mcp_server: mcp.Server,
}

NAME :: "Tekelili MCP"
DESC :: "Tekelili Agent Personality/Roleplay MCP"
VERSION :: "1.0.0"
make_tekelili :: proc() -> (tk: Tekelili) {
	tk.mcp_server = mcp.make_server(NAME, DESC, VERSION)
	mcp.add_custom_data(&tk.mcp_server, "tk_content", &tk.tk_content)
	load_builtin_content(&tk.tk_content)
	return
}

tk_content_from_sandbox :: proc {
	tk_content_from_sandbox_box,
	tk_content_from_sandbox_lua,
}
tk_content_from_sandbox_box :: proc(sandbox: mcp.Sandbox) -> ^Tekelili_Content {
	return tk_content_from_sandbox_lua(sandbox.lua_state)
}
tk_content_from_sandbox_lua :: proc(state: ^lua.State) -> ^Tekelili_Content {
	tkc, ok := mcp.custom_data_from_sandbox_lua(state, "tk_content")
	if !ok {panic("Tekelili_Content should always be stored in server custom data")}
	return cast(^Tekelili_Content)tkc
}


start_tekelili :: proc(tk: ^Tekelili) {
	mcp.start_stdio(&tk.mcp_server)
}
