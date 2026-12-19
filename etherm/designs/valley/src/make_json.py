# Escribe design.json de "valley": las marcas de las filas, y el diario a la derecha (ancho y angosto).
import json, sys, os

OUT = sys.argv[1]
WIDE, NARROW = {"from": [162, 0]}, {"upto": [161, 1000]}

def lead(label, value):
    return "{#moss}" + label + " {#bark}" + "·" * (11 - len(label)) + " {#}" + value

def layers(col, when):
    L = []
    def add(row, text, color="parch", **kw):
        d = {"at": [col, row], "color": color, "text": text, "width": 50}
        d.update(kw); d.update(when); L.append(d)
    add(9, "{date.weekday}, the {date.day-ordinal} of {date.month-name}", bold=True)
    add(10, "{#ink}Kept by {#parch}{title.user}{#ink} at {#parch}{title.host}")
    add(11, "{athanor.moon}", "plum")
    add(14, [lead("Mill", "{cpu.name}"),
             lead("Lantern", "{gpu.name}"),
             lead("Granary", "{memory}"),
             lead("Cellar", "{disk}"),
             lead("On watch", "{athanor.awake}")])
    add(21, [lead("Soil", "{os.name}"),
             lead("Bedrock", "{kernel.version}"),
             lead("Seeds", "{packages.count} sown"),
             lead("Trail", "{shell.name} {shell.version}"),
             lead("Settled", "{age.days} days ago")])
    add(28, ["A fish leaps for every command that lands,",
             "a gust shakes the boughs for one that fails,",
             "and every key you press loosens a leaf."], "ink", italic=True)
    add(31, "The river turns the wheel; the wheel, the hours.", "river", italic=True)
    return L

marks = lambda red, when: {"at": [1, 1], "text": ["{##%s17%02x}█" % (red, i) for i in range(1, 41)], **when}
d = {
    "name": "Valley",
    "about": "A floating island in pixel art: a cabin, a water wheel, a river that falls off the edge. It keeps the PC's hours.",
    "colors": {
        "parch": "#EADBB8",
        "moss": "#8DAA5B",
        "bark": "#6E5442",
        "shade": "#5A4032",
        "ember": "#E58A3F",
        "ink": "#9A8F86",
        "river": "#7DB8C9",
        "plum": "#A496BD",
    },
    "splash": {
        "min": [120, 43],
        "cursor": 42,
        "layers": [marks("1a", WIDE), marks("1b", NARROW)] + layers(111, WIDE) + layers(69, NARROW),
    },
    "overlay": {
        "shader": "valley.hlsl",
        "images": ["scene.png", "behind.png", "depth.png", "palette.png"],
        "audio": True,
        "fps": 20,
        "state": 16,
        "params": {"PARCH": "parch", "EMBER": "ember", "BARK": "shade", "DIMC": "ink", "RIVER": "river", "WIND": 1, "BOB": 1, "HOUR": -1},
    },
}
if len(sys.argv) > 2:
    d["overlay"]["params"]["HOUR"] = float(sys.argv[2])
if len(sys.argv) > 3:
    d["overlay"]["params"]["DEMO"] = int(sys.argv[3])
open(os.path.join(OUT, "design.json"), "w", encoding="utf-8").write(json.dumps(d, indent=2, ensure_ascii=False) + "\n")
