package tekelili

import mcp "../vendor/yith/mcp"
import "core:fmt"
import "core:mem"
import "core:os"
import "core:path/filepath"
import "core:strings"


USE_BACK :: #config(back, false)
TRACK_DETAILS :: #config(track_verbose, true)

main :: proc() {
	when ODIN_DEBUG {
		when USE_BACK {
			track: back.Tracking_Allocator
			back.tracking_allocator_init(&track, context.allocator)
			defer back.tracking_allocator_destroy(&track)

			context.allocator = back.tracking_allocator(&track)
			defer back.tracking_allocator_print_results(&track)

			context.assertion_failure_proc = back.assertion_failure_proc
			back.register_segfault_handler()
		} else {
			track: mem.Tracking_Allocator
			mem.tracking_allocator_init(&track, context.allocator)
			track.bad_free_callback = mem.tracking_allocator_bad_free_callback_add_to_array
			context.allocator = mem.tracking_allocator(&track)
			defer tracking_alloc_report_and_cleanup(&track)
		}
	}

	tk := make_tekelili()

	if len(os.args) > 1 {
		post_cmd_args := len(os.args) > 2 ? os.args[2:] : {}
		ok: bool = true
		switch os.args[1] {
		case "stdio": mcp.start_stdio(&tk.mcp_server)
		case "tools":
			basename := filepath.base(os.args[0])
			prefix := strings.join({basename, os.args[1]}, " ")
			defer delete(prefix)
			ok = mcp.cli_tool_access(&tk.mcp_server, prefix, post_cmd_args)
		case: cli_help()
		}
		if !ok { os.exit(1) }
	} else {
		cli_help()
	}

	cli_help :: proc() {
		basename := filepath.base(os.args[0])
		fmt.eprintfln("Usage: %s [command]", basename)
		fmt.eprintln("\nCommands:")
		fmt.eprintln("\tstdio      | start mcp stdio server")
		fmt.eprintln("\ttools      | human access for the 5 tools that this mcp gives to LLMs")
	}

	destroy_tekelili(&tk)
}


tracking_alloc_report_and_cleanup :: proc(track: ^mem.Tracking_Allocator) {
	if len(track.allocation_map) > 0 {
		fmt.eprintf("=== %v allocations not freed: ===\n", len(track.allocation_map))
		total: int
		for _, entry in track.allocation_map {
			total += entry.size
			when TRACK_DETAILS {
				fmt.eprintf("- %v bytes @ %v\n", entry.size, entry.location)
			}
		}
		fmt.eprintf("-> %v bytes total\n", total)
	}
	if len(track.bad_free_array) > 0 {
		fmt.eprintf("=== %v incorrect frees: ===\n", len(track.bad_free_array))
		for entry in track.bad_free_array {
			when TRACK_DETAILS {
				fmt.eprintf("- %p @ %v\n", entry.memory, entry.location)
			}
		}
	}
	mem.tracking_allocator_destroy(track)
}
