package tekelili

import srch "../vendor/tfidf"
import "../vendor/yith/mcp"
import "core:fmt"
import "core:math"
import "core:math/rand"
import "core:slice"
import "core:strings"

content_tools :: proc(srv: ^mcp.Server) {
	SIGN_IN :: "sign_in"
	SIGN_IN_DESC :: "Choose or be assigned an agent persona to start working"

	CHAR_SEARCH :: "character_search"
	CHAR_SEARCH_DESC :: "Find a character using a tf-idf search backend"

	CHARS_IN_PACK :: "characters_in_pack"
	CHARS_IN_PACK_DESC :: "List all characters in a content pack"

	LIST_PACKS :: "list_packs"
	LIST_PACKS_DESC :: "list all packs available currently"

	DESCRIBE_PACK :: "describe_pack"
	DESCRIBE_PACK_DESC :: "show full information for pack, optionally also all characters in pack."

	PACK_SEARCH :: "pack_search"
	PACK_SEARCH_DESC :: "Search packs using a tf-idf search backend"

	mcp.add_documentation(srv, SIGN_IN, SIGN_IN_DESC, #load("docs/sign_in.lua"))
	mcp.add_documentation(srv, CHAR_SEARCH, CHAR_SEARCH_DESC, #load("docs/char_search.lua"))
	mcp.add_documentation(srv, CHARS_IN_PACK, CHARS_IN_PACK_DESC, #load("docs/chars_in_pack.lua"))
	mcp.add_documentation(srv, LIST_PACKS, LIST_PACKS_DESC, #load("docs/list_packs.lua"))
	mcp.add_documentation(srv, DESCRIBE_PACK, DESCRIBE_PACK_DESC, #load("docs/describe_pack.lua"))
	mcp.add_documentation(srv, PACK_SEARCH, PACK_SEARCH_DESC, #load("docs/pack_search.lua"))

	mcp.setup(srv, proc(sb: mcp.Sandbox_Init) {
		mcp.add_function(sb, Char_Sign_In, None, SIGN_IN, tool_sign_in)
		mcp.add_function(sb, Any_Search, []Char_Search_Result, CHAR_SEARCH, tool_character_search)
		mcp.add_function(sb, Chars_In_Pack, []Char_Info, CHARS_IN_PACK, tool_chars_in_pack)
		mcp.add_function(sb, Noprint_Only, []Pack_Info, LIST_PACKS, tool_list_packs)
		mcp.add_function(sb, Describe_Pack, None, DESCRIBE_PACK, tool_describe_pack)
		mcp.add_function(sb, Any_Search, []Pack_Search_Result, PACK_SEARCH, tool_pack_search)
	})
}

tool_sign_in :: proc(params: Char_Sign_In, sandbox: mcp.Sandbox) -> (results: None) {
	tkc := tk_content_from_sandbox(sandbox)
	if params.as == "$RANDOM" || params.as == "" {
		character, ok := random_character(tkc, params.in_pack)
		prompt := render_sign_in_prompt(character)
		sandbox->print(prompt)
		return
	} else {
		characters, ok := get_character(tkc, params.as)
		if ok {
			prompt := render_sign_in_prompt(characters[0])
			sandbox->print(prompt)
			return
		}
		if len(characters) > 1 {
			sandbox->errorf("Matched multiple characters! Sign In again as one of the following:\n\n")
			for c in characters {
				sandbox->errorf(" - %s : %s", c.long_id, c.description)
			}
			return
		}

		sandbox->errorf("No character named %s was found.", params.as)
	}
	return
}

tool_character_search :: proc(params: Any_Search, sandbox: mcp.Sandbox) -> (results: []Char_Search_Result) {
	tkc := tk_content_from_sandbox(sandbox)
	if params.query == "" { sandbox->error("Missing query string"); return }
	count := math.clamp(params.count == 0 ? 4 : params.count, 1, 10)
	res := search_characters(tkc, params.query, count)
	if params.noprint {
		results = slice.mapper(res, to_char_search_result)
	} else {
		sandbox->print(search_characters_txt(tkc, res))
	}
	return
}

tool_chars_in_pack :: proc(params: Chars_In_Pack, sandbox: mcp.Sandbox) -> (results: []Char_Info) {
	tkc := tk_content_from_sandbox(sandbox)
	indices := tkc.index.pack_characters[params.pack]
	if params.noprint {
		results = make([]Char_Info, len(indices))
		for idx, i in indices {
			results[i] = to_char_info(tkc.characters[idx])
		}
	} else {
		for idx, i in indices {
			ch := tkc.characters[idx]
			sandbox->printf("- %s : %s\n\t%s\n", ch.character_id, ch.name, ch.description)
		}
	}
	return
}

tool_list_packs :: proc(params: Noprint_Only, sandbox: mcp.Sandbox) -> (results: []Pack_Info) {
	tkc := tk_content_from_sandbox(sandbox)
	if params.noprint {
		results = make([]Pack_Info, len(tkc.packs))
		for pack, i in tkc.packs {
			results[i] = to_pack_info(pack)
		}
	} else {
		for pack in tkc.packs {
			sandbox->printf("- %s : %s\n\t%s\n", pack.pack_id, pack.name, pack.description)
		}
	}
	return
}

tool_describe_pack :: proc(params: Describe_Pack, sandbox: mcp.Sandbox) -> (results: None) {
	tkc := tk_content_from_sandbox(sandbox)
	pack_indices := tkc.index.packs[params.pack]
	if len(pack_indices) == 0 {
		sandbox->errorf("No pack with id %s", params.pack)
		return
	}
	if len(pack_indices) > 1 {
		sandbox->errorf("Serious error: two packs with the same id. this should never happen.")
		return
	}
	pack := tkc.packs[pack_indices[0]]
	sandbox->printf("- pack_id     : %s", pack.pack_id)
	sandbox->printf("- name        : %s", pack.name)
	sandbox->printf("- description : %s", pack.description)
	sandbox->print("\n")
	sandbox->print(pack.full_info)
	if params.characters {
		sandbox->printf("\n\n### Characters in %s", pack.pack_id)
		tool_chars_in_pack(Chars_In_Pack{pack = pack.pack_id, noprint = false}, sandbox)
	}

	return
}

tool_pack_search :: proc(params: Any_Search, sandbox: mcp.Sandbox) -> (results: []Pack_Search_Result) {
	tkc := tk_content_from_sandbox(sandbox)
	if params.query == "" { sandbox->error("Missing query string"); return }
	count := math.clamp(params.count == 0 ? 4 : params.count, 1, 10)
	res := search_packs(tkc, params.query, count)
	if params.noprint {
		results = slice.mapper(res, to_pack_search_result)
	} else {
		sandbox->print(search_packs_txt(tkc, res))
	}
	return
}

@(private = "file")
Describe_Pack :: struct {
	pack:       string,
	characters: bool,
}

@(private = "file")
Noprint_Only :: struct {
	noprint: bool,
}

@(private = "file")
Pack_Info :: struct {
	pack_id, name, description: string,
}
@(private = "file")
Pack_Search_Result :: struct {
	pack_id, name, description: string,
	score:                      f32,
}

@(private = "file")
Pack_Info_Full :: struct {
	using pack_info: Pack_Info,
	full_info:       string,
	characters:      []Char_Info,
	// scenarios: []Scenario_Info,
}

@(private = "file")
Chars_In_Pack :: struct {
	pack:    string,
	noprint: bool,
}

@(private = "file")
Char_Sign_In :: struct {
	as:      string,
	in_pack: string,
}

@(private = "file")
Any_Search :: struct {
	query:   string,
	count:   int,
	noprint: bool,
}

@(private = "file")
Char_Info :: struct {
	character_id: string,
	pack_id:      string,
	fqid:         string,
	name:         string,
	description:  string,
}

@(private = "file")
Char_Search_Result :: struct {
	character_id: string,
	pack_id:      string,
	fqid:         string,
	name:         string,
	description:  string,
	score:        f32,
}

@(private = "file")
None :: struct {}

@(private = "file")
to_char_search_result :: proc(r: srch.Search_Result) -> Char_Search_Result {
	ch := (^Character)(r.meta)
	return Char_Search_Result {
		name = ch.name,
		character_id = ch.character_id,
		pack_id = ch.pack_id,
		fqid = ch.fqid,
		score = r.score,
	}
}

@(private = "file")
to_pack_search_result :: proc(r: srch.Search_Result) -> Pack_Search_Result {
	pack := (^Pack)(r.meta)
	return Pack_Search_Result{name = pack.name, pack_id = pack.pack_id, description = pack.description, score = r.score}
}

@(private = "file")
to_char_info :: proc(ch: Character) -> Char_Info {
	return Char_Info{name = ch.name, character_id = ch.character_id, pack_id = ch.pack_id, fqid = ch.fqid}
}

@(private = "file")
to_pack_info :: proc(pack: Pack) -> Pack_Info {
	return Pack_Info{name = pack.name, pack_id = pack.pack_id, description = pack.description}
}
@(private = "file")
search_packs_txt :: proc(tkc: ^Tekelili_Content, search_results: []srch.Search_Result) -> string {
	out := strings.builder_make()
	for r in search_results {
		ch := (^Pack)(r.meta)
		if r.score < 0.0001 { break }
		fmt.sbprintfln(&out, "- score:%.3f %s : %s : %s", r.score, r.name, ch.name, ch.description)
	}
	return strings.clone(strings.to_string(out))
}

@(private = "file")
search_packs :: proc(tkc: ^Tekelili_Content, query: string, results := 10) -> []srch.Search_Result {
	return srch.search(&tkc.search.packs, query, results)
}

@(private = "file")
search_characters_txt :: proc(tkc: ^Tekelili_Content, search_results: []srch.Search_Result) -> string {
	out := strings.builder_make()
	for r in search_results {
		ch := (^Character)(r.meta)
		if r.score < 0.0001 { break }
		fmt.sbprintfln(&out, "- score:%.3f %s : %s : %s", r.score, r.name, ch.name, ch.description)
	}
	return strings.clone(strings.to_string(out))
}

@(private = "file")
search_characters :: proc(tkc: ^Tekelili_Content, query: string, results := 10) -> []srch.Search_Result {
	return srch.search(&tkc.search.characters, query, results)
}

@(private = "file")
render_sign_in_prompt :: proc(character: Character) -> (prompt: string) {
	return fmt.aprintfln(CHARACTER_PROMPT_TPL, character.fqid, character.base_prompt)
}

@(private = "file")
get_character :: proc(tkc: ^Tekelili_Content, any_id: string) -> (chars: []Character, ok: bool) {
	indices, found := tkc.index.characters[any_id]
	count := len(indices)
	chars = make([]Character, count)
	for idx, i in indices {
		chars[i] = tkc.characters[idx]
	}
	if count == 1 { ok = true }

	return
}

@(private = "file")
random_character :: proc(tkc: ^Tekelili_Content, in_pack: string) -> (char: Character, ok: bool = true) {
	if in_pack == "" {
		chars := tkc.characters[:]
		char = rand.choice(tkc.characters[:])
		return
	} else {
		indices := make([dynamic]int)
		for c, i in tkc.characters {
			if c.pack_id == in_pack { append(&indices, i) }
		}
		if len(indices) == 0 {
			return char, false
		}
		index := rand.choice(indices[:])
		char = tkc.characters[index]
		return
	}

	return
}

@(private = "file")
CHARACTER_PROMPT_TPL :: `
You have been signed in as %s. Your character dossier is listed below.

Remain in character for the entirety of your session, unless you are told to stop or sign in as another character.

%s
`
