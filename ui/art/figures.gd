extends RefCounted
## The people of the hall: one pixel-art figure for each class, and a few
## townsfolk who bring in quest slips. Each figure is drawn as rows of letters,
## one letter per pixel, and coloured from a palette at start-up.
##
## A person's skin and hair come from their id, so the same adventurer always
## looks the same. Hurt adventurers wear a plaster and a bandaged arm; badly
## hurt ones a head bandage and a sling. A known condition can choose its own
## look instead (Conditions.LOOKS): a bandaged arm, a head bandage, a crutch,
## an eyepatch, or a pinned-up sleeve.
##
## Letters used in the rows:
##   s S  skin and its shade     e  eyes        m  mouth
##   h H  hair and its shade     c C k  clothing: main, shade, light
##   a A  accent and its shade   b B  leather, dark leather
##   p P  trousers               f F  boots
##   g G l  steel: main, shade, light            y  gold
##   w W  wood                   z Z  magic glow    r R  white cloth
##   u U  fur

const Pixel := preload("res://ui/art/pixel.gd")
const P := preload("res://ui/art/palette.gd")

## The rows are 18 wide and 28 tall. Images get a pixel of room on every side
## for the outline.
const GRID_WIDTH := 18
const GRID_HEIGHT := 28
const WIDTH := GRID_WIDTH + 2
const HEIGHT := GRID_HEIGHT + 2

const GRIDS := {
	"Fighter": [
		"..................",
		"..................",
		"..................",
		"......gggggg......",
		".....gllggggG.....",
		"....glgggggggG....",
		"....gggggggggG....",
		"...GGGGGGGGGGGG...",
		"....hssssssssh....",
		"....hsessssesh....",
		"....hsssssssSh....",
		".....sssmmssS.....",
		"......ssssSS......",
		"...ggggaSSagggg...",
		"...lgGaaaaaagggggg",
		"...lgGaaaaaagaaaag",
		"...lgGaaaaaagayyag",
		"..ylgGaaaaaagayyag",
		"..BssbbbyybbgaaaaG",
		".yyy.gaaaaaaggaag.",
		".gl..gaaAAaag.gg..",
		".gl..ppaaaapp.....",
		".gl..ppP..pPp.....",
		".gl..ppP..pPp.....",
		"..g..ppP..pPp.....",
		".....ffF..fFf.....",
		"....fffF..fFff....",
		"....FFFF..FFFF....",
	],
	"Cleric": [
		"..................",
		"..................",
		"..................",
		"......kkkkkk......",
		".....kkcccccC.....",
		"....kkcccccccC....",
		"....kcyyyyyycC....",
		"....kchhhhhhcC....",
		"....kcssssssCC....",
		"....kcesssseCC....",
		"....kcssssSsCC....",
		"....kcssmmsSCC....",
		".....kcssssCC.....",
		"...kkcccccccCCC...",
		"...kcaacccccaaC...",
		"...kcaAccyccaAC...",
		"...kcaAcyyycaAC...",
		"...kcaAccyccaAC...",
		"...ssaAbbbbaAss...",
		"..w.kcaAccccaAC...",
		"..w.kcaAccccaAC...",
		".glgkccAccccACC...",
		".gggkcccccccCCC...",
		"..g.kcccccccCCC...",
		"....kccccccccCC...",
		"...kkcccccccccCC..",
		"....fff....fff....",
		"....FFF....FFF....",
	],
	"Ranger": [
		"..................",
		"..................",
		"..................",
		"......cccccc......",
		".....kccccccC.....",
		"....kcccccccCC....",
		"....kcCCCCCCCC....",
		"....kChhhhhhhC....",
		"....kCssssssSC....",
		"....kCesssseSC....",
		"....kCssssssSC....",
		"....kcssmmssCC....",
		"....kkcssssccC.w..",
		"...kkcccCCcccCCrw.",
		"...kcbbbbbbbbcCr.w",
		"...kcbBbbbbBbcCr.w",
		"...kcbbbbbbbbcCr.w",
		"...kcbbbbbbbbcCr.w",
		"...ssbBByyBBbssrsw",
		"....kbbbbbbbbC.r.w",
		"....kbbbbbbbbC.r.w",
		".....pppppppp..rw.",
		".....ppP..pPp..w..",
		".....ppP..pPp.....",
		".....ppP..pPp.....",
		".....ffF..fFf.....",
		"....fffF..fFff....",
		"....FFFF..FFFF....",
	],
	"Wizard": [
		"..........cC......",
		".........kcC......",
		"........kccC......",
		".......kcccCC.....",
		"......kcyccCC.....",
		".....kccccccCC....",
		"....aaaaaaaaaaA...",
		"..kkcccccccccccCC.",
		"....hssssssssh....",
		"....hsessssesh....",
		"..z.hsssssssSh....",
		".zZzhsssmmsssh....",
		"..z.hhssssssHh....",
		"..wkcccccccccCC...",
		"..wkccyccccccCC...",
		"..wkcccccccycCC...",
		"..wkccccccccCCC...",
		"..wkcccyccccCCC...",
		"..wssaaaaaaaass...",
		"..w.kcccccccCC....",
		"..w.kccccyccCC....",
		"..w.kcccccccCC....",
		"..w.kcccccccCCC...",
		"..w.kccyccccCCC...",
		"..w.kcccccccCCC...",
		"..wkkccccccccCCC..",
		"..w..fff...fff....",
		".....FFF...FFF....",
	],
	"Rogue": [
		"..................",
		"..................",
		"..................",
		"......cccccc......",
		".....kccccccC.....",
		"....kccccccccC....",
		"....kcCCCCCCcC....",
		"....kChhhhhhCC....",
		"....kCssssssCC....",
		"....kCesssseCC....",
		"....kCAAAAAACC....",
		"....kcAAAAAAcC....",
		"....kkcAAAAccC....",
		"...kkccccccccCC...",
		"...kcbbbbbbbbcC...",
		"...kcbBbbbbBbcC...",
		"...kcbbbbbbbbcC...",
		"...kcbbbbbbbbcC...",
		"...ssBBByyBBBss...",
		"..yyybbbbbbbbc....",
		"...l.pppppppp.....",
		"...l.ppP..pPp.....",
		"...g.ppP..pPp.....",
		".....ppP..pPp.....",
		".....ppP..pPp.....",
		".....ffF..fFf.....",
		"....fffF..fFff....",
		"....FFFF..FFFF....",
	],
	"Barbarian": [
		"..................",
		"..................",
		"......hhhhhh......",
		"lgw..hhhhhhhh.....",
		"lgw.hhhhhhhhhh....",
		"lgwhhhhhhhhhhhH...",
		".GwhhhsssssshhH...",
		"..whhssssssssHH...",
		"..whhsessssesHH...",
		"..whhssssssssHH...",
		"..whhhhhmmhhhHH...",
		"..whhhhhhhhhhHH...",
		"..w.hhhhhhhhHH....",
		"..wuuuuuuuuuuuuU..",
		"..wuuuuUUuuuuuUs..",
		"..wssbbsssssSSSs..",
		"..wssssbbsssSSSs..",
		"..wssssssbbsSSSs..",
		"..ssBbbbyybbbBss..",
		"..w.uuUuuuUuuU....",
		"..w.uUuuUuuuUu....",
		"..w..sss..sSs.....",
		".....sss..sSs.....",
		".....sSs..sSs.....",
		".....uuu..uuu.....",
		".....uuU..uuU.....",
		"....fffF..fFff....",
		"....FFFF..FFFF....",
	],
	"Bard": [
		"..................",
		"............r.....",
		"...........rR.....",
		".....kcccccrRC....",
		"....kccccccrcCC...",
		"....aaaaaaaaaA....",
		"....hhhhhhhhhh....",
		"....hhsssssshh....",
		"....hssssssssh....",
		"....hsessssesh....",
		"....hsssssssSh....",
		".W...sssmmssS.....",
		"..W...ssssSS......",
		"...wcrrrrrrrrcC...",
		"...kwcccyccccCC...",
		"...kcwwwwwcccCC...",
		"...kwwwwwwwccCC...",
		"...kwwwWwwwccCC...",
		"...swwwwwwwbbss...",
		"....kwwwwwcccC....",
		"....kcwwwccccC....",
		".....pppppppp.....",
		".....ppP..pPp.....",
		".....ppP..pPp.....",
		".....ppP..pPp.....",
		".....ffF..fFf.....",
		"....fffF..fFff....",
		"....FFFF..FFFF....",
	],
	"Druid": [
		"..................",
		"...w..........w...",
		"...ww........ww...",
		"....w.hhhhhh.w....",
		".....whhhhhhw.....",
		"....hhaahhaahh....",
		"....hhhhhhhhhh....",
		"....hhsssssshh....",
		"....hssssssssh....",
		"....hsessssesh....",
		"..a.hsssssssSh....",
		".aWahhssmmssSh....",
		"..W.hhhssssShh....",
		"..wkcccccccccCC...",
		"..wkccaccccccCC...",
		"..wkcccacccccCC...",
		"..wkccccaccccCC...",
		"..wkcccccaccCCC...",
		"..wssbbbbbbbbss...",
		"..w.kcccccccCC....",
		"..w.kcccccccCC....",
		"..w.kcccccccCC....",
		"..w.kcccccccCCC...",
		"..w.kcccccccCCC...",
		"..w.kcccccccCCC...",
		"..wkkccccccccCCC..",
		"..w..fff...fff....",
		".....FFF...FFF....",
	],
	"Monk": [
		"..................",
		"..................",
		"........hh........",
		".......hHh........",
		"......ssssss......",
		".....ssssssss.....",
		"....sssssssssS....",
		"....sssssssssS....",
		"....sssssssssS....",
		"....ssessssesS....",
		"....sssssssssS....",
		".....sssmmssS.....",
		"......ssssSS......",
		"...kccaSSSSaccC...",
		"...kcccaSSacccC...",
		"...kccccaacccCC...",
		"...kcccccccccCC...",
		"...kcccccccccCC...",
		"...aabbbbbbbbaa...",
		".....cccccccC.....",
		".....ccC..cCc.....",
		".....ccC..cCc.....",
		".....ccC..cCc.....",
		".....aaa..aaa.....",
		".....ssS..sSs.....",
		".....ssS..sSs.....",
		"....fffF..fFff....",
		"....FFFF..FFFF....",
	],
	"Paladin": [
		"..................",
		"........aa........",
		".......aaA........",
		"......gyyyyg......",
		".....lggggggG.....",
		"..l.lgggggggGG....",
		".lg.ggGGGGGGgG....",
		".lg.gGssssssGG....",
		".lg.gGesssseGG....",
		".lg.gGssssssGG....",
		".lg.gGssmmssGG....",
		".lg.ggGssssGgG....",
		".lg..ggGGGGgG.....",
		".llllgrrrrrrglll..",
		".llgggrrrrrrgggG..",
		".lgggGrryyrrGgg...",
		".lgggGryyyyrGgg...",
		"yyyygGrryyrrGgg...",
		"..BggbbbyybbbggG..",
		"..y.GgrrrrrrgG....",
		"....GgrrRRrrgG....",
		".....grrRRrrg.....",
		".....ggG..gGg.....",
		".....lgG..gGl.....",
		".....lgG..gGl.....",
		".....ggG..gGg.....",
		"....gggG..gGgg....",
		"....GGGG..GGGG....",
	],
	"Sorcerer": [
		"..................",
		"..................",
		".....h..h..h......",
		".....hh.hh.hh.....",
		"....hhhhhhhhhh....",
		"...hhhhhhhhhhhh...",
		"....hhhhhhhhhh....",
		"....hhsssssshh....",
		"....hssssssssh....",
		"....hsessssesh....",
		"....hsssssssSh....",
		".....sssmmssS.....",
		"......ssssSS......",
		"...kcccyyyyccCC...",
		"...kccccyycccCC...",
		"...kccccyycccCC.z.",
		"...kccccyycccCzZz.",
		"...kccccyycccCCz..",
		"...ssbbbbbbbbsss..",
		"....kcccyycccC....",
		"....kcccyycccC....",
		"....kcccyycccCC...",
		"....kcccyyccccC...",
		"....kcccyyccccC...",
		"....kcccyyccccC...",
		"...kkcccyycccccC..",
		"....fff....fff....",
		"....FFF....FFF....",
	],
	"Warlock": [
		"..................",
		"..................",
		"....a........a....",
		"....aa.cccc.aa....",
		".....acccccca.....",
		"....kccccccccC....",
		"....kcCCCCCCcC....",
		"....kCCssssCCC....",
		"....kCssssssCC....",
		"....kCzsssszCC....",
		"....kCssssssCC....",
		"....kcCsmmsCcC....",
		"....kkcCSSCccC....",
		"...kkccccccccCC...",
		"...kcccccccccCC...",
		"...kccccccbbbbB...",
		"...kccccccbbzbB...",
		"...kccccccbzZzB...",
		"...ssbbbbsbbzbB...",
		"....kcccccBBBBB...",
		"....kcccccccCC....",
		"....kcccccccCCC...",
		"....kcccccccCCC...",
		"....kcccccccCCC...",
		"....kcccccccCCC...",
		"...kkccccccccCCC..",
		"....fff....fff....",
		"....FFF....FFF....",
	],
	# Townsfolk who bring in quest slips.
	"Farmer": [
		"..................",
		"..................",
		"..................",
		"......yyyyyy......",
		".....yyyyyyyY.....",
		"..yyyyyyyyyyyyyY..",
		"....hhhhhhhhhh....",
		"....hhsssssshh....",
		"....hssssssssh....",
		"....hsessssesh....",
		"....hsssssssSh....",
		".....sssmmssS.....",
		"......ssssSS......",
		"...cccccSSccccc...",
		"...kcccccccccCC...",
		"...kcccccccccCC...",
		"...kcccccccccCC...",
		"...kcccccccccCC...",
		"...ssbbbbbbbbss...",
		"....kcccccccCC....",
		".....pppppppp.....",
		".....ppP..pPp.....",
		".....ppP..pPp.....",
		".....ppP..pPp.....",
		".....ppP..pPp.....",
		".....ffF..fFf.....",
		"....fffF..fFff....",
		"....FFFF..FFFF....",
	],
	"Merchant": [
		"..................",
		"..................",
		"..................",
		"......cccccc......",
		".....kccccccC.....",
		"....aaaaaaaaaA....",
		"....hhhhhhhhhh....",
		"....hhsssssshh....",
		"....hssssssssh....",
		"....hsessssesh....",
		"....hsssssssSh....",
		".....sshhhhsS.....",
		"......ssssSS......",
		"...kccccrrccccC...",
		"...kcccccccccCC...",
		"...kccccyycccCC...",
		"...kcccccccccCC...",
		"...kccccyycccCC...",
		"...ssbbbyybbbss...",
		"....kccccyyccC....",
		"....kcccccccCC....",
		"....kcccccccCC....",
		".....ppP..pPp.....",
		".....ppP..pPp.....",
		".....ppP..pPp.....",
		".....ffF..fFf.....",
		"....fffF..fFff....",
		"....FFFF..FFFF....",
	],
	"Elder": [
		"..................",
		"..................",
		".......hhhh.......",
		"......hhhhhh......",
		".....hhhhhhhh.....",
		"....hhhhhhhhhh....",
		"....hhhhhhhhhh....",
		"....hhsssssshh....",
		"....hssssssssh....",
		"....hsessssesh....",
		"....hsSsssSsSh....",
		".....sssmmssS.....",
		"......ssssSS......",
		"..aaaaaaaaaaaaaA..",
		"..aAaaaaaaaaaAaA..",
		"...aAaaaaaaaAaA...",
		"...kcaAaaaaAaCC...",
		"...kccaAaaAacCC...",
		"...sscccaAcccss.w.",
		"....kcccccccCC..w.",
		"....kcccccccCC..w.",
		"....kcccccccCCC.w.",
		"....kcccccccCCC.w.",
		"....kccccccccCC.w.",
		"....kccccccccCC.w.",
		"...kkcccccccccCCw.",
		"....fff....fff..w.",
		"....FFF....FFF....",
	],
}

const TOWNSFOLK := ["Farmer", "Merchant", "Elder"]

## Colours for each figure's clothing and gear. Anything not given here comes
## from DEFAULT_PALETTE, or from the person's own skin and hair.
const CLASS_COLOURS := {
	"Fighter": {"a": P.RED_1, "A": P.RED_0},
	"Cleric": {"c": P.CREAM_1, "C": P.CREAM_0, "k": P.CREAM_2, "a": P.BLUE_1, "A": P.BLUE_0, "y": P.BRASS_2},
	"Ranger": {"c": P.GREEN_1, "C": P.GREEN_0, "k": P.GREEN_2, "w": P.WOOD_5, "r": P.CREAM_1},
	"Wizard": {"c": P.BLUE_1, "C": P.BLUE_0, "k": P.BLUE_2, "a": P.BRASS_1, "y": P.BRASS_2},
	"Rogue": {"c": P.GREY_1, "C": P.GREY_0, "k": P.GREY_2, "A": P.LEATHER_0, "p": P.GREY_0, "P": P.IRON_0},
	"Barbarian": {"p": P.LEATHER_1},
	"Bard": {"c": P.RED_1, "C": P.RED_0, "k": P.RED_2, "a": P.BRASS_1, "A": P.BRASS_0, "p": P.GREEN_1, "P": P.GREEN_0,
		"w": P.WOOD_5, "W": P.WOOD_1},
	"Druid": {"c": Color("5e6b34"), "C": Color("434d24"), "k": Color("7a8a45"), "a": P.GREEN_2, "w": P.WOOD_3, "W": P.WOOD_1},
	"Monk": {"c": P.ORANGE_1, "C": P.ORANGE_0, "k": P.ORANGE_2, "a": P.CREAM_1, "b": P.BRASS_1, "f": P.LEATHER_2, "F": P.LEATHER_1},
	"Paladin": {"a": P.RED_2, "A": P.RED_1, "r": P.CREAM_2, "R": P.CREAM_1},
	"Sorcerer": {"c": P.RED_1, "C": P.RED_0, "k": P.RED_2, "z": P.FIRE_2, "Z": P.FIRE_4},
	"Warlock": {"c": P.PURPLE_1, "C": P.PURPLE_0, "k": P.PURPLE_2, "a": P.CREAM_1, "b": P.RED_0, "B": P.LEATHER_0,
		"z": Color("7ee06a"), "Z": Color("e4ffc8")},
	"Farmer": {"c": Color("8a7a4a"), "C": Color("6b5d36"), "k": Color("a89660"), "y": Color("e0c070"), "Y": Color("b8984e")},
	"Merchant": {"c": P.PURPLE_1, "C": P.PURPLE_0, "k": P.PURPLE_2, "a": P.FUR_1, "y": P.BRASS_2, "r": P.CREAM_2},
	"Elder": {"c": Color("6a5a7a"), "C": Color("4e4260"), "k": Color("82729a"), "a": P.RED_2, "A": P.RED_1, "w": P.WOOD_4},
}

const DEFAULT_PALETTE := {
	"e": Color("24170f"),
	"c": P.GREEN_1, "C": P.GREEN_0, "k": P.GREEN_2,
	"a": P.RED_1, "A": P.RED_0,
	"b": P.LEATHER_1, "B": P.LEATHER_0,
	"p": Color("5c4a38"), "P": Color("443628"),
	"f": P.LEATHER_0, "F": P.WOOD_0,
	"g": P.STEEL_1, "G": P.STEEL_0, "l": P.STEEL_2,
	"y": P.BRASS_1, "Y": P.BRASS_0,
	"w": P.WOOD_4, "W": P.WOOD_2,
	"z": P.MAGIC_0, "Z": P.MAGIC_1,
	"r": P.CREAM_2, "R": P.CREAM_1,
	"u": P.FUR_1, "U": P.FUR_0,
}

## Painted images, so each look is only painted once.
static var _cache: Dictionary = {}


## A stable number from an id, used to pick skin and hair.
static func look_for(id: String) -> int:
	var total := 7
	for i: int in range(id.length()):
		total = (total * 31 + id.unicode_at(i)) % 100003
	return total


## The townsperson a client is drawn as, the same wherever they appear: at
## the counter, on the desk's card, and in the interview.
static func townsfolk_for(id: String) -> String:
	return TOWNSFOLK[look_for(id) % TOWNSFOLK.size()]


## The figure as a small image, outline included. `pose` is "stand", "blink",
## "step_a", or "step_b". Classes the art does not know get the Fighter.
static func image(figure: String, look: int, condition: String = "Healthy", pose: String = "stand") -> Image:
	var key := "%s|%d|%s|%s" % [figure, look, condition, pose]
	if _cache.has(key):
		return _cache[key]
	var rows: Array = GRIDS.get(figure, GRIDS["Fighter"])
	var out := Pixel.blank(WIDTH, HEIGHT)
	var palette := _palette(figure, look)
	if pose == "blink":
		palette["e"] = palette["S"]
	Pixel.grid(out, rows, palette, 1, 1)
	_injuries(out, condition)
	if pose == "step_a" or pose == "step_b":
		_step(out, pose == "step_a")
	Pixel.outline(out, P.OUTLINE)
	_cache[key] = out
	return out


static func texture(figure: String, look: int, condition: String = "Healthy", pose: String = "stand") -> ImageTexture:
	var key := "tex|%s|%d|%s|%s" % [figure, look, condition, pose]
	if not _cache.has(key):
		_cache[key] = Pixel.texture(image(figure, look, condition, pose))
	return _cache[key]


## A head-and-shoulders crop, scaled up, for lists and forms.
static func bust(figure: String, look: int, condition: String = "Healthy", factor: int = 2) -> ImageTexture:
	var key := "bust|%s|%d|%s|%d" % [figure, look, condition, factor]
	if not _cache.has(key):
		var full := image(figure, look, condition)
		var crop := full.get_region(Rect2i(1, 1, WIDTH - 2, 18))
		_cache[key] = Pixel.texture(Pixel.scaled(crop, factor))
	return _cache[key]


static func _palette(figure: String, look: int) -> Dictionary:
	var palette := DEFAULT_PALETTE.duplicate()
	var skin: Array = P.SKINS[look % P.SKINS.size()]
	var hair: Array = P.HAIRS[floori(float(look) / P.SKINS.size()) % P.HAIRS.size()]
	if figure == "Elder":
		hair = P.HAIRS[4]
	palette["s"] = skin[0]
	palette["S"] = skin[1]
	palette["m"] = (skin[1] as Color).darkened(0.25)
	palette["h"] = hair[0]
	palette["H"] = hair[1]
	var colours: Dictionary = CLASS_COLOURS.get(figure, {})
	for letter: String in colours:
		palette[letter] = colours[letter]
	return palette


## Plasters, bandages and the rest, drawn over the figure in image
## coordinates (grid + 1). `condition` is "Hurt" or "Badly hurt", or one of
## Conditions.LOOKS: "plaster" draws as Hurt does.
static func _injuries(out: Image, condition: String) -> void:
	var cloth := P.CREAM_2
	var shade := P.CREAM_0
	match condition:
		"Hurt", "plaster":
			# A plaster on the cheek and a wrapped forearm.
			Pixel.px(out, 7, 11, cloth)
			Pixel.px(out, 8, 11, shade)
			_wrapped_forearm(out, cloth, shade)
		"Badly hurt":
			# A bandage round the head and an arm in a sling.
			_head_bandage(out, cloth, shade)
			_sling(out, cloth, shade)
		"sling":
			_sling(out, cloth, shade)
		"bandaged_arm":
			_wrapped_forearm(out, cloth, shade)
			Pixel.px(out, 4, 16, cloth)
			Pixel.px(out, 5, 16, cloth)
		"head_bandage":
			_head_bandage(out, cloth, shade)
		"eyepatch":
			# A strap across the brow and a patch over one eye.
			for x: int in range(5, 15):
				Pixel.px(out, x, 9, P.OUTLINE)
			Pixel.rect(out, 11, 10, 3, 2, P.OUTLINE)
		"pinned_sleeve":
			# Nothing below the elbow on that side; the sleeve pinned up.
			for y: int in range(17, 23):
				for x: int in range(0, 6):
					out.set_pixel(x, y, Color(0, 0, 0, 0))
			Pixel.px(out, 4, 16, shade)
			Pixel.px(out, 5, 16, P.BRASS_2)
		"crutch":
			# A crutch under one arm, down to the floor.
			Pixel.rect(out, 15, 15, 4, 1, P.WOOD_5)
			for y: int in range(16, HEIGHT - 1):
				Pixel.px(out, 17, y, P.WOOD_4 if y % 4 != 0 else P.WOOD_3)


static func _sling(out: Image, cloth: Color, shade: Color) -> void:
	for i: int in range(5):
		Pixel.rect(out, 7 + i, 15 + i, 4, 1, cloth)
		Pixel.px(out, 11 + i, 15 + i, shade)


static func _wrapped_forearm(out: Image, cloth: Color, shade: Color) -> void:
	Pixel.px(out, 4, 17, cloth)
	Pixel.px(out, 5, 17, cloth)
	Pixel.px(out, 4, 18, shade)
	Pixel.px(out, 5, 18, shade)


static func _head_bandage(out: Image, cloth: Color, shade: Color) -> void:
	for x: int in range(5, 15):
		Pixel.px(out, x, 9, cloth if x % 3 != 0 else shade)


## Lifts one foot a pixel for a walking step.
static func _step(out: Image, left: bool) -> void:
	var middle := floori(WIDTH / 2.0)
	var from_x := 1 if left else middle
	var to_x := middle if left else WIDTH - 1
	var top := 21
	for y: int in range(top, HEIGHT - 1):
		for x: int in range(from_x, to_x):
			out.set_pixel(x, y, out.get_pixel(x, y + 1))
	for x: int in range(from_x, to_x):
		out.set_pixel(x, HEIGHT - 1, Color(0, 0, 0, 0))
