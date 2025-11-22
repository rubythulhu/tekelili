package tekelili

import "core:fmt"
import "core:log"
import "core:mem"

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
	char, ok := random_character(&tk.tk_content, "shoggoths-team")
	prompt := render_sign_in_prompt(char)
	defer delete(prompt)
	fmt.print(prompt)
	results := search_characters(&tk.tk_content, "fountain ghost mall librarian researcher", 10)
	fmt.printfln("%#v", results)
	fmt.print(search_characters_txt(&tk.tk_content, results))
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
