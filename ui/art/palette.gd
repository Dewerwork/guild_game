extends RefCounted
## The colours the pixel art is painted with. One warm palette for the whole
## hall so walls, people, and paper sit together.

const OUTLINE := Color("1e140e")
const INK_PIXEL := Color("2a2118")

# Wood, darkest to lightest.
const WOOD_0 := Color("2a1a10")
const WOOD_1 := Color("3b2618")
const WOOD_2 := Color("553620")
const WOOD_3 := Color("6e4729")
const WOOD_4 := Color("8a5a33")
const WOOD_5 := Color("a8743f")
const WOOD_6 := Color("c08c52")

# Lime plaster on the walls.
const PLASTER_0 := Color("8c7658")
const PLASTER_1 := Color("a68e6a")
const PLASTER_2 := Color("baa27b")
const PLASTER_3 := Color("cbb48b")

# Stone for the hearth.
const STONE_0 := Color("3a3330")
const STONE_1 := Color("57504a")
const STONE_2 := Color("736b63")
const STONE_3 := Color("918880")

# Iron and brass fittings.
const IRON_0 := Color("1f1d22")
const IRON_1 := Color("3d3b44")
const IRON_2 := Color("63616c")
const BRASS_0 := Color("8a5f1c")
const BRASS_1 := Color("c8902e")
const BRASS_2 := Color("eec565")

# Daylight through the windows.
const SKY_0 := Color("6fa7c8")
const SKY_1 := Color("a7d3e6")
const SKY_2 := Color("e2f2f4")
const SUNLIGHT := Color(1.0, 0.86, 0.6, 0.13)

# Fire.
const FIRE_0 := Color("8f2412")
const FIRE_1 := Color("d8551c")
const FIRE_2 := Color("f59a2c")
const FIRE_3 := Color("fdd75a")
const FIRE_4 := Color("fff6c2")

# Cork for the quest board.
const CORK_0 := Color("80562f")
const CORK_1 := Color("9a6c3d")
const CORK_2 := Color("b0824c")
const CORK_3 := Color("c49a62")

# Cloth.
const RED_0 := Color("5e1a17")
const RED_1 := Color("8f2a24")
const RED_2 := Color("b8463a")
const GREEN_0 := Color("26391f")
const GREEN_1 := Color("3d5a2e")
const GREEN_2 := Color("5c7f3f")
const BLUE_0 := Color("1f2a4d")
const BLUE_1 := Color("2f4a85")
const BLUE_2 := Color("4b6fb5")
const PURPLE_0 := Color("2c1b3d")
const PURPLE_1 := Color("4a2d66")
const PURPLE_2 := Color("6e4794")
const CREAM_0 := Color("b3a283")
const CREAM_1 := Color("d9ccae")
const CREAM_2 := Color("f0e8d2")
const ORANGE_0 := Color("7a3d12")
const ORANGE_1 := Color("b8641f")
const ORANGE_2 := Color("dd9140")
const LEATHER_0 := Color("3a2416")
const LEATHER_1 := Color("5c3a22")
const LEATHER_2 := Color("7d5431")
const STEEL_0 := Color("4d5260")
const STEEL_1 := Color("7d8494")
const STEEL_2 := Color("b5bcc8")
const GREY_0 := Color("3a3a40")
const GREY_1 := Color("55555e")
const GREY_2 := Color("74747e")
const FUR_0 := Color("5e4630")
const FUR_1 := Color("8c7253")
const FUR_2 := Color("b59c78")
const MAGIC_0 := Color("4fd1c5")
const MAGIC_1 := Color("b4fff4")

# Skin tones, each a light and a shade.
const SKINS := [
	[Color("f2c9a0"), Color("d9a479")],
	[Color("e3b285"), Color("c48d62")],
	[Color("c68a5a"), Color("a36c42")],
	[Color("9a6440"), Color("7a4b2e")],
	[Color("6b432b"), Color("52321f")],
]

# Hair colours, each a main and a shade.
const HAIRS := [
	[Color("2b1d14"), Color("1a110b")],
	[Color("5a3520"), Color("3e2415")],
	[Color("8e4a24"), Color("6a3519")],
	[Color("d4a85a"), Color("a9813f")],
	[Color("b8b2a8"), Color("8e887f")],
	[Color("a8381f"), Color("7c2815")],
]
