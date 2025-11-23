package tekelili

import srch "../vendor/tfidf"
import "../vendor/yith/mcp"
import "core:fmt"
import "core:math"
import "core:math/rand"
import "core:slice"
import "core:strings"

Char_Sign_In :: struct {
	as:      string,
	in_pack: string,
}
Char_Search :: struct {
	query:   string,
	count:   int,
	noprint: bool,
}
Char_Info :: struct {
	character_id, pack_id, fqid, name, description: string,
}
Char_Search_Result :: struct {
	using info: Char_Info,
	score:      f32,
}
None :: struct {}

content_tools :: proc(srv: ^mcp.Server) {
	SIGN_IN :: "sign_in"
	SIGN_IN_DESC :: "Choose or be assigned an agent persona to start working"

	CHAR_SEARCH :: "character_search"
	CHAR_SEARCH_DESC :: "Find a character using a generic tf-idf search"

	mcp.add_documentation(srv, SIGN_IN, SIGN_IN_DESC, #load("docs/sign_in.lua"))
	mcp.add_documentation(srv, CHAR_SEARCH, CHAR_SEARCH_DESC, #load("docs/char_search.lua"))

	mcp.setup(srv, proc(sb: mcp.Sandbox_Init) {
		mcp.add_function(sb, Char_Sign_In, None, SIGN_IN, tool_sign_in)
		mcp.add_function(sb, Char_Search, []Char_Search_Result, CHAR_SEARCH, tool_character_search)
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

tool_character_search :: proc(params: Char_Search, sandbox: mcp.Sandbox) -> (results: []Char_Search_Result) {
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

search_characters_txt :: proc(tkc: ^Tekelili_Content, search_results: []srch.Search_Result) -> string {
	out := strings.builder_make()
	for r in search_results {
		ch := (^Character)(r.meta)
		if r.score < 0.0001 { break }
		fmt.sbprintfln(&out, "- score:%.3f %s : %s : %s", r.score, r.name, ch.name, ch.description)
	}
	return strings.clone(strings.to_string(out))
}

search_characters :: proc(tkc: ^Tekelili_Content, query: string, results := 10) -> []srch.Search_Result {
	return srch.search(&tkc.search.characters, query, results)
}

render_sign_in_prompt :: proc(character: Character) -> (prompt: string) {
	return fmt.aprintfln(CHARACTER_PROMPT_TPL, character.fqid, character.base_prompt)
}

get_character :: proc(tkc: ^Tekelili_Content, name_or_id: string) -> (chars: []Character, ok: bool) {
	indices, found := tkc.index.characters[name_or_id]
	count := len(indices)
	chars = make([]Character, count)
	for idx, i in indices {
		chars[i] = tkc.characters[idx]
	}
	if count == 1 { ok = true }
	ﷲ := "lol"
	fmt.eprintln(ﷲ)
	return
}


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

CHARACTER_PROMPT_TPL :: `
You have been signed in as %s. Your character dossier is listed below.

Remain in character for the entirety of your session, unless you are told to stop or sign in as another character.

%s
`
