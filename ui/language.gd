extends RefCounted

const SOURCE := "res://ui/strings.json"
static var _tables := {}
static var _patterns := {}
static var _installed := false

static func install() -> void:
	if _installed: return
	var messages: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOURCE))
	_installed = true
	var spec := RegEx.new()
	spec.compile("%(?:[0-9.]*[dif]|s|%)")
	for locale: String in ["tr","en"]:
		var index := 0 if locale == "tr" else 1
		var catalog := Translation.new()
		catalog.locale = locale
		var table := {}
		var patterns: Array = []
		for key: String in messages:
			var value: String = messages[key][index]
			table[key] = value
			catalog.add_message(key,value)
			if key == value: continue
			if not key.contains("%"): continue
			var pattern := "^"
			var offset := 0
			for token in spec.search_all(key):
				pattern += "\\Q"+key.substr(offset,token.get_start()-offset)+"\\E"
				pattern += "%" if token.get_string()=="%%" else ("([\\s\\S]+)" if token.get_string()=="%s" else "( *-?[0-9.]+)")
				offset = token.get_end()
			var re := RegEx.new()
			if re.compile(pattern+"\\Q"+key.substr(offset)+"\\E$")==OK:
				patterns.append([re,spec.sub(value.replace("%%","§"),"%s",true).replace("§","%"),key.left(key.find("%"))])
		_tables[locale] = table
		_patterns[locale] = patterns
		TranslationServer.add_translation(catalog)

static func t(s: String) -> String:
	if s.is_empty(): return s
	if not _installed: install()
	var locale := "tr" if TranslationServer.get_locale().begins_with("tr") else "en"
	var table: Dictionary = _tables[locale]
	if table.has(s): return table[s]
	if s.length() < 4: return s
	for pair: Array in _patterns[locale]:
		if not s.begins_with(pair[2]): continue
		var found: RegExMatch = pair[0].search(s)
		if found:
			var out: String = pair[1]
			for i in range(1,found.get_group_count()+1):
				var part := found.get_string(i)
				var at := out.find("%s")
				if at >= 0: out = out.left(at)+str(table.get(part,part))+out.substr(at+2)
			return out
	for separator in ["\n","    /    ","   /   ","  /  "," / ","  ·  ","    +    "]:
		if not s.contains(separator): continue
		var parts := s.split(separator)
		for i in parts.size():
			parts[i] = t(parts[i].strip_edges())
		return separator.join(parts)
	return s
