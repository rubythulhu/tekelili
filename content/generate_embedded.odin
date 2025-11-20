package tekelili_content

// import "../tekelili"
import "base:intrinsics"
import "core:fmt"
import "core:os"
import "core:path/filepath"
import "core:strings"

BASE_DIR :: "../content"

// TODO: revive this once new tekelili code is written

// main :: proc() {
// 	chars := strings.builder_make_len_cap(0, 1024 * 1024)
// 	defer strings.builder_destroy(&chars)

// 	scenarios := strings.builder_make_len_cap(0, 1024 * 1024)
// 	defer strings.builder_destroy(&scenarios)

// 	packs := strings.builder_make_len_cap(0, 1024 * 1024)
// 	defer strings.builder_destroy(&packs)

// 	scan_all_packs(#directory, &chars, &scenarios, &packs)

// 	{
// 		target_path := filepath.join({#directory, "..", "tekelili", "builtin_content.odin"})
// 		mode := os.O_WRONLY | os.O_TRUNC | os.O_CREATE
// 		target, err := os.open(target_path, mode, 0o644)
// 		defer os.close(target)
// 		if err != os.ERROR_NONE {
// 			fmt.println("error writing", target_path, err)
// 		} else {
// 			fmt.fprint(target, "package tekelili\n\n")

// 			fmt.fprint(target, "BUILTIN_PACKS: []Pack: {\n")
// 			fmt.fprint(target, strings.to_string(packs))
// 			fmt.fprint(target, "}\n\n")

// 			fmt.fprint(target, "BUILTIN_CHARACTERS: []Character: {\n")
// 			fmt.fprint(target, strings.to_string(chars))
// 			fmt.fprint(target, "}\n\n")

// 			fmt.fprint(target, "BUILTIN_SCENARIOS: []Scenario: {\n")
// 			fmt.fprint(target, strings.to_string(scenarios))
// 			fmt.fprint(target, "}\n\n")
// 		}
// 	}

// 	fmt.println("Done!")

// }

// scan_dir :: proc(dirname: string) -> (fis: []os.File_Info, err: os.Error) {
// 	f: os.Handle

// 	f, err = os.open(dirname)
// 	defer os.close(f)
// 	if err != os.ERROR_NONE {
// 		return
// 	}

// 	fis, err = os.read_dir(f, -1) // -1 reads all file infos
// 	if err != os.ERROR_NONE {
// 		return
// 	}

// 	return
// }

// scan_all_packs :: proc(
// 	dirname: string,
// 	chars: ^strings.Builder,
// 	scenarios: ^strings.Builder,
// 	packs: ^strings.Builder,
// ) {
// 	cwd := os.get_current_directory()

// 	fmt.println("Scanning", cwd)

// 	fis, err := scan_dir(cwd)
// 	defer os.file_info_slice_delete(fis)
// 	if err != os.ERROR_NONE {
// 		fmt.println("Error scanning all packs in", dirname, err)
// 		return
// 	}

// 	for fi in fis {
// 		if fi.is_dir {
// 			scan_pack(fi.fullpath, chars, scenarios, packs)
// 		}
// 	}
// }


// scan_pack :: proc(
// 	dirname: string,
// 	chars: ^strings.Builder,
// 	scenarios: ^strings.Builder,
// 	packs: ^strings.Builder,
// ) {
// 	pack_path := filepath.join({dirname, "Summary.md"})
// 	defer delete(pack_path)

// 	if os.exists(pack_path) {
// 		fmt.println("Scanning pack", pack_path)
// 		pack, err := tekelili.parse_pack_from_filename(pack_path)
// 		if err == .None {
// 			fmt.sbprintln(packs, "  ", pack, ",")
// 		}
// 	}

// 	chars_path := filepath.join({dirname, "characters"})
// 	defer delete(chars_path)

// 	if os.exists(chars_path) {
// 		fmt.println("Scanning characters in", chars_path)
// 		fis, err := scan_dir(chars_path)
// 		defer os.file_info_slice_delete(fis)
// 		if err == os.ERROR_NONE {
// 			for fi in fis {
// 				fmt.println("parse", fi.name)
// 				character, err := tekelili.parse_character_from_filename(fi.fullpath)
// 				if err == .None {
// 					fmt.sbprintln(chars, "  ", character, ",")
// 				} else {
// 					fmt.println("### ERROR", err, fi.fullpath)
// 				}
// 			}
// 		}
// 	}

// 	scenarios_path := filepath.join({dirname, "scenarios"})
// 	defer delete(scenarios_path)
// 	if os.exists(scenarios_path) {
// 		fmt.println("Scanning scenarios in", scenarios_path)
// 		fis, err := scan_dir(scenarios_path)
// 		defer os.file_info_slice_delete(fis)
// 		if err == os.ERROR_NONE {
// 			for fi in fis {
// 				fmt.println("parse", fi.name)
// 				scenario, err := tekelili.parse_scenario_from_filename(fi.fullpath)
// 				if err == .None {
// 					fmt.sbprintln(scenarios, "  ", scenario, ",")
// 				} else {
// 					fmt.println("### ERROR", err, fi.fullpath)
// 				}
// 			}
// 		}
// 	}
// }
