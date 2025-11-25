package tekelili

import mustache "../vendor/odin-mustache"
import srch "../vendor/tfidf"
import "../vendor/yith/mcp"
import "core:fmt"
import "core:math"
import "core:math/rand"
import "core:slice"
import "core:strings"
import "core:text/regex"

content_tools :: proc(srv: ^mcp.Server) {
	SIGN_IN :: "sign_in"
	SIGN_IN_SIG :: `sign_in({as="char-id or $RANDOM", in_pack="pack"})`
	SIGN_IN_DESC :: "Choose or be assigned an agent persona to start working"

	START :: "start_scenario"
	START_SIG :: `start_scenario({scenario="scenario-id or $RANDOM", character_ids={"c1", "c2", "c3", ...}})`
	START_DESC :: "Play a scenario. choose up to 6 characters if you don't supply enough the rest will be chosen randomly, if you supply too many later ones will be used"

	CH_SEARCH :: "character_search"
	CH_SEARCH_SIG :: `character_search({query="name", count=3, noprint=false})`
	CH_SEARCH_DESC :: "Find a character using a tf-idf search backend. Prints by default. Use noprint to process structured results."

	SC_SEARCH :: "scenario_search"
	SC_SEARCH_SIG :: `scenario_search({query="name", count=3, noprint=false})`
	SC_SEARCH_DESC :: "Find a character using a tf-idf search backend. Prints by default. Use noprint to process structured results."

	P_SEARCH :: "pack_search"
	P_SEARCH_SIG :: `pack_search({query="name", count=3, noprint=false})`
	P_SEARCH_DESC :: "Search packs using a tf-idf search backend. Prints by default. Use noprint to process structured results."

	CH_I_P :: "characters_in_pack"
	CH_I_P_SIG :: `characters_in_pack({pack="pack-id", noprint=false})`
	CH_I_P_DESC :: "List all characters in a content pack. Prints by default. Use noprint to process structured results."

	SC_I_P :: "scenarios_in_pack"
	SC_I_P_SIG :: `scenarios_in_pack({pack="pack-id", noprint=false})`
	SC_I_P_DESC :: "List all scenarios in a content pack. Prints by default. Use noprint to process structured results."

	LIST_P :: "list_packs"
	LIST_P_SIG :: "list_packs({noprint=false})"
	LIST_P_DESC :: "list all packs available currently"

	DESC_P :: "describe_pack"
	DESC_P_SIG :: `describe_pack({pack="pack-id", characters=true, scenarios=true})`
	DESC_P_DESC :: "show full information for pack, optionally also all characters in pack."

	mcp.add_documentation(srv, SIGN_IN, SIGN_IN_SIG, SIGN_IN_DESC, #load("docs/sign_in.lua"))
	mcp.add_documentation(srv, START, START_SIG, START_DESC, #load("docs/start_scenario.lua"))
	mcp.add_documentation(srv, CH_SEARCH, CH_SEARCH_SIG, CH_SEARCH_DESC, #load("docs/char_search.lua"))
	mcp.add_documentation(srv, SC_SEARCH, SC_SEARCH_SIG, SC_SEARCH_DESC, #load("docs/scenario_search.lua"))
	mcp.add_documentation(srv, P_SEARCH, P_SEARCH_SIG, P_SEARCH_DESC, #load("docs/pack_search.lua"))
	mcp.add_documentation(srv, CH_I_P, CH_I_P_SIG, CH_I_P_DESC, #load("docs/chars_in_pack.lua"))
	mcp.add_documentation(srv, SC_I_P, SC_I_P_SIG, SC_I_P_DESC, #load("docs/scenarios_in_pack.lua"))
	mcp.add_documentation(srv, LIST_P, LIST_P_SIG, LIST_P_DESC, #load("docs/list_packs.lua"))
	mcp.add_documentation(srv, DESC_P, DESC_P_SIG, DESC_P_DESC, #load("docs/describe_pack.lua"))

	mcp.setup(srv, proc(sb: mcp.Sandbox_Init) {
		mcp.add_function(sb, Char_Sign_In, None, SIGN_IN, tool_sign_in)
		mcp.add_function(sb, Start_Scenario, None, START, tool_start_scenario)
		mcp.add_function(sb, Any_Search, []Char_Search_Result, CH_SEARCH, tool_character_search)
		mcp.add_function(sb, Any_Search, []Scenario_Search_Result, SC_SEARCH, tool_scenario_search)
		mcp.add_function(sb, Any_Search, []Pack_Search_Result, P_SEARCH, tool_pack_search)
		mcp.add_function(sb, Chars_In_Pack, []Char_Info, CH_I_P, tool_chars_in_pack)
		mcp.add_function(sb, Scenarios_In_Pack, []Scenario_Info, SC_I_P, tool_scenarios_in_pack)
		mcp.add_function(sb, Noprint_Only, []Pack_Info, LIST_P, tool_list_packs)
		mcp.add_function(sb, Describe_Pack, None, DESC_P, tool_describe_pack)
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

tool_start_scenario :: proc(params: Start_Scenario, sandbox: mcp.Sandbox) -> (results: None) {
	tkc := tk_content_from_sandbox(sandbox)
	the_cast: Scenario_Cast
	scenario: Scenario

	if params.scenario == "$RANDOM" || params.scenario == "" {
		scn, ok := random_scenario(tkc)
		if !ok { sandbox->errorf("couldnt load a random scenario. pick one instead"); return }
		scenario = scn
	} else {
		scns, ok := get_scenario(tkc, params.scenario)
		if ok {
			scenario = scns[0]
		} else {
			if len(scns) > 1 {
				sandbox->errorf("Matched multiple scenarios! Try again as one of the following:\n\n")
				for s in scns { sandbox->errorf(" - %s : %s", s.fqid, s.description) }
				return
			}

			sandbox->errorf("No scenario named %s was found.", params.scenario)
			for s in tkc.scenarios { sandbox->print(s.scenario_id) }
			return
		}
	}

	min := scenario.character_min
	max := scenario.character_max
	the_cast.cast_count = min == max ? min : min + rand.int_max(max - min)
	dynchars := make([dynamic]Character)
	for cid in params.character_ids {
		if len(dynchars) >= the_cast.cast_count { break }
		characters, ok := get_character(tkc, cid)
		if ok {
			append(&dynchars, characters[0])
		} else if len(characters) > 1 {
			ch := rand.choice(characters)
			append(&dynchars, ch)
		} else {
			sandbox->printf("could not find a character with id %s. a random character will be chosen instead", cid)
		}
	}

	for len(dynchars) < the_cast.cast_count {
		ch, ok := random_character(tkc)
		if !ok { sandbox->error("couldnt get a random char. this should not happen."); return }
		append(&dynchars, ch)
	}

	l := len(dynchars)
	the_cast.characters = dynchars[:]
	the_cast.character1 = dynchars[0]
	if l > 1 { the_cast.character2 = dynchars[1] }
	if l > 2 { the_cast.character3 = dynchars[2] }
	if l > 3 { the_cast.character4 = dynchars[3] }
	if l > 4 { the_cast.character5 = dynchars[4] }
	if l > 5 { the_cast.character6 = dynchars[5] }

	output, ok := render_scenario(scenario, the_cast)
	if !ok { sandbox->errorf("couldn't render scenario :("); return }
	sandbox->print(output)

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

tool_scenario_search :: proc(params: Any_Search, sandbox: mcp.Sandbox) -> (results: []Scenario_Search_Result) {
	tkc := tk_content_from_sandbox(sandbox)
	if params.query == "" { sandbox->error("Missing query string"); return }
	count := math.clamp(params.count == 0 ? 4 : params.count, 1, 10)
	res := search_scenarios(tkc, params.query, count)
	if params.noprint {
		results = slice.mapper(res, to_scenario_search_result)
	} else {
		sandbox->print(search_scenarios_txt(tkc, res))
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

tool_scenarios_in_pack :: proc(params: Scenarios_In_Pack, sandbox: mcp.Sandbox) -> (results: []Scenario_Info) {
	tkc := tk_content_from_sandbox(sandbox)
	indices := tkc.index.pack_scenarios[params.pack]
	if params.noprint {
		results = make([]Scenario_Info, len(indices))
		for idx, i in indices {
			results[i] = to_scenario_info(tkc.scenarios[idx])
		}
	} else {
		for idx, i in indices {
			sc := tkc.scenarios[idx]
			max := sc.character_max
			min := sc.character_min
			charcount: string
			if max == min {
				charcount = fmt.aprintf("Character Count: %i", max)
			} else {
				charcount = fmt.aprintf("Character Count: %i-%i", min, max)
			}
			sandbox->printf("- %s : %s (%s)\n\t%s\n", sc.scenario_id, sc.name, charcount, sc.description)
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
	if params.scenarios {
		sandbox->printf("\n\n### Scenarios in %s", pack.pack_id)
		tool_scenarios_in_pack(Scenarios_In_Pack{pack = pack.pack_id, noprint = false}, sandbox)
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
	scenarios:  bool,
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
Chars_In_Pack :: struct {
	pack:    string,
	noprint: bool,
}

@(private = "file")
Scenarios_In_Pack :: struct {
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
Scenario_Info :: struct {
	scenario_id:   string,
	pack_id:       string,
	fqid:          string,
	name:          string,
	description:   string,
	character_min: int,
	character_max: int,
}

@(private = "file")
Char_Search_Result :: struct {
	character_id: string,
	pack_id:      string,
	fqid:         string,
	name:         string,
	score:        f32,
}

@(private = "file")
Scenario_Search_Result :: struct {
	scenario_id: string,
	pack_id:     string,
	fqid:        string,
	name:        string,
	score:       f32,
}

@(private = "file")
None :: struct {}

@(private = "file")
Start_Scenario :: struct {
	scenario:      string,
	character_ids: []string,
}

@(private = "file")
Scenario_Cast :: struct {
	characters: []Character,
	character1: Character,
	character2: Character,
	character3: Character,
	character4: Character,
	character5: Character,
	character6: Character,
	cast_count: int,
}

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
to_scenario_search_result :: proc(r: srch.Search_Result) -> Scenario_Search_Result {
	s := (^Scenario)(r.meta)
	return Scenario_Search_Result {
		name = s.name,
		scenario_id = s.scenario_id,
		pack_id = s.pack_id,
		fqid = s.fqid,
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
to_scenario_info :: proc(s: Scenario) -> Scenario_Info {
	return Scenario_Info {
		name = s.name,
		scenario_id = s.scenario_id,
		pack_id = s.pack_id,
		fqid = s.fqid,
		character_min = s.character_min,
		character_max = s.character_max,
	}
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
search_scenarios_txt :: proc(tkc: ^Tekelili_Content, search_results: []srch.Search_Result) -> string {
	out := strings.builder_make()
	for r in search_results {
		ch := (^Scenario)(r.meta)
		if r.score < 0.0001 { break }
		fmt.sbprintfln(&out, "- score:%.3f %s : %s : %s", r.score, r.name, ch.name, ch.description)
	}
	return strings.clone(strings.to_string(out))
}

@(private = "file")
search_scenarios :: proc(tkc: ^Tekelili_Content, query: string, results := 10) -> []srch.Search_Result {
	return srch.search(&tkc.search.scenarios, query, results)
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
random_character :: proc(tkc: ^Tekelili_Content, in_pack: string = "") -> (char: Character, ok: bool = true) {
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

// @(private = "file")
// random_characters :: proc(tkc: ^Tekelili_Content, min, max: int, in_pack: string) -> (chars: []Character, ok: bool) {
// 	ct: int
// 	if min == max { ct = min } else {
// 		ct = min + rand.int_max(max - min)
// 	}
// 	chars = make([]Character, ct)
// 	picked: int = 0
// 	tries: int = 0
// 	// probably more than enough that if we dont have ct chars in maxtries lookups we can fail
// 	// should only happen when only a small number of chars is available or in the filtered pack
// 	maxtries: int = 3 + ct * 2
// 	outer: for {
// 		if picked >= ct { break }
// 		ch, rok := random_character(tkc, in_pack)
// 		if !rok { ok = false; return }
// 		// _, found := slice.linear_search(chars, ch)
// 		// if found { continue outer }
// 		for c in chars { if c.fqid == ch.fqid { continue outer } }
// 		chars[picked] = ch
// 		picked += 1
// 		tries += 1
// 		if tries > maxtries { ok = false; return }
// 	}
// 	return
// }

@(private = "file")
get_scenario :: proc(tkc: ^Tekelili_Content, any_id: string) -> (scns: []Scenario, ok: bool) {
	indices, found := tkc.index.scenarios[any_id]
	count := len(indices)
	scns = make([]Scenario, count)
	for idx, i in indices {
		scns[i] = tkc.scenarios[idx]
	}
	if count == 1 { ok = true }

	return
}

@(private = "file")
random_scenario :: proc(tkc: ^Tekelili_Content, in_pack: string = "") -> (scenario: Scenario, ok: bool = true) {
	if in_pack == "" {
		scenario = rand.choice(tkc.scenarios[:])
		return
	} else {
		indices := make([dynamic]int)
		for c, i in tkc.scenarios {
			if c.pack_id == in_pack { append(&indices, i) }
		}
		if len(indices) == 0 {
			return scenario, false
		}
		index := rand.choice(indices[:])
		scenario = tkc.scenarios[index]
		return
	}

	return
}

@(private = "file")
render_scenario :: proc(scenario: Scenario, the_cast: Scenario_Cast) -> (output: string, ok: bool) {
	rendered, err := mustache.render(scenario.base_prompt, the_cast)
	if err != nil {
		fmt.eprintfln("mustache error: %w", err)
		ok = false
		return
	}

	out := strings.builder_make()
	defer strings.builder_destroy(&out)
	fmt.sbprintfln(&out, "######## SCENARIO MODE")
	L1 :: "You will be playing the following scenario. Full Character prompts will be shown first, then the scenario prompt will follow.\n"
	L2 :: "During this session you will continue to work as a helpful assistant, doing whatever the user asks, but you will do so while roleplaying the characters in this scenario.\n"
	fmt.sbprintfln(&out, L1)
	fmt.sbprintfln(&out, L2)

	for ch, i in the_cast.characters {
		fmt.sbprintfln(&out, "######## CHARACTER #%i:", i + 1)
		fmt.sbprint(&out, ch.base_prompt)
	}
	fmt.sbprint(&out, "######## THE SCENARIO YOU WILL BE PLAYING: ")
	fmt.sbprint(&out, rendered)

	output = strings.clone(strings.to_string(out))
	ok = true
	return
}


@(private = "file")
CHARACTER_PROMPT_TPL :: `
You have been signed in as %s. Your character dossier is listed below.

Remain in character for the entirety of your session, unless you are told to stop or sign in as another character.

%s
`
