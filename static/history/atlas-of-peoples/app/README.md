# Atlas of Peoples

An interactive world map of peoples, empires and migrations from 123,000 BC to today, with four reading levels.
It is a static page: open `index.html` from a web server. There is no build step.

The page about it, with its limits and sources, is at https://teddyrookbook.com/history/atlas-of-peoples/

## Files

| Path | What it is |
|---|---|
| `index.html` | The page: layout, styles and all the code |
| `content/groups.js` | 56 curated groups (which map names belong together, color, summary) and the 26 migrations |
| `content/extra.js` | Reading levels, child-level text, key moments, why-it-ended notes, "Meanwhile" facts, event pins, trade routes, voyages, slave-trade routes, the slavery section, population table, glossary |
| `content/places.js` | All map pins: ancient places (`tools/places.txt`) and the other pin layers, cities, wonders, inventions, crops, scripts, battles, landfalls, volcanoes, wrecks, trade goods, earliest people (`tools/pins.txt`). Built by `node tools/prep-places.mjs`, which also reads `unesco.txt`, `site-links.json` and `big-cities.json`; edit those files |
| `content/ring.js` | The Antarctic ring layer: the ring, its places and their distances. Built by `tools/prep-ring.py`, which also runs the test of chance quoted in the panel |
| `data/finds.json` | The "dated finds" layer: 1-degree squares with radiocarbon dates, per time bin. Built by `tools/prep-finds.py` |
| `data/catalog.json` | Every group name and its area in each of the 59 maps (drives search, charts and the quiz) |
| `data/lo/`, `data/hi/` | The 59 border maps at low detail (world view) and high detail (loaded when zoomed in) |
| `data/modern.json`, `data/countries.json` | Today's borders, and sample points used for "Today this land is in" |
| `data/terrain.json`, `data/regions.json`, `img/relief.jpg` | Rivers and lakes, names of mountains, deserts and plains, hillshade image |
| `data/deep.json` | Ocean deeper than 200 m (used to draw Ice Age coasts) |
| `vendor/` | d3 7.9.0 and topojson 3.0.2 |
| `tools/` | The scripts that built the data from the original files, and `validate.mjs` |

After any edit to `content/`, run `node tools/validate.mjs`.

## Licenses and credits

- **Historical borders** (`data/lo`, `data/hi`, `data/catalog.json`): derived from
  [historical-basemaps](https://github.com/aourednik/historical-basemaps) by André Ourednik and contributors,
  licensed under the **GNU General Public License, version 3** (https://www.gnu.org/licenses/gpl-3.0.html).
  These derived files remain under GPL-3.0. The scripts in `tools/` are the ones that produced them: they simplify
  the shapes, convert them to TopoJSON and total the areas.
- **Dated finds** (`data/finds.json`): derived from [p3k14c](https://www.p3k14c.org/) version 2022.06 (Bird and others, *Scientific Data* 9, 2022), data CC0, with the IntCal20 calibration curve (Reimer and others, 2020).
- **Rivers, lakes, region names, today's borders, sea depth**: [Natural Earth](https://www.naturalearthdata.com/),
  public domain (borders through the `world-atlas` package).
- **Relief image**: computed from the elevation picture shipped with the `three-globe` package (MIT license).
- **d3** and **topojson**: ISC license, © Mike Bostock.
