# The Region: Gazetteer

Adopted 8 December 2026. David chose this map as the game's region. It was generated and then edited by hand in the Region Map Maker artifact (https://claude.ai/artifact/6eabtKmeJykXHFz3h6Um7t), which saves the full map as `map.json` (format `guild-region-map`, version 2). That file is the source of truth; this page is a readable copy for writers, taken from it on 8 December. If the two disagree, the map file wins.

Rules from `docs/design/regional-map-requirements.md` (draft 2) apply: a 64 by 64 grid, a cell is a quarter of a day on open ground, row 0 is the north edge, cells are written x, y. The guild and Thornwick are the cell 32, 32; the town's own places are in `data/places/`, not here. Distances below are as the crow flies; trip lengths come from the route a party walks.

**Two texts per place and area.** *Notes for writers* hold the truth and are never shown to the player. *What the old survey says* is what the clerk's map shows: from the start if the cell is charted or sketchy on the old survey, otherwise once the clerk learns of it. It holds no secrets and nothing that could go out of date.

## In numbers

- 87 places and 5 ways out of the region; 31 ways; 21 areas; 5 river crossings.
- Places by distance: 13 within a day, 20 between one and three days, 54 beyond three days.
- The old survey: 113 cells charted, 896 sketchy, 3,087 blank.
- Every region name in the game's cast, quests, staff and tutorial is on the map.

## Places

| Place | Kind | Cell | Days, way | Area | Survey | What the old survey says | Notes for writers |
|---|---|---|---|---|---|---|---|
| Morning Glory Ranch | farm | 33, 33 | 0.4 SE |  | charted | A ranch just south-east of town. |  |
| Traveler's Departure | cairn | 30, 32 | 0.5 W |  | charted | A cairn at the edge of town. Those leaving add a stone for luck. |  |
| Day Break Farm | farm | 33, 30 | 0.6 NE |  | charted | A farm on the north road, just outside the town. |  |
| Old Normak's Hill | landmark | 31, 34 | 0.6 SW |  | charted | A round hill just south-west of town, with a view of the whole valley. |  |
| Steve's Place | farm | 34, 31 | 0.6 NE |  | charted | A smallholding a short walk from town. |  |
| West Watch | tower | 34, 34 | 0.7 SE |  | charted | A watchtower east of the town. |  |
| Gothda's Rest | shrine | 35, 32 | 0.8 E |  | charted | A roadside shrine on the barrow road, where travellers stop to rest. |  |
| Crown Meadow Farm | farm | 29, 33 | 0.8 W |  | charted | A farm in the meadows west of town. |  |
| the Hennet bridge | bridge | 31, 29 | 0.8 N | the river Ash | charted | A stone bridge over the Ash at Hennet. A toll is taken. | The toll squabble between two families (q002). |
| Unearned Peace | abbey | 35, 34 | 0.9 SE |  | charted | A small abbey a short walk from town. |  |
| Hennet Watch | tower | 29, 30 | 0.9 NW |  | charted | A watchtower near Hennet. |  |
| Wayward's Lee | cave | 30, 35 | 0.9 SW |  | charted | A shallow cave in the lee of a bank. Drovers shelter here. |  |
| Farmer's Joy | cairn | 34, 29 | 0.9 NE |  | charted | A boundary cairn among the farms north-east of town. |  |
| South Watch | tower | 31, 36 | 1.0 S |  | charted | The watchtower on the south side of town. |  |
| Newton's Barrow | tomb | 36, 31 | 1.0 E |  | charted | A low grassy barrow beside the barrow road, opened long ago. |  |
| Fielddale Camp | camp | 35, 29 | 1.1 NE |  | charted | A camp for farm hands and seasonal workers. | Camp for farm hands and seasonal workers |
| the old quarry and proving ground | camp | 30, 36 | 1.1 SW | Lunennora Wood | charted | The old quarry, and the guild's proving ground beside it. | Where Thava Sorn runs the exams, just outside Thornwick. |
| Hennet | village | 29, 28 | 1.2 NW |  | charted | A carters' village at the Hennet bridge. |  |
| Dogwood Pastures | farm | 34, 27 | 1.3 N |  | charted | Grazing land north of town, along Dog Wood Way. |  |
| Forgotten Rook | cave | 34, 37 | 1.3 S | Lunennora Wood | charted | A cave in the wood south of town, much used by rooks. |  |
| Eastern Watch | tower | 26, 31 | 1.5 W |  | sketchy | A watchtower on the river way, just west of the town. |  |
| River Watch | tower | 36, 26 | 1.8 NE |  | sketchy | A watchtower over the river north-east of town. |  |
| Upper Hennet | hamlet | 28, 26 | 1.8 NW |  | sketchy | Goat farms on the slope above Hennet. |  |
| Wendle | hamlet | 26, 36 | 1.8 SW | Bren Ferry | sketchy | A hamlet in the woods, a walk out of town. | A walk out of town. Corporal Hay's mother lives here; Dunmore visits every month. |
| Marshle Conquest | ruin | 37, 39 | 2.2 SE | Suftham Marsh | sketchy | Ruins half sunk in Suftham Marsh. |  |
| Brindle | village | 31, 23 | 2.3 N |  | sketchy | A sheep village on the north road. Fair held every autumn. |  |
| Wellspring | village | 23, 34 | 2.3 W |  | sketchy | A village round a spring that has never been known to fail, on the river way. |  |
| Openshaw's Ranch | farm | 26, 40 | 2.5 SW |  | sketchy | The Openshaw family's horse and cattle ranch. |  |
| Kell | village | 42, 30 | 2.5 E |  | sketchy | A market village on the toll road. The caravans stop here to water. |  |
| the barrow on Gallows Hill | tomb | 43, 33 | 2.8 E | Charmed Wastes | sketchy | An ancient barrow on the crown of Gallows Hill. | Something lives in it and has started coming out at night (q033). |
| Ashcombe's Folly | ruin | 33, 21 | 2.8 N |  | sketchy | A tower begun by an earlier Lord Ashcombe and never finished. |  |
| Lord Ashcombe's house | manor | 35, 21 | 2.9 N |  | sketchy | Lord Ashcombe's house, in the woods north of town. | The masquerade and the letters in a hand nobody knows (q038). |
| Broken Statue | landmark | 25, 23 | 2.9 NW |  | sketchy | A broken statue beside the Brindle road. Nobody remembers whose. | Added as a landmark so lost parties have something to recognise along the road. |
| Totally Not A Goblin Hideout | cave | 40, 41 | 3.0 SE | Dark Forest | sketchy | A cave in the Dark Forest. Locals give it a wide berth. |  |
| the Black Bridge | bridge | 44, 26 | 3.4 NE | the river Ash | sketchy | A bridge of black stone on the toll road. A toll is taken. | Two troll clans both claim its toll (q034). |
| Lord Fennick's tomb | tomb | 44, 41 | 3.8 SE | Dark Forest | sketchy | The tomb of Lord Fennick, sealed since the plague years. | Full of old traps and, they say, some silver (q023). |
| Westcombe | village | 28, 17 | 3.9 N |  | sketchy | A farming village in the combe off the north road. | Farms, a house full of children, and the scarecrow that wanders (q010). |
| That one funny looking tree | landmark | 28, 47 | 3.9 S |  | sketchy | An oddly twisted tree beside the low road. Hard to miss. | Added as a landmark so lost parties have something to recognise along the road. |
| the cairn on the old salt road | cairn | 16, 32 | 4.0 W |  | sketchy | A waymark cairn beside the old salt road. | Lights on the road after dusk (tutorial). |
| Ashington Watch | tower | 19, 22 | 4.1 NW |  | sketchy | A stone watchtower on the heights west of Brindle. |  |
| St Aldo's | abbey | 48, 37 | 4.2 E |  | sketchy | A monastery on the barrow road, with crypts beneath. | Ghouls in the low crypt, and the old monks' traps still work (q027). |
| Marsh End | hamlet | 36, 51 | 4.9 S |  | blank | A ferry and a few houses where the low road meets Sallow Fen. | A ferry at the edge of Sallow Fen; Mags Reedy has seen the wisps (q020). |
| Road Marker 1 | landmark | 21, 48 | 4.9 SW |  | blank | A waymark stone on the drove road, in the woods. | Added as a landmark so lost parties have something to recognise along the road. |
| Hollin | village | 17, 19 | 5.0 NW | Hollin Moor | blank | A village on the edge of Hollin Moor. Herbs may be had here. | Home of Mother Ilse, the herb-woman. Edda ended a forty-year quarrel over a grave plot here. |
| Pellow | village | 31, 11 | 5.3 N |  | blank | A parish village on the north road, with an old tithe barn. | A parish with an old tithe barn; its new graves dig themselves up (q022). |
| the Kestrel mine | mine | 51, 23 | 5.3 NE |  | blank | The Kestrel family's mine, up the old mine track. | A young dragon has nested in it (q044). |
| Mossback Hollow | landmark | 14, 21 | 5.3 NW | Ashen Wood | blank | A damp hollow in Ashen Wood where greyleaf grows. | Greyleaf grows here; the charcoal burners stopped going (q005). |
| Briar Glen Co. Lead Mine | mine | 53, 28 | 5.3 E |  | blank | Lead workings of the Briar Glen Company. |  |
| Coldwater | hamlet | 12, 24 | 5.4 W |  | blank | A hamlet of charcoal burners and fisherfolk between the Thornwood and the great lake. |  |
| Lewes | farm | 12, 40 | 5.4 W |  | blank | An outlying farm in the western hills. |  |
| Road marker 2 | landmark | 50, 20 | 5.4 NE |  | blank | A waymark stone on the toll road where it runs through the forest. | Added as a landmark so lost parties have something to recognise along the road. |
| the ruined abbey | abbey | 50, 45 | 5.6 SE |  | blank | A ruined abbey on the barrow road. A few brothers still keep it. | The Pale Mother's choir sings here every night (q048). |
| Sallow | village | 27, 54 | 5.6 S |  | blank | A village on a small lake south of town, with an alehouse. |  |
| Gull Cove | village | 10, 27 | 5.6 W |  | blank | A harbour on the great lake, with a harbourmaster. | A harbour on the great lake with a harbourmaster, and smugglers (q025). |
| Road Marker B | landmark | 9, 32 | 5.8 W |  | blank | A waymark stone on the old salt road, in the woods west of the river. | Added as a landmark so lost parties have something to recognise along the road. |
| Wintervale Iron Mine | mine | 19, 13 | 5.8 NW | the Coldwater hills | blank | Iron workings in the Coldwater hills. |  |
| Briar Glen Co. Copper Mine | mine | 55, 30 | 5.8 E |  | blank | Copper workings of the Briar Glen Company. |  |
| the smugglers' cove | cove | 9, 28 | 5.8 W |  | blank | A sheltered cove on the great lake, below Gull Cove. | Strung with tripwires; the reeve looks the other way (q025). |
| Highmoor | village | 13, 46 | 5.9 SW | the moor at Highmoor | blank | Hill farms at the edge of the moor. | Hill farms; raiders out of the moor have burned two of them (q031). |
| Wardens' End | hamlet | 26, 9 | 5.9 N |  | blank | A farming hamlet below Wardens' Cairn. | A farming hamlet under Wardens' Cairn (q016). |
| Holloway House | manor | 35, 8 | 6.0 N |  | blank | The house of the Holloway family, in the woods off the north road. | The lady has not been seen by daylight in a year (q043). |
| the hill shrine | shrine | 9, 40 | 6.1 W |  | blank | A shrine in the western hills, served by the hill parishes. | Its roof came down after a storm; the old warding mechanism may still work (q017). |
| the border office | fort | 12, 18 | 6.1 NW |  | blank | The border office on the edge of the Thornwood, where the treaty is kept. | Marshal Teague keeps the Thornwood treaty here (q045). |
| Lower Wend | village | 16, 52 | 6.4 SW |  | blank | A mill village on the Wend, in the south-west. | Ferrow's Mill stands here on the Wend; Tamsin's family home, about six days' walk south-west of Thornwick. |
| the Sandfall | landmark | 57, 23 | 6.6 E |  | blank | A dry basin of scree and blown sand high in the eastern mountains. Nothing grows. | The sand wyrm's ground until the dragon drives it out in the fifth month of the first plot (The Drive). Added 8 December. |
| Keith's Contribution | cairn | 54, 17 | 6.7 NE |  | blank | A large cairn in the hills beside the toll road. | Added as a landmark so lost parties have something to recognise along the road. |
| Farmborough Watch | tower | 22, 7 | 6.7 N |  | blank | A watchtower on the mountains' northern shoulder. |  |
| Floodles Tree | landmark | 32, 5 | 6.8 N |  | blank | A great lone tree beside the north road, far out toward the march. |  |
| the Ashwell mine | mine | 16, 10 | 6.8 NW |  | blank | A mine in the mountains, said to be wet in its lower galleries. | Flooded galleries where three of Hugh's adventurers died. |
| Wardens' Cairn | cairn | 24, 6 | 6.8 N |  | blank | A great cairn on the hills above Wardens' End. | Lights on it every night this month (q016). |
| Lady Ambry's house | manor | 28, 5 | 6.8 N |  | blank | The seat of Lady Ambry, near the head of the north road. | Her steward keeps losing hats to the polite bandit of the north road (q013). |
| Silverkeep | town | 54, 50 | 7.1 SE |  | blank | A walled market town in the south-east, on its own lake. |  |
| the high pasture | landmark | 10, 50 | 7.1 SW |  | blank | Summer grazing high in the western hills. | The wyvern calf takes sheep from here (q029). |
| the lake priory | abbey | 37, 60 | 7.1 S |  | blank | A priory on the shore of the southern lake. | Its brothers want their relics back from the drowned chapel (q036). |
| the old signal tower | tower | 57, 46 | 7.2 SE |  | blank | An old signal tower on the ridge, no longer kept. | A necromancer has taken it; the dead of three villages are missing (q040). |
| Cray's Fen | village | 43, 5 | 7.3 N | the Gloamwood | blank | Reed cutters' village in the fen within the Gloamwood. Hard to reach. | Reed cutters, and the Lady under the Fen (Nessa). |
| the abbey at Corrow | abbey | 3, 37 | 7.4 W | the gull cliffs | blank | The abbey at Corrow, on the gull cliffs. | Along the gull cliffs; where the bishop's letter goes (q019). |
| the drowned chapel | chapel | 39, 61 | 7.5 S |  | blank | A chapel lost when the lake rose. Its roof shows in dry autumns. | Under the lake; its roof shows when the water drops in autumn (q036). |
| Bellbroke Citadel | tower | 60, 43 | 7.5 E |  | blank | A walled citadel on the eastern plain. |  |
| Backton Tower | tower | 6, 48 | 7.6 SW |  | blank | A tower guarding the approach to the south-western hills. |  |
| the high pass | pass | 4, 45 | 7.7 SW |  | blank | The pass over the south-western mountains. Drovers use it. | A manticore has closed it; the drovers cannot cross (q041). |
| to the city | exit | 32, 0 | 8.0 N | the northern march | blank | The north road goes on to the city. | Where the fletcher in q024 buys griffin feathers. |
| to Saltmarch | exit | 0, 35 | 8.0 W |  | blank | The old salt road goes on to Saltmarch and the coast. | The coast. Maren, Corvin and Edda came from the Saltmarch hall. |
| Harrow Fort | fort | 22, 1 | 8.1 N | the northern march | blank | A border fort on the northern march. | Hob's old border fort on the northern march, now given up. |
| the Glass Monastery | abbey | 1, 46 | 8.5 SW |  | blank | A monastery beyond the high pass, known for its glass. | Over the high pass (q028). |
| Brack Ford | fort | 12, 4 | 8.6 NW |  | blank | A fortified gate at the ford, on the old border. | A gate held through two sieges (Dunmore, Margery). |
| Fallow Ford | hamlet | 57, 56 | 8.7 SE |  | blank | A shepherds' hamlet at the ford on the Kell road. | Shepherds paying an ogre's toll a sheep at a time (q026). |
| Calder Crag | crag | 4, 53 | 8.8 SW |  | blank | A high crag in the south-western mountains. Griffins once nested here. | An old griffin nest, empty for years, mostly (q024). |
| to Carrow | exit | 63, 14 | 9.0 NE |  | blank | The toll road goes on to Carrow, seat of the regional Chapter. | The seat of the regional Chapter; the visiting examiner rides in this way. |
| Sky Watch | tower | 5, 56 | 9.0 SW |  | blank | A watchtower high in the south-western mountains. |  |
| to the western forests | exit | 0, 12 | 9.4 NW | the Thornwood | blank | Beyond the Thornwood lie the western forests. | Isaura's home, beyond the Thornwood. |
| to the Three Sisters hills | exit | 54, 63 | 9.5 SE |  | blank | The Kell road goes on south to the Three Sisters hills. | Mirabel's gnome warren. |

## Ways

| Way | Kind | Cells | From | To |
|---|---|---|---|---|
| the north road | road | 33 | Thornwick | to the city |
| the Hennet road | road | 8 | Thornwick | Upper Hennet |
| the Brindle road | road | 13 | Brindle | Ashington Watch |
| the river way | road | 23 | Thornwick | Gull Cove |
| the Fenn road | road | 33 | Thornwick | the border office |
| the low road | path | 39 | Thornwick | Marsh End |
| the marsh path | trail | 11 | Marsh End | the lake priory |
| the barrow road | road | 33 | Thornwick | the old signal tower |
| the toll road | road | 37 | Thornwick | to Carrow |
| the Kell road | road | 40 | Kell | to the Three Sisters hills |
| the old mine track | trail | 13 | Kell | the Kestrel mine |
| the old salt road | road | 33 | Thornwick | to Saltmarch |
| the drove road | path | 32 | Thornwick | 18, 48 |
| the hill path | path | 48 | Thornwick | the Glass Monastery |
| Dog Wood Way | path | 3 | Dogwood Pastures | Day Break Farm |
| the way to Forgotten Rook | trail | 5 | Gothda's Rest | Forgotten Rook |
| the way to Wardens' End | path | 5 | Pellow | Wardens' End |
| the way to Farmborough Watch | trail | 5 | Wardens' End | Farmborough Watch |
| the way to Lower Wend | path | 5 | 18, 48 | Lower Wend |
| the way to Lord Fennick's tomb | trail | 6 | St Aldo's | Lord Fennick's tomb |
| the way to Holloway House | path | 5 | 31, 8 | Holloway House |
| the way to Lord Ashcombe's house | path | 5 | Brindle | Lord Ashcombe's house |
| the way to the old quarry and proving ground | trail | 5 | Crown Meadow Farm | the old quarry and proving ground |
| the way to the high pasture | trail | 5 | Backton Tower | the high pasture |
| the way to Briar Glen Co. Lead Mine | trail | 7 | the Kestrel mine | Briar Glen Co. Lead Mine |
| the way to Wintervale Iron Mine | trail | 6 | Hollin | Wintervale Iron Mine |
| the way to the hill shrine | trail | 8 | Highmoor | the hill shrine |
| the way to Sky Watch | trail | 7 | the high pasture | Sky Watch |
| the way to Harrow Fort | path | 7 | Farmborough Watch | Harrow Fort |
| the way to Cray's Fen | path | 9 | Holloway House | Cray's Fen |
| the way to Brack Ford | path | 11 | Harrow Fort | Brack Ford |

Crossings: 44, 26 bridge; 51, 27 ford; 31, 28 bridge; 31, 29 bridge; 56, 56 ford.

## Areas

| Area | Kind | Danger | Cells | What the old survey says | Notes for writers |
|---|---|---|---|---|---|
| the Thornwood | forest | C | 156 | Old forest held by the elves under the border treaty. Do not enter without leave. | Elf country under the border treaty (q045). Garrick walked it alone for ten days; Coldwater sits on its edge. |
| the Gloamwood | forest | C | 265 | Deep, dark forest north-east of town. Few paths. | Deep forest. Corvin says he led a party out of it when the guide lost his nerve. |
| Cray's Fen | fen | C | 21 | Reed beds deep in the Gloamwood. | Reed beds deep in the Gloamwood; the Lady under the Fen (Nessa). |
| Sallow Fen | fen | D | 89 | Wide fen south of town. Keep to the marsh path. | The witch of Sallow Fen (q030); the wisps on the marsh path (q020). |
| Ashen Wood | wood | E | 25 | Woodland north-west of town, worked by charcoal burners. | A boar with tusks like sickles (q018). |
| Hollin Moor | moor | D | 24 | Rough moor round Hollin. Old barrows. | Nessa sat up three nights by a whispering barrow here. |
| the moor at Highmoor | moor | D | 49 | Open moor above the hill farms of Highmoor. | Raiders come out of it fast and at night, with howling before each attack (q031). |
| the Brindle tops | hills | F | 21 | High sheep grazing west of Brindle. | Bram kept old Tobiah Marle's flock up here for seven years. |
| the Coldwater hills | hills | C | 26 | Hills north of Coldwater, with iron workings. | Something with wings, and a week of smoke (q047). |
| the gull cliffs | coast | E | 28 | Cliffs above the western shore, with the road to Corrow. | The road to Corrow runs along them (q019). |
| the northern march | march | C | 70 | The old border country along the north edge of the region. | The old border country; Harrow Fort was given up when the militia stood down. |
| the Westdowns | downs | F | 72 | Open grassland south-west of town. Drovers' country. | Open grazing; the drove road comes out here every week. |
| the river Ash | river | F | 63 | The river that runs through Thornwick, past the docks and the Lower Quay. | Runs through Thornwick past the docks and the Lower Quay. |
| Lonely Musclewood Woodland | wood | E | 22 | A small wood close to town. |  |
| Bren Ferry | wood | F | 19 | Woods by the old Bren ferry crossing. |  |
| Lunennora Wood | wood | F | 28 | Woodland south of town, round the old quarry. |  |
| Huge Covert | wood | F | 62 | Thick covert east of town. Game is plentiful. |  |
| Charmed Wastes | hills | F | 23 | Bare hills east of town, round Gallows Hill. Little grows. |  |
| Suftham Marsh | marsh | F | 13 | A marsh south of town, with old ruins in it. |  |
| Questfields | marsh | E | 31 | Wet ground east of town. |  |
| Dark Forest | forest | D | 89 | Dense forest south-east of town. |  |

Danger ranks are the base danger of an area's cells before quests and plots add to it. Approved by David on 8 December.

## Decided since adoption (8 December)

- **Longer trips stand.** Many quest places sit three to six days out where their slips say one to three; trip length comes from the map.
- **Lower Wend is on the Wend,** the south-western river, about six days' walk south-west. Tamsin's backstory changes to match (requirements, RGN-8). The river Ash is Thornwick's own river.
- **The drowned chapel** sits in a lake on purpose.
- Still open: the seasons' effects (proposal in the requirements, section 15.1), and how close a lost party must be to find a site.

## The land

Terrain by row, north at the top: p plains, a farmland, f forest, d deep forest, h hills, m mountains, s marsh, r river, l lake, u ruins.

```
    0000000000111111111122222222223333333333444444444455555555556666
    0123456789012345678901234567890123456789012345678901234567890123
 0  fddssssssssflllpppppppppppppppppfffffddddsssddffffffffpffddddhhh
 1  fddsssssssdfrppppppppppppppppppppffffdddsssssdfddffffppffffdddhd
 2  dddsssssdddfrppppppppppuppppppppppfffdddsssssdddddfdffffdfffdddh
 3  ddddsdsdddfrrpppppppppppppppppppppfffddddssssdddddffffffdffddddh
 4  dddddddddffrfpppppppphhppppppppppppfdddddsssddsdddfffffdufdddddd
 5  dddddddddffrfpppppphhhhhhppppppppppfddddddsdddddddfffffddfffdddd
 6  dddddddddffrfhhhhphhhhmmhhpppppppppffddddddddddddddffffdffffdddd
 7  ddddddddffrrhhhhhhhhmmmhhhhppppppppffddddddddddddddfdffffffffddd
 8  dddddddddfrhhhmmmhhhmmmmhhhfpppppppffdddddddddddddddddddfppfffdd
 9  ddddddddddrhhhmmmmmmmmmmmmhhhppppppfffdddddddddddddddddffppppfff
10  ddddddddddrdhmmmmmmmmmmmmhhhfpppppffffdddddddddduddddddfffppffff
11  ddddddddddrhhmmmmmmmmhhhhhhffppppfffffdddddddddddddddddfffffffff
12  ddddddddddrhhmmmmmmmmhhhhffffpppppffffddddddddddddddddfffffpffff
13  ddddddddhdrhmmmmhhmhhhhffffppppppppfffddddsdddddddddddfffppfpfff
14  dddddddhhprphmmmhhhhdddfffpppppppppfffdddssdddddffddddffppppphhf
15  dddddddhhprphmmhhdhhddffffpppppppppffddddssdddddfffdffffhpphhhhd
16  ddddddddddrhhhhhhdddddfffpppppppphhffdddddddddddfffffffhhhupphhd
17  ddddddddddrdhhhhhddddhfffppppppphhhhhdddddddddddffffpphhhhhphhhd
18  dddddddddrrddhhhhfhhhhhhpppppppppphhhdddddddddddffffphhhhhhhhhhf
19  sdssssssrrddddhdhhhhhhhhppppppppppphffdddddddddddfffhhmmhhhhhhhf
20  ssssssssrsdddffffhhhhhhppppppppppppfffddddddddddffddhmmmmmmhhhhf
21  ssssssssrsdfffffhhhmmhhppppppppppupfffffddduddhdddhhhmmmmmmmmmhd
22  ssssssffrfffffffhmmmhhppppppppppppffffffffffhhhhhhhhhmmmmmmmmhhd
23  lllllllllfffffffhmmhhhpppppppppppfffffffffhfhhhmhhhhmmmmmmmmmhhd
24  llllllllllfppfppphhmhhhppppppppppfffffpppppfhhhhhhhhmmmmmmmmmmhd
25  llllllllllrrppppppphmhhhpppppppppffrrrrrrrrrrhhhhhhhmmmmmmmmmhhd
26  llllllllllprrpppffffhhhppppppppprrrrpppppppfrrhhdddhrrrrmmmmmhdd
27  llllllllllpprpppfffffhhppppppappraaapppffppfhrrrrrrrrmmmmmmhhhdd
28  lllllllllppprrrpfffffhhpppppaaarraaffffffppfphhffddhhhmmmmmhhddd
29  lllllfflrpppprrrrpfffhhfffrrrrrrapppffffpppphhhffddhhhhmmmmhhfdd
30  llllssfrrrrrrppprppffsrrrrrpaaaaaaaaapfffppphhhffdddhhhhhhhhddfd
31  sllssdpppppppppprrpfssrfffpaaaaaaaaappfffppphhhffddddhhhhhhdddfd
32  sssssdfppfppppppprrrrrrpfffaaaaaaaappfffffhhhffffdddddddddddddfd
33  ssssddfffffpppppppffffpppfffaaaaaaappffffhhhhffffffffdddddddddff
34  ddddddfffffpppppppffffpppffffaahaappfffffhhhffffddffffddddffffdf
35  dddddddffffppppppppffpppppffffpppppfffffffhfffffddffffdddffffddd
36  dhhhddddfffppppppppffpppppffpffpffffsffffffffffffffffuffffffdsss
37  hhhhhhdhfffpppppppppppppppppfffffffssfffffffffffffffffffffpfdsss
38  mmmmmhhhhffppppppppppppppppppppffffssfffdddddfffdfffffffffpffdss
39  mmmmmmhhhhphhhpppppppppphhppppppffffsussdddddssssddffffffffpffds
40  mmmmmmmhhhpapappppppppphhhppppppffffssssdddddssssssfsffffffffffs
41  mmmmmmmmhhhpapppppppppphhhhpppppppfffddddddddssssssdddfffffffffs
42  mmmmmmmmhhfpfpppppppppphhhhhhhpppffffddddddddsssssfffffffffffffs
43  mmmmmmmmhhfffhppppppppphhhhhhhhppfffdddddddddsssssffffffffffppfs
44  hmmmmmmmhhfffpppppppppppphhhhhppppffdddddddddddssssfffffffffppfd
45  hhmhhmmhhppfpppppppppppppppphpphhpfffdddddddddfsffffffffffffffdd
46  hhhhhhhhppppppppppppppppppppppphhhfffffdddddddffffpppppppfffuffd
47  dhhhhhhffpppppppppppppppppppppppphppfffddddddffffppppppppppppfff
48  dhhhhfhffhpppppfffffffpppppppppppppffffddddfdfffffppppaplllppfff
49  fhhhhfpphhhhhphfffffffpppppppppppppffffdddddffffffpppaapllllpppf
50  fhhhhpppphhhhpfffffffffppppppppppppfffsssddddfssfpppaapaplpppppf
51  hhhhhhpphhhhhrpfffffffppppppppppppppfsssssddsssffppppaaapllpppff
52  hhmmhhhhhhhhhrrppppffpppppppppppppppfsssssssssffpppppaapprpfffff
53  hmmmmmhhhhuhhhrrrrrrppppppppppppppppfssssssssssfppppppppprpfffff
54  hhmmmmmhmhhhhphpppprrrrppplpppppppppfssssssssssffppppppprrpfffff
55  hmmmmmmmmhhhhppppppppprrrrllpppppppffssssssssssfffpppppprppffdff
56  hmmmmmmmmhhhhppppppppppppppppppppppfdssssssssssdffppppprrpppfddd
57  hmmmmmmmmhhhhppppppppppppppppffpppppfssssssssssdfppppprrppppfddd
58  hhmmmmmmhhhppppppppppppppppppffpppppfssssssssdffpppppprpppffffdd
59  hhhmmmhhhhhpppppppppppppppppfffppppppfssssssffpppppppprppffdffdd
60  fhhhhhhhhhpppppppppppppffppfffppppppppsllsfsfppppppprrrppffdffdd
61  ffppphhhhhppppfppppppppfffffffpppppppffllffffppppprrrppppffddddd
62  fppppphhhpppppfppppppppffddffppppppppfffllsffpppffrfpppppfffdddd
63  ffppppppppppppffppppppfffddffppppppppfffflsfppppfflffppppfffdddd
```
