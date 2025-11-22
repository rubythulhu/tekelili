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
	results: int,
	noprint: bool,
}
// Char_Search_Out :: struct {
// 	characters: []srch.Search_Result,
// }
None :: struct {}

character_tools :: proc(sandbox: mcp.Sandbox_Init) {
}

tool_sign_in :: proc(params: Char_Sign_In, sandbox: mcp.Sandbox) -> (results: None) {
	tkc := tk_content_from_sandbox(sandbox)
	if params.as == "$RANDOM" {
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

tool_character_search :: proc(params: Char_Search, sandbox: mcp.Sandbox) -> (results: []srch.Search_Result) {
	tkc := tk_content_from_sandbox(sandbox)
	if params.query == "" { sandbox->error("Missing query string"); return }
	count := math.clamp(params.results, 1, 10)
	res := search_characters(tkc, params.query, count)
	if !params.noprint { sandbox->print(search_characters_txt(tkc, res)) }
	results = res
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
	return fmt.aprintfln(PROMPT_TPL, character.fqid, character.base_prompt)
}

get_character :: proc(tkc: ^Tekelili_Content, name_or_id: string) -> (chars: []Character, ok: bool) {
	indices, found := tkc.index.characters[name_or_id]
	count := len(indices)
	chars = make([]Character, count)
	for idx in indices {
		chars[idx] = tkc.characters[idx]
	}
	if count != 1 { ok = false }
	return
}

random_character :: proc(tkc: ^Tekelili_Content, in_pack: string) -> (char: Character, ok: bool = true) {
	if in_pack == "" {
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
PROMPT_TPL :: `
You have been signed in as %s. Your character dossier is listed below.

Remain in character for the entirety of your session, unless you are told to stop or sign in as another character.

%s
`
