extends Node
## Everything that differs between worlds.
const ORDER := ["paper", "ink", "thread", "glass", "rift"]
var worlds := {
	paper = {
		title = "The Paper World", num = 1, boss = "The Paper Naiad", intro = "Fold up your courage, and run!",
		boss_line = "Spell words to set her free.", freed = "The Naiad is free. The river remembers its name.",
		creatures = ["Foldfox", "Paper crane", "Creasicorn", "Origami dragon"],
		words = [["flowers", ["FLOWERS", "POPPIES", "PETALS", "LILIES"]], ["trees", ["TREES", "WILLOWS", "ORCHARD"]], ["water", ["RIVER", "WATER", "BROOK"]], ["hills", ["HILLS", "VALLEYS", "SLOPES"]], ["", ["COLOUR", "SUNSHINE", "SUMMER"]]],
		more = ["LANTERN", "KITES", "BUTTERFLY", "SONGBIRDS", "PICNIC", "BREEZE", "LETTERS", "BRIDGES", "HONEY"],
		low = [["ob_low_a", .74], ["ob_low_b", .84]], tall = [["ob_tall", 1.75], ["ob_ball", 1.35]], hang = [["ob_hang", 3.1, 1.02], ["ob_hang_b", 1.55, 1.05]],
		hp = 8, music = "bright", length = 560.0, speed = 9.4, arena_h = .63, boss_h = 1.0,
		fog = Color("bcd6d8"), curve = Vector2(0.0006, 0.0012), shadow = Color("a89a9c"),
		horizon = 0.42, path_tile = 6.0, side_tile = 9.0, half = 2.62,
		near = [["tuft", .75, .9], ["redbush", 1.05, .5], ["poppy", 1.0, .9], ["iris", 1.0, .9], ["fern", .9, .8], ["bush", .9, .3], ["rocks", .75, 0], ["lotus", .6, .1]],
		mid = [["tree_b", 5.2, .10], ["tree_c", 6.6, .06], ["bush", 1.7, .2], ["redbush", 1.8, .3], ["tree_a", 5.6, .08], ["rocks", 1.5, 0]],
		far = [["tree_a", 8.0, .05], ["tree_b", 7.4, .06], ["cliff_a", 13.0, 0], ["cliff_b", 14.0, 0], ["tree_c", 10.0, .04]],
		hills = [["hill_a", 7.0], ["hill_b", 6.5], ["hill_c", 6.0]],
		shore = [["reeds", 1.3, 1.0], ["lotus", .55, .1], ["iris", 1.1, .9]],
		waves = ["wave_b", "wave_c", "wave_d", "wave_a"], water = Color("4f9fc4"),
	},
	ink = {
		title = "The Kingdom of Ink", num = 2, boss = "The Ink Kraken", intro = "Try not to smudge!",
		boss_line = "Rub away the ink to see your letters.", freed = "The Kraken is free. It paints you a wave goodbye.",
		creatures = ["Inkling", "Brush koi", "Blotgriff", "Scroll dragon"],
		words = [["flowers", ["FEATHERS", "REEDS", "GRASSES"]], ["trees", ["PINES", "FOREST", "BRANCHES"]], ["water", ["OCEAN", "WAVES", "TIDES"]], ["hills", ["MOUNTAINS", "CLIFFS", "PEAKS"]], ["", ["MOONLIGHT", "STARLIGHT", "SHADOWS"]]],
		more = ["SAILBOAT", "DOLPHINS", "SEASHELLS", "THUNDER", "WHISPERS", "PAINTERS", "ISLANDS", "SILENCE", "HARBOUR"],
		low = [["ob_low_a", .95], ["ob_low_b", .72]], tall = [["ob_tall", 2.0], ["ob_ball", 1.4]], hang = [["ob_hang", 1.25, 1.12]],
		hp = 10, music = "mystery", length = 600.0, speed = 9.9, arena_tex = "backdrop", arena_h = .58, boss_y = -.9, boss_w = 1.02,
		rob_g = .8, fog = Color("e9dcc4"), curve = Vector2(-0.0009, 0.0012), shadow = Color("8b88a0"),
		horizon = 0.42, path_tile = 7.0, side_tile = 13.0, half = 2.62,
		near = [["p1", .95, .8], ["p2", .85, .9], ["p3", 1.35, .5], ["p4", .85, .2], ["p5", .65, 0], ["p6", .6, 0], ["p7", 1.0, .2], ["p8", 1.1, .8], ["p9", .8, 0]],
		mid = [["tree_a", 6.4, .04], ["tree_b", 6.2, .04], ["tree_c", 6.6, .10], ["p3", 2.6, .3], ["p5", 1.5, 0]],
		far = [["tree_a", 9.5, .03], ["tree_c", 9.0, .05], ["cliff_a", 15.0, 0], ["cliff_b", 14.0, 0]],
		hills = [["hill_a", 5.5], ["hill_b", 5.0], ["hill_c", 5.0]], shore = [["p4", .9, .1], ["p2", 1.0, 1.0], ["p5", .8, 0]],
		waves = ["wave_b", "wave_a", "wave_c", "wave_d"], river = 1.0,
	},
	thread = {
		title = "The Thread Woods", num = 3, boss = "Arachne the Weaver", intro = "Hold on tight!",
		boss_line = "Every word you spell snips her stitches.", freed = "Arachne is free. She mends the moon for you.",
		creatures = ["Pinhog", "Woolly winglet", "Velvet moth", "Patchwork chimera"],
		words = [["flowers", ["BLOSSOM", "CLOVER", "BUTTONS"]], ["trees", ["WOODLAND", "ACORNS", "LEAVES"]], ["water", ["STREAM", "RIPPLES", "RAINDROPS"]], ["hills", ["MEADOWS", "PASTURES", "HEATHER"]], ["", ["LANTERNS", "FIREFLIES", "TWILIGHT"]]],
		more = ["BLANKETS", "HEDGEHOG", "CAMPFIRE", "LULLABY", "MITTENS", "TOADSTOOL", "OWLS", "COSINESS", "PATCHWORK"],
		low = [["ob_low_a", .80], ["ob_low_b", .92]], tall = [["ob_tall", 1.75], ["ob_ball", 1.4]], hang = [["ob_hang", 1.5, 1.10]],
		hp = 11, music = "woods", length = 640.0, speed = 10.3, arena_h = .69, boss_y = .35, boss_w = .98, boss_waves = false, hover = true,
		rob_g = .5, page = Color("ffe0b4"), lead = Color("3a2350"), dusk = 1.0, side_gain = Vector3(1.9, 1.65, 1.5), path_gain = Vector3(1.12, 1.0, .84), keep = .22, fog = Color("1d5a5e"), curve = Vector2(0.0010, 0.0012), shadow = Color("55506e"),
		horizon = 0.45, path_tile = 5.0, side_tile = 8.0, half = 2.62,
		near = [["p1", .9, .3], ["p2", .7, .9], ["p3", .9, .3], ["p4", .95, .7], ["p5", .7, .1], ["p6", .6, 0], ["p7", .85, 0], ["p8", .8, 0], ["p9", 1.5, 0]],
		mid = [["tree_a", 5.6, .04], ["tree_b", 5.2, .05], ["tree_c", 5.8, .04], ["p6", 1.3, 0], ["p9", 2.6, 0], ["p7", 1.7, 0]],
		far = [["tree_a", 8.6, .03], ["tree_c", 9.0, .03], ["cliff_a", 9.0, 0], ["cliff_b", 9.0, 0]],
		hills = [["hill_a", 6.0], ["hill_b", 6.0], ["hill_c", 5.5]], shore = [["p2", .9, .9], ["p1", .9, .3], ["p6", .7, 0]],
		waves = ["wave_b", "wave_c", "wave_d", "wave_a"],
	},
	glass = {
		title = "The Glass City", num = 4, boss = "The Glass Phoenix", intro = "Shine bright!",
		boss_line = "It shatters, and mends, a little smaller each time.", freed = "The Phoenix is free. The whole city sings with light.",
		creatures = ["Prismling", "Hummingbright", "Emberskink", "Panegasus"],
		words = [["flowers", ["ROSES", "TULIPS", "ORCHIDS"]], ["trees", ["GARDENS", "TREETOPS", "AVENUES"]], ["water", ["FOUNTAIN", "CRYSTAL", "CANALS"]], ["hills", ["TOWERS", "SPIRES", "ROOFTOPS"]], ["", ["RAINBOW", "SUNBEAMS", "SPARKLE"]]],
		more = ["MUSIC", "DANCING", "MIRRORS", "LAUGHTER", "CARNIVAL", "FESTIVAL", "JEWELS", "WINDOWS", "DAYBREAK"],
		low = [["ob_low_a", .86], ["ob_low_b", .95]], tall = [["ob_tall", 1.9], ["ob_ball", 1.35]], hang = [["ob_hang", 2.1, 1.05]],
		hp = 12, music = "glass", length = 680.0, speed = 10.7, arena_h = .69, boss_y = .9, boss_w = 1.0, boss_waves = false, hover = true, flap = 1.0,
		rob_g = .62, fog = Color("dcc3dd"), curve = Vector2(-0.0006, 0.0012), shadow = Color("9a88b8"),
		horizon = 0.455, path_tile = 5.0, side_tile = 7.0, half = 2.62,
		near = [["p1", .9, .4], ["p2", .85, .9], ["p3", 1.0, .7], ["p4", .8, 0], ["p5", .8, 0], ["p6", .8, 0], ["p7", .85, 0], ["p8", 1.15, 0], ["p9", .9, .7]],
		mid = [["tree_a", 5.4, .05], ["tree_b", 6.8, .03], ["tree_c", 5.6, 0], ["p8", 1.9, 0], ["p5", 1.6, 0], ["cliff_a", 9.0, 0]],
		far = [["cliff_a", 15.0, 0], ["cliff_b", 14.0, 0], ["tree_b", 9.0, .02]],
		hills = [["hill_a", 6.0], ["hill_b", 6.0], ["hill_c", 6.0]], shore = [["p2", .9, .9], ["p3", 1.0, .7], ["p5", .8, 0]],
		waves = ["wave_a", "wave_b", "wave_c", "wave_d"],
	},
	rift = {
		title = "Rift's Kingdom", num = 5, boss = "Rift", intro = "Nothing here is finished. Not even you.",
		boss_line = "Use every word you know!", freed = "",
		creatures = ["Scribble imp", "Blank ghost", "Letter owl", "Storm wyrmling"],
		words = [["flowers", ["WONDERS", "MIRACLES", "DREAMS"]], ["trees", ["MEMORY", "WISDOM", "KNOWLEDGE"]], ["water", ["STORIES", "POEMS", "LEGENDS"]], ["hills", ["PEOPLE", "FRIENDS", "FAMILIES"]], ["", ["HOPE", "COURAGE", "KINDNESS"]]],
		more = ["LAUGHTER", "MUSIC", "FRIENDSHIP", "BIRTHDAYS", "SECRETS", "HOLIDAYS", "LULLABIES", "COLOURS", "TOMORROW"],
		low = [["ob_low_a", .90], ["ob_low_b", .80]], tall = [["ob_tall", 2.2], ["ob_ball", 1.4]], hang = [["ob_hang", 1.45, 1.10]],
		hp = 20, music = "blank", length = 700.0, speed = 11.0, arena_h = .32, boss_y = .05, boss_z = -4.8, boss_w = 1.30, boss_lift = .5, boss_waves = false, hover = true, hit_y = .56,
		fog = Color("f1eaf4"), curve = Vector2(0.0008, 0.0012), shadow = Color("b0a4c4"),
		horizon = 0.415, path_tile = 5.0, side_tile = 9.0, half = 2.62,
		near = [["p1", .9, .9], ["p2", .6, 0], ["p3", 1.2, .4], ["p7", 1.0, 0], ["p2", .8, 0], ["p8", .75, .2], ["p9", 1.0, 0]],
		mid = [["tree_a", 6.4, .04], ["tree_b", 6.8, .04], ["tree_c", 5.6, .06], ["p7", 2.4, 0], ["p3", 2.0, .2], ["p9", 2.2, 0]],
		far = [["cliff_a", 13.0, 0], ["cliff_b", 14.0, 0], ["tree_b", 10.0, .03], ["tree_c", 8.0, .04]],
		hills = [["hill_a", 5.5], ["hill_b", 5.5], ["hill_c", 5.5]], shore = [["p1", 1.0, .9], ["p3", .9, .3], ["p8", .7, .2]],
		waves = ["wave_a", "wave_b", "wave_c", "wave_d"],
	},
}
const TOTAL_CREATURES := 20
## Wolf stages, hats and capes. Coins are only ever earned in the game.
const WOLF := [["Pup", 0, "Fetches a coin now and then, then needs a long rest."], ["Guardian", 250, "Rests less between coins, and smashes one obstacle in every run."], ["Storm wolf", 700, "Hardly rests at all, and can howl twice against every boss."]]
const HATS := [["hat_none", "Bare head", 0], ["hat_explorer", "Explorer hat", 100], ["hat_flower", "Lily crown", 140], ["hat_fox", "Fox hood", 220], ["hat_crown", "Gold crown", 360]]
const CAPES := [["cape", "Yellow cape", 0], ["cape_patch", "Patchwork cape", 120], ["cape_leaf", "Leaf cape", 190], ["cape_star", "Star cape", 280]]
const TUNICS := [["tunic_teal", "Teal", 0, Color("1f7f86")], ["tunic_plum", "Plum", 60, Color("7d3f7a")], ["tunic_sky", "Sky", 60, Color("3b78c4")], ["tunic_berry", "Berry", 60, Color("b8374f")], ["tunic_moss", "Moss", 60, Color("5b8a3a")]]
func w(k: String) -> Dictionary: return worlds.get(k, worlds.paper)
func tex(world: String, n: String) -> Texture2D:
	if ":" in n: world = n.get_slice(":", 0); n = n.get_slice(":", 1)      # "ink:atk_low" borrows a picture from another world
	var p := "res://assets/%s/%s.png" % [world, n]
	if not ResourceLoader.exists(p): p = "res://assets/paper/%s.png" % n
	if not ResourceLoader.exists(p): p = "res://assets/ui/%s.png" % n
	return load(p)
