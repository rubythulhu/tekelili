package tekelili

import "../vendor/yith/mcp"
import lua "vendor:lua/5.4"

Tekelili :: struct {
	tk_content: ^Tekelili_Content,
	mcp_server: mcp.Server,
}

NAME :: "Tekelili MCP"
DESC :: "Tekelili Agent Personality/Roleplay MCP"
VERSION :: "1.0.0"
make_tekelili :: proc() -> (tk: Tekelili) {
	tk.tk_content = new(Tekelili_Content)
	tk.mcp_server = mcp.make_server(NAME, DESC, VERSION)
	srv, tkc := &tk.mcp_server, tk.tk_content
	load_builtin_content(tkc, {"*"})
	index_content(tkc)
	content_tools(srv)
	mcp.add_custom_data(srv, "tk_content", tk.tk_content)
	mcp.add_help(srv, #load("docs/tekelili_help.md"))
	return
}

get_tkcontent :: proc(state: ^lua.State) -> ^Tekelili_Content {
	tkc, ok := mcp.get_custom_data(state, "tk_content")
	if !ok { panic("Tekelili_Content should always be stored in server custom data") }
	return cast(^Tekelili_Content)tkc
}


start_tekelili :: proc(tk: ^Tekelili) {
	mcp.start_stdio(&tk.mcp_server)
}

destroy_tekelili :: proc(tk: ^Tekelili) {
	mcp.destroy_server(&tk.mcp_server)
	destroy_tekelili_content(tk.tk_content)
	free(tk.tk_content)
}
