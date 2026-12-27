extends RefCounted

const LIMIT := 30


# One shared rule for the live counter and the local save boundary.
# Never truncate the edit buffer, including during IME composition.
static func inspect(raw: String) -> Dictionary:
	var source := raw.replace("　", " ").strip_edges()
	var normalized := ""
	var units := 0
	var invalid := false
	for i in source.length():
		var code := source.unicode_at(i)
		if code >= 0xff01 and code <= 0xff5e:
			code -= 0xfee0
		if (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122):
			units += 1
		elif is_han(code):
			units += 3
		else:
			invalid = true
		if not invalid and units <= LIMIT:
			normalized += String.chr(code)
	var valid := not invalid and units <= LIMIT
	return {"value": normalized if valid else "", "units": units, "invalid": invalid, "valid": valid}


static func is_han(code: int) -> bool:
	# Unified ideographs, including supplementary characters used in names.
	return code == 0x3007 or (code >= 0x3400 and code <= 0x4dbf) or (
			code >= 0x4e00 and code <= 0x9fff) or (
			code >= 0x20000 and code <= 0x2a6df) or (
			code >= 0x2a700 and code <= 0x2b739) or (
			code >= 0x2b740 and code <= 0x2b81d) or (
			code >= 0x2b820 and code <= 0x2cea1) or (
			code >= 0x2ceb0 and code <= 0x2ebe0) or (
			code >= 0x2ebf0 and code <= 0x2ee5d) or (
			code >= 0x30000 and code <= 0x3134a) or (
			code >= 0x31350 and code <= 0x323af)
