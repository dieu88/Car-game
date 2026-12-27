extends RefCounted
## Découpage déterministe de la course en six zones visuelles.

enum Biome { CITY, LAKE, VILLAGE, INDUSTRY, DESERT, DEAD_FOREST }

const ZONE_LENGTH := 360.0
const BIOME_COUNT := 6


static func biome_at_travel(travel: float) -> int:
	var zone := int(floor(travel / ZONE_LENGTH))
	return posmod(zone, BIOME_COUNT)


static func zone_start_travel(travel: float) -> float:
	return floor(travel / ZONE_LENGTH) * ZONE_LENGTH


static func is_bridge_travel(travel: float) -> bool:
	if biome_at_travel(travel) != Biome.LAKE:
		return false
	var local := fposmod(travel, ZONE_LENGTH)
	return local >= 55.0 and local <= 305.0


static func biome_name(biome: int) -> String:
	match biome:
		Biome.CITY:
			return "MÉGAPOLE GRISE"
		Biome.LAKE:
			return "CANAL & PONT"
		Biome.VILLAGE:
			return "HABITAT PÉRIPHÉRIQUE"
		Biome.INDUSTRY:
			return "ZONE INDUSTRIELLE"
		Biome.DESERT:
			return "DÉSERT POUSSIÉREUX"
		Biome.DEAD_FOREST:
			return "FORÊT MORTE"
	return "SECTEUR INCONNU"


static func biome_color(biome: int) -> Color:
	match biome:
		Biome.CITY:
			return Color(0.38, 0.60, 0.62)
		Biome.LAKE:
			return Color(0.30, 0.45, 0.48)
		Biome.VILLAGE:
			return Color(0.65, 0.42, 0.28)
		Biome.INDUSTRY:
			return Color(0.72, 0.48, 0.22)
		Biome.DESERT:
			return Color(0.62, 0.50, 0.34)
		Biome.DEAD_FOREST:
			return Color(0.32, 0.52, 0.38)
	return Color.WHITE
