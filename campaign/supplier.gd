extends RefCounted

const COUNTRIES := {
	"yugoslavia":"Federal Republic of Yugoslavia",
	"bulgaria":"Republic of Bulgaria",
	"albania":"Republic of Albania",
	"greece":"Republic of Greece",
}

# Prices and times are first-playtest values, in gold and simulation seconds.
const OFFERS := {
	"spot": {"name":"Spot agreement", "fee":20, "price":210, "transit":18},
	"partner": {"name":"Supply partnership", "fee":100, "price":150, "transit":24},
}


var agreement := ""
var country := ""


func sign_offer(key: String, treasury, counterpart := "yugoslavia") -> bool:
	if agreement != "" or not OFFERS.has(key) or not COUNTRIES.has(counterpart):
		return false
	if not treasury.spend(OFFERS[key].fee):
		return false
	agreement = key
	country = counterpart
	return true
