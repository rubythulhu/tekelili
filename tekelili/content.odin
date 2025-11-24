package tekelili

import srch "../vendor/tfidf"
import "core:fmt"
import "core:os"
import "core:slice"
import "core:strconv"
import "core:strings"

Any_Content :: union {
	Character,
	Scenario,
	Pack,
}

Tekelili_Content :: struct {
	characters: [dynamic]Character,
	scenarios:  [dynamic]Scenario,
	packs:      [dynamic]Pack,
	// fast search indices
	index:      struct {
		// all:            map[string][dynamic]All_Index_Value,
		characters:      map[string][dynamic]int,
		scenarios:       map[string][dynamic]int,
		packs:           map[string][dynamic]int,
		pack_characters: map[string][dynamic]int,
		pack_scenarios:  map[string][dynamic]int,
	},
	// also-fast tfidf
	search:     struct {
		characters: srch.Tfidf,
		scenarios:  srch.Tfidf,
		packs:      srch.Tfidf,
		combined:   srch.Tfidf,
	},
}
destroy_tekelili_content :: proc(tkc: ^Tekelili_Content) {
	for &c in tkc.characters { destroy_character(&c) }
	delete(tkc.characters)
	for &s in tkc.scenarios { destroy_scenario(&s) }
	delete(tkc.scenarios)
	for &p in tkc.packs { destroy_pack(&p) }
	delete(tkc.packs)

	for k, v in tkc.index.characters { delete(k); delete(v) }
	delete(tkc.index.characters)
	for k, v in tkc.index.scenarios { delete(k); delete(v) }
	delete(tkc.index.scenarios)
	for k, v in tkc.index.packs { delete(k); delete(v) }
	delete(tkc.index.packs)
	for k, v in tkc.index.pack_characters { delete(k); delete(v) }
	delete(tkc.index.pack_characters)
	for k, v in tkc.index.pack_scenarios { delete(k); delete(v) }
	delete(tkc.index.pack_scenarios)

	srch.destroy(&tkc.search.characters)
	srch.destroy(&tkc.search.scenarios)
	srch.destroy(&tkc.search.packs)
	srch.destroy(&tkc.search.combined)
}

Content_Parse_State :: enum {
	BeforeFrontMatter,
	InFrontMatter,
	AfterFrontMatter,
}

Content_Error :: enum {
	None,
	Missing_Frontmatter_Block,
	Missing_Frontmatter_Fields,
	Missing_Markdown_Content,
	Filesystem_Error,
}

parse_content_markdown_from_filename :: proc(
	$T: typeid,
	filename: string,
	parser: proc(content: string) -> (T, Content_Error),
) -> (
	item: T,
	err: Content_Error,
) {
	content, ok := os.read_entire_file_from_filename(filename)
	defer delete(content)
	if !ok {
		err = .Filesystem_Error
		return
	}
	item, err = parser(string(content))
	return
}

parse_content_markdown :: proc(
	$T: typeid,
	content: string,
	assign_field: proc(item: ^T, key, val: string),
) -> (
	item: T,
	err: Content_Error,
) {
	lines := strings.split_lines(content)
	defer delete(lines)

	markdown_part := strings.builder_make_len_cap(0, 10240)
	defer strings.builder_destroy(&markdown_part)
	state: Content_Parse_State

	for line in lines {
		switch {
		case line == "---" && state == .BeforeFrontMatter: state = .InFrontMatter
		case line == "---" && state == .InFrontMatter: state = .AfterFrontMatter
		case state == .InFrontMatter:
			parts := strings.split_n(line, ":", 2)
			defer delete(parts)
			if len(parts) == 2 {
				key, val := strings.trim_space(parts[0]), strings.trim_space(parts[1])
				assign_field(&item, key, val)
			}
		case state == .AfterFrontMatter: fmt.sbprintln(&markdown_part, line)
		case state == .BeforeFrontMatter:
			err = .Missing_Frontmatter_Block
			return
		}
	}

	markdown_string := strings.to_string(markdown_part)
	markdown_trimmed := strings.trim_space(markdown_string)
	markdown_cleaned := strings.join({markdown_trimmed, "\n"}, "")
	defer delete(markdown_cleaned)
	assign_field(&item, "markdown", markdown_cleaned)

	return
}

// #### CHARACTER DOSSIERS ####

Character :: struct {
	name:         string,
	short_name:   string,
	description:  string,
	character_id: string,
	pack_id:      string,
	fqid:         string,
	long_id:      string,
	base_prompt:  string,
}

_character_fields :: proc(item: ^Character, key, val: string) {
	switch key {
	case "markdown": item.base_prompt = strings.clone(val)
	case "name": item.name = strings.clone(val)
	case "short_name": item.short_name = strings.clone(val)
	case "character_id": item.character_id = strings.clone(val)
	case "pack_id": item.pack_id = strings.clone(val)
	case "description": item.description = strings.clone(val)
	}
}

parse_character :: proc(content: string) -> (character: Character, err: Content_Error) {
	character, err = parse_content_markdown(Character, content, _character_fields)

	if err != .None do return
	else if character.base_prompt == "" do err = .Missing_Markdown_Content
	else if character.name == "" do err = .Missing_Frontmatter_Fields
	else if character.character_id == "" do err = .Missing_Frontmatter_Fields
	else if character.pack_id == "" do err = .Missing_Frontmatter_Fields
	else if character.description == "" do err = .Missing_Frontmatter_Fields

	if character.short_name == "" && character.name != "" {
		character.short_name = strings.clone(character.name)
	}

	character.fqid = strings.join({character.pack_id, "character", character.character_id}, "/")
	character.long_id = strings.join({character.pack_id, character.character_id}, "/")

	return
}

parse_character_from_filename :: proc(filename: string) -> (character: Character, err: Content_Error) {
	character, err = parse_content_markdown_from_filename(Character, filename, parse_character)
	return
}

destroy_character :: proc(character: ^Character) {
	delete(character.name)
	delete(character.short_name)
	delete(character.description)
	delete(character.character_id)
	delete(character.pack_id)
	delete(character.fqid)
	delete(character.long_id)
	delete(character.base_prompt)
}

// #### SCENARIOS ####

Scenario :: struct {
	character_min: int,
	character_max: int,
	name:          string,
	scenario_id:   string,
	description:   string,
	pack_id:       string,
	fqid:          string,
	long_id:       string,
	base_prompt:   string,
}

_scenario_fields :: proc(item: ^Scenario, key, val: string) {
	switch key {
	case "markdown": item.base_prompt = strings.clone(val)
	case "name": item.name = strings.clone(val)
	case "description": item.description = strings.clone(val)
	case "scenario_id": item.scenario_id = strings.clone(val)
	case "pack_id": item.pack_id = strings.clone(val)
	case "character_count": if strings.contains(val, "-") {
				valparts := strings.split_n(val, "-", 2)
				defer delete(valparts)
				n1, ok1 := strconv.parse_int(valparts[0])
				n2, ok2 := strconv.parse_int(valparts[1])
				if ok1 && ok2 {
					item.character_min = n1
					item.character_max = n2
				}
			} else {
				n, ok := strconv.parse_int(val)
				if ok {
					item.character_min = n
					item.character_max = n
				}
			}
	}
}

parse_scenario :: proc(content: string) -> (scenario: Scenario, err: Content_Error) {
	scenario, err = parse_content_markdown(Scenario, content, _scenario_fields)

	if err != .None do return
	else if scenario.base_prompt == "" do err = .Missing_Markdown_Content
	else if scenario.name == "" do err = .Missing_Frontmatter_Fields
	else if scenario.scenario_id == "" do err = .Missing_Frontmatter_Fields
	else if scenario.pack_id == "" do err = .Missing_Frontmatter_Fields
	else if scenario.character_max == 0 || scenario.character_min == 0 do err = .Missing_Frontmatter_Fields

	scenario.fqid = strings.join({scenario.pack_id, "scenario", scenario.scenario_id}, "/")
	scenario.long_id = strings.join({scenario.pack_id, scenario.scenario_id}, "/")
	return
}

parse_scenario_from_filename :: proc(filename: string) -> (scenario: Scenario, err: Content_Error) {
	scenario, err = parse_content_markdown_from_filename(Scenario, filename, parse_scenario)
	return
}

destroy_scenario :: proc(scenario: ^Scenario) {
	delete(scenario.name)
	delete(scenario.description)
	delete(scenario.scenario_id)
	delete(scenario.pack_id)
	delete(scenario.fqid)
	delete(scenario.long_id)
	delete(scenario.base_prompt)
}

// #### PACKS ####

// honestly the pack structure itself is kind of silly and all it provides is name/desc
// which are also kind of silly except for user-facing stuff. dunno if this is needed.
Pack :: struct {
	name:        string,
	pack_id:     string,
	description: string,
	full_info:   string,
}

_pack_fields :: proc(pack: ^Pack, key, val: string) {
	switch key {
	case "markdown": pack.full_info = strings.clone(val)
	case "description": pack.description = strings.clone(val)
	case "pack_id": pack.pack_id = strings.clone(val)
	case "name": pack.name = strings.clone(val)
	}
}

parse_pack :: proc(content: string) -> (pack: Pack, err: Content_Error) {
	pack, err = parse_content_markdown(Pack, content, _pack_fields)

	if err != .None do return
	else if pack.description == "" do err = .Missing_Markdown_Content
	else if pack.name == "" do err = .Missing_Frontmatter_Fields
	else if pack.pack_id == "" do err = .Missing_Frontmatter_Fields

	return
}

parse_pack_from_filename :: proc(filename: string) -> (pack: Pack, err: Content_Error) {
	pack, err = parse_content_markdown_from_filename(Pack, filename, parse_pack)
	return
}

destroy_pack :: proc(pack: ^Pack) {
	delete(pack.name)
	delete(pack.pack_id)
	delete(pack.description)
	delete(pack.full_info)
}

@(private = "file")
add_to_index :: proc(m: ^map[$Key][dynamic]$Item, key: Key, item: Item) {
	ary, ok := &m[key]
	if !ok {
		m[strings.clone(key)] = make([dynamic]Item)
		ary = &m[key]
	}
	append(ary, item)
}

index_content :: proc(tkc: ^Tekelili_Content) {
	srch.init_tfidf(&tkc.search.combined)
	srch.init_tfidf(&tkc.search.packs)
	srch.init_tfidf(&tkc.search.characters)
	srch.init_tfidf(&tkc.search.scenarios)

	for &p, i in tkc.packs {
		add_to_index(&tkc.index.packs, p.pack_id, i)
		// ac: Any_Content = p
		srch.add_document(&tkc.search.packs, i, p.pack_id, p.description, rawptr(&p))
		// srch.add_document(&tkc.search.combined, i, p.pack_id, p.description, rawptr(&ac))
	}

	for &c, i in tkc.characters {
		// ac: Any_Content = c
		add_to_index(&tkc.index.characters, c.character_id, i)
		add_to_index(&tkc.index.characters, c.fqid, i)
		add_to_index(&tkc.index.characters, c.long_id, i)
		add_to_index(&tkc.index.pack_characters, c.pack_id, i)
		srch.add_document(&tkc.search.characters, i, c.long_id, c.base_prompt, rawptr(&c))
		// srch.add_document(&tkc.search.combined, i, c.fqid, c.base_prompt, rawptr(&ac))
	}

	for &s, i in tkc.scenarios {
		// ac: Any_Content = s
		add_to_index(&tkc.index.scenarios, s.scenario_id, i)
		add_to_index(&tkc.index.scenarios, s.fqid, i)
		add_to_index(&tkc.index.scenarios, s.long_id, i)
		add_to_index(&tkc.index.pack_scenarios, s.pack_id, i)
		srch.add_document(&tkc.search.scenarios, i, s.long_id, s.base_prompt, rawptr(&s))
		// srch.add_document(&tkc.search.combined, i, s.fqid, s.base_prompt, rawptr(&ac))
	}

	srch.build_index(&tkc.search.packs)
	srch.build_index(&tkc.search.characters)
	srch.build_index(&tkc.search.scenarios)
	// srch.build_index(&tkc.search.combined)

	// fmt.eprintfln(
	// 	"Characters: %d docs, %d words",
	// 	len(&tkc.search.characters.docs),
	// 	len(&tkc.search.characters.vocab.words),
	// )
	// fmt.eprintfln(
	// 	"Combined: %d docs, %d words",
	// 	len(&tkc.search.characters.docs),
	// 	len(&tkc.search.characters.vocab.words),
	// )
}
