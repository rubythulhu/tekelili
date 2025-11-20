package tekelili_mcp

import mcp "../vendor/miskatonic-mcp/mcp"

main :: proc() {
  server := mcp.make_server("Tekelili MCP", "Tekelili Agent Personality/Roleplay MCP", "1.0.0")

  // nothing configured yet but this will still start up and serve miskatonic's built-in apis

  mcp.start_stdio(&server)
}
