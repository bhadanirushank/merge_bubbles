class_name BrandConfig
extends RefCounted

## Single source of truth for Word Ark product identity, player ID prefix,
## and release-gate external URLs / metadata constants.

const GAME_NAME := "Word Ark"
const STORE_NAME := "Word Ark: Animal Rescue"
const TAGLINE := "Group words. Free baby animals. Sail your Ark."
const PLAYER_ID_PREFIX := "WA-"
const DEFAULT_PLAYER_NUMBER := "10042"
const BUNDLE_ID := "com.wordark.animalrescue"

# Populated by JJ prior to App Store submission; checked by verify.sh RELEASE=1 gate.
const TODO_FROM_JJ_PRIVACY_URL := ""
const TODO_FROM_JJ_TERMS_URL := ""
const TODO_FROM_JJ_SUPPORT_URL := ""
const TODO_FROM_JJ_SUPPORT_EMAIL := ""
const TODO_FROM_JJ_TRADEMARK_CHECKED := false


static func format_player_id(numeric_id: String = DEFAULT_PLAYER_NUMBER) -> String:
	var digits := ""
	for i in numeric_id.length():
		var ch := numeric_id.unicode_at(i)
		if ch >= 48 and ch <= 57:
			digits += char(ch)
	if digits == "":
		digits = DEFAULT_PLAYER_NUMBER
	return PLAYER_ID_PREFIX + digits


static func is_url_configured(url: String) -> bool:
	return url.begins_with("https://") or url.begins_with("http://")
