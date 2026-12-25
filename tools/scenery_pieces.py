"""The pieces of painted scenery of each Level, for tools/paint_scenery.py.

piece: (parts, bend). A part is (pack, model, yaw, scale, where: a height, or x, y and z). The pack MADE is our own,
tools/scenery_shapes.py. `bend` is how far it is from straight: 1 for wood and stone, more for leaves. FLAT lies on
the ground: a card, not a model.
"""

FLAT = 0
MADE = "made"


def lawn(wide, deep):
    """A lawn of the park's sliced floor, with its middle at 0."""
    def row(i, count):
        return 0 if i == 0 else 2 if i == count - 1 else 1
    return [("park", "floor_grass_sliced_" + ("ABC", "DEF", "GHI")[row(j, deep)][row(i, wide)], 0, 1,
             (i + 0.5 - wide / 2, 0, j + 0.5 - deep / 2)) for i in range(wide) for j in range(deep)]


GARDEN_GATE = {
    # the hedged garden
    "hedge_north": ([("park", "hedge_straight", 0, (1, 1.3, 1.35), 0)], 1.6),
    "hedge_west": ([("park", "hedge_straight", 90, (1, 1.3, 1.35), 0)], 1.6),
    "hedge_bloom": ([("park", "hedge_straight", 90, (1, 1.3, 1.35), 0)], 1.6),
    "lawn_long": (lawn(3, 7), FLAT),
    "lawn_short": (lawn(3, 5), FLAT),
    "fountain": ([("park", "fountain", 0, 0.8, 0)], 0.8),
    "bench": ([("park", "bench", 90, 0.9, 0)], 1.1),
    "lamp": ([("park", "street_lantern", 0, 0.9, 0)], 1),
    "tree_round": ([("park", "tree", 20, 0.9, 0)], 1.4),
    "tree_large": ([("park", "tree_large", 0, 1.1, 0)], 1.4),
    "bush_large": ([("park", "bush_large", 0, 1.1, 0)], 1.6),
    "bush": ([("park", "bush", 0, 1.1, 0)], 1.6),
    "flowers_a": ([("park", "flower_A", 0, 1.3, 0)], 1),
    "flowers_b": ([("park", "flower_B", 0, 1.3, 0)], 1),
    # the camp
    "rocks_deck": ([("forest", "rocks-high", 0, 1, 0), ("forest", "platform", 0, 1, 0.5)], 1.3),
    "rocks_high": ([("forest", "rocks-high", 0, 1, 0)], 1.4),
    "rocks_low": ([("forest", "rocks-low", 0, 1, 0)], 1.4),
    "rocks_low_west": ([("forest", "rocks-low", 90, 1, 0)], 1.4),
    "lookout": ([
        ("forest", "building-structure", 0, 1, 0), ("forest", "building-platform", 0, 1, 1.0),
        ("forest", "building-roof", 0, 1, 1.45), ("forest", "ladder", 0, 1, (0, 0, 0.65))], 1.3),
    "tent": ([("forest", "tent", -35, 1, 0)], 1.3),
    "flag": ([("forest", "flag", 0, 1, 0)], 1.2),
    "target": ([("forest", "target", 60, 1, 0)], 1.2),
    "fence": ([("forest", "fence", 90, 1, 0)], 1.4),
    "grass": ([("forest", "patch-grass", 0, 1, 0)], FLAT),
    "plant": ([("forest", "plant", 0, 1, 0)], 1.4),
    "stones": ([("forest", "stones", 30, 0.7, 0)], 1.2),
    "pine_tall": ([("forest", "tree-high", 0, 1.15, 0)], 1.4),
    "pine": ([("forest", "tree", 0, 1.15, 0)], 1.4),
    # the old graves
    "crypt": ([("halloween", "crypt", 0, 0.85, 0)], 1.2),
    "arch": ([("halloween", "arch", 0, (1.68, 1.15, 1.3), 0)], 1.2),
    "railing": ([("halloween", "fence", 0, 1, 0)], 1.2),
    "railing_broken": ([("halloween", "fence_broken", 0, 1, 0)], 1.2),
    "grave_a": ([("halloween", "grave_A", 0, 1, 0)], 1.3),
    "grave_b": ([("halloween", "grave_B", 0, 1, 0)], 1.3),
    "grave_broken": ([("halloween", "grave_A_destroyed", 0, 1, 0)], 1.2),
    "marker_a": ([("halloween", "gravemarker_A", 30, 1, 0)], 1.4),
    "marker_b": ([("halloween", "gravemarker_B", 10, 1, 0)], 1.4),
    "gravestone": ([("halloween", "gravestone", 30, 1, 0)], 1.4),
    "tree_dead": ([("halloween", "tree_dead_medium", -20, 1, 0)], 1.2),
    "post_lantern": ([("halloween", "post_lantern", 90, 0.9, 0)], 1.3),
    "shrine": ([("halloween", "shrine_candles", -90, 1, 0)], 1.2),
    "pumpkin_lantern": ([("halloween", "pumpkin_orange_jackolantern", 30, 1, 0)], 1),
    "pumpkin": ([("halloween", "pumpkin_orange", 0, 1, 0)], 1.2),
    "pumpkin_small": ([("halloween", "pumpkin_orange_small", 0, 1, 0)], 1.2),
    "pumpkin_yellow": ([("halloween", "pumpkin_yellow", 0, 1, 0)], 1.2),
    "path_a": ([("halloween", "path_A", 0, 1.2, 0)], FLAT),
    "path_b": ([("halloween", "path_B", 0, 1.2, 0)], FLAT),
    "path_c": ([("halloween", "path_C", 0, 1.2, 0)], FLAT),
    "autumn_red": ([("halloween", "tree_pine_orange_large", 0, 0.9, 0)], 1.4),
    "autumn_red_small": ([("halloween", "tree_pine_orange_medium", 0, 1, 0)], 1.4),
    "autumn_gold": ([("halloween", "tree_pine_yellow_large", 0, 0.9, 0)], 1.4),
    "autumn_gold_small": ([("halloween", "tree_pine_yellow_medium", 0, 1, 0)], 1.4),
}


def made(model, bend, scale=1.0, yaw=0):
    return ([(MADE, model, yaw, scale, 0)], bend)


KITCHEN_GARDEN = {
    "shed": made("shed", 1.3),
    "scarecrow": made("scarecrow", 1.2, 1.1),
    "beehives": made("beehives", 1),
    "beans": made("beans", 1.3),
    "cabbages": made("cabbages", 1.2),
    "leeks": made("leeks", 1.2),
    "cold_frame": made("cold_frame", 1),
    "field_long": made("field_long", FLAT),
    "field_short": made("field_short", FLAT),
    "wheelbarrow": made("wheelbarrow", 1.2, 1, 25),
    "barrel": made("barrel", 1),
    "crates": made("crates", 1.2, 1, 20),
    "basket": made("basket", 1.2),
    "compost": made("compost", 1.3),
    "sunflowers": made("sunflowers", 1.2),
    "wattle_north": made("wattle", 1.4),
    "wattle_west": made("wattle", 1.4, 1, 90),
    "apple_tree": ([("park", "tree_large", 40, 1.05, 0)], 1.4),
}
FALLEN_ARCH = {
    "great_pier": made("great_pier", 1.1),
    "fallen_ring": made("fallen_ring", 1),
    "column_lying": made("column_lying", 1.1),
    "column_stump": made("column_stump", 1.1),
    "ruined_wall": made("ruined_wall", 1),
    "ruined_wall_west": made("ruined_wall", 1, 1, 90),
    "stone_hare": made("stone_hare", 1.1, 1.25),
    "rubble": made("rubble", 1.2, 1.1),
    "mosaic": made("mosaic", FLAT),
    "pedestal": made("pedestal", 1),
}
GREENHOUSE = {
    "glass_north": made("glass_wall", 0.9),
    "glass_west": made("glass_wall", 0.9, 1, 90),
    "potting_table": made("potting_table", 1),
    "plant_bench": made("plant_bench", 1),
    "lemon_tree": made("lemon_tree", 1.1),
    "palm": made("palm", 1.1, 1.1),
    "monstera": made("monstera", 1.1, 1.1),
    "paradise": made("paradise", 1.1),
    "stove": made("stove", 1),
    "bell_jars": made("bell_jars", 1),
    "pot_stack": made("pot_stack", 1.2),
    "lily_basin": made("lily_basin", 1),
    "watering_can": made("watering_can", 1),
    "tiles_long": made("tiles_long", FLAT),
    "tiles_short": made("tiles_short", FLAT),
}
MILL_POND = {
    "mill": made("mill", 1),
    "mill_wheel": made("mill_wheel", 0.7),
    "boat": made("boat", 1, 1.15, 40),
    "paper_boat": made("paper_boat", 0.8, 1, 15),
    "reeds": made("reeds", 1.2),
    "lily_pads": made("lily_pads", FLAT),
    "willow": made("willow", 1.3),
    "flour_sacks": made("flour_sacks", 1.1),
    "millstones": made("millstones", 1),
    "nets": made("nets", 1.2),
    "logs": made("logs", 1.1, 1, 35),
    "mooring": made("mooring", 1),
}
LONG_GARDEN = {
    "topiary_cone": made("topiary_cone", 1),
    "topiary_balls": made("topiary_balls", 1),
    "topiary_hare": made("topiary_hare", 1, 1.15),
    "urn": made("urn", 0.9),
    "pergola": made("pergola", 1),
    "gazebo": made("gazebo", 0.8),
    "sundial": made("sundial", 1),
    "stone_bench": made("stone_bench", 1),
    "rose_bed": made("rose_bed", 1.2),
    "parterre": made("parterre", FLAT),
    "cypress": made("cypress", 1.3, 1.1),
    "balustrade_north": made("balustrade", 0.9),
    "balustrade_west": made("balustrade", 0.9, 1, 90),
}

LEVELS = {"garden_gate": GARDEN_GATE, "kitchen_garden": KITCHEN_GARDEN, "fallen_arch": FALLEN_ARCH,
          "greenhouse": GREENHOUSE, "mill_pond": MILL_POND, "long_garden": LONG_GARDEN}
# Pieces other Levels have too, with the same paintings.
_SHARED = {
    "kitchen_garden": ("tree_round", "bush", "grass", "stones", "plant", "pumpkin", "pumpkin_yellow", "pumpkin_small",
                       "path_a", "path_b", "path_c", "flowers_a"),
    "fallen_arch": ("rocks_high", "rocks_low", "stones", "bush", "bush_large", "grass", "plant", "path_a", "path_b",
                    "path_c", "tree_dead", "tree_large", "pine", "pine_tall", "flowers_b"),
    "greenhouse": ("plant", "grass", "stones", "bush"),
    "mill_pond": ("rocks_low", "rocks_low_west", "stones", "plant", "grass", "bush", "bush_large", "fence",
                  "tree_round", "flowers_b", "path_a", "path_b", "path_c"),
    "long_garden": ("lamp", "bush", "flowers_a", "flowers_b", "grass", "tree_large", "path_a", "path_b", "path_c"),
}
for _level, _pieces in _SHARED.items():
    LEVELS[_level].update({_piece: GARDEN_GATE[_piece] for _piece in _pieces})
# From our own Levels.
MILL_POND["barrel"] = KITCHEN_GARDEN["barrel"]
