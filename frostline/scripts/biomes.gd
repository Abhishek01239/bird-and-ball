class_name Biomes
## Static data for every dimension. World, atmosphere, props and the event director all read from here.
enum { FROZEN, CITY, FOREST, DESERT, OCEAN, ALIEN, EMBER }
const COUNT := 7
static var D: Array[Dictionary] = [
	{name="FROZEN MOUNTAINS", sub="The ice remembers", g="snow_02", r="lichen_rock", t="snow_03", gc=Color(.95,.98,1.05), rc=Color(.80,.84,.92), tc=Color(.92,.96,1.05), style=0, glow=Color.BLACK,
		top=Color(.13,.32,.66), hor=Color(.68,.80,.93), sun=Color(1,.93,.80), sun_e=1.15, sun_a=Vector2(-28,38), amb=Color(.62,.70,.86), amb_e=.62, fog=Color(.70,.80,.92), fd=.0032, clouds=.45, stars=0., aurora=0., planet=0., night=0.,
		yamp=1.0, water=0, wc=[Color(.35,.62,.8),Color(.75,.92,1)], amb_snd="amb_wind", weather="snow", accent=Color(.45,.85,1)},
	{name="NEON METROPOLIS", sub="Ten million windows", g="concrete_pavement", r="concrete_pavement", t="asphalt_02", gc=Color(.50,.50,.50), rc=Color(.5,.5,.5), tc=Color(.40,.40,.42), style=1, glow=Color.BLACK,
		top=Color(.10,.12,.34), hor=Color(.93,.50,.38), sun=Color(1,.62,.36), sun_e=1.1, sun_a=Vector2(-16,-52), amb=Color(.55,.50,.72), amb_e=.75, fog=Color(.66,.42,.46), fd=.0034, clouds=.5, stars=.15, aurora=0., planet=0., night=.75,
		yamp=.45, water=0, wc=[Color.BLACK,Color.BLACK], amb_snd="amb_city", weather="none", accent=Color(1,.35,.65)},
	{name="ANCIENT FOREST", sub="Something old is awake", g="forest_leaves_02", r="aerial_rocks_02", t="forest_ground_04", gc=Color(.46,.55,.38), rc=Color(.55,.56,.50), tc=Color(.55,.52,.46), style=2, glow=Color.BLACK,
		top=Color(.20,.42,.52), hor=Color(.78,.84,.58), sun=Color(1,.90,.60), sun_e=1.35, sun_a=Vector2(-34,32), amb=Color(.48,.62,.46), amb_e=.62, fog=Color(.56,.68,.48), fd=.0052, clouds=.3, stars=0., aurora=0., planet=0., night=.1,
		yamp=1.0, water=1, wc=[Color(.07,.13,.10),Color(.26,.34,.22)], amb_snd="amb_forest", weather="leaves", accent=Color(.65,1,.35)},
	{name="SHIFTING DUNES", sub="Watch the sand", g="aerial_sand", r="cliff_side", t="sand_01", gc=Color(.98,.80,.60), rc=Color(.64,.56,.50), tc=Color(.62,.52,.42), style=3, glow=Color.BLACK,
		top=Color(.16,.40,.66), hor=Color(.96,.78,.54), sun=Color(1,.86,.60), sun_e=1.6, sun_a=Vector2(-32,-36), amb=Color(.78,.64,.54), amb_e=.55, fog=Color(.92,.74,.52), fd=.0030, clouds=.15, stars=0., aurora=0., planet=0., night=0.,
		yamp=1.2, water=0, wc=[Color.BLACK,Color.BLACK], amb_snd="amb_wind", weather="sand", accent=Color(1,.75,.25)},
	{name="LEVIATHAN SEA", sub="It is deeper than you think", g="coast_sand_01", r="mossy_rock", t="weathered_planks", gc=Color(.70,.68,.62), rc=Color(.55,.54,.52), tc=Color(.78,.74,.68), style=4, glow=Color.BLACK,
		top=Color(.07,.30,.62), hor=Color(.62,.86,.92), sun=Color(1,.95,.82), sun_e=1.5, sun_a=Vector2(-42,22), amb=Color(.52,.72,.85), amb_e=.62, fog=Color(.60,.82,.90), fd=.0026, clouds=.6, stars=0., aurora=0., planet=0., night=0.,
		yamp=.12, water=2, wc=[Color(.03,.16,.24),Color(.22,.55,.56)], amb_snd="amb_ocean", weather="none", accent=Color(.2,.95,.9)},
	{name="XENO PLANET", sub="Gravity is a suggestion", g="aerial_ground_rock", r="aerial_ground_rock", t="gray_rocks", gc=Color(.48,.40,.52), rc=Color(.50,.42,.54), tc=Color(.34,.30,.38), style=5, glow=Color(.15,1,.85),
		top=Color(.05,.03,.20), hor=Color(.52,.20,.62), sun=Color(.72,.68,1), sun_e=1.15, sun_a=Vector2(-36,30), amb=Color(.52,.40,.86), amb_e=.80, fog=Color(.32,.15,.46), fd=.0036, clouds=.25, stars=1., aurora=.5, planet=1., night=.7,
		yamp=1.0, water=0, wc=[Color.BLACK,Color.BLACK], amb_snd="amb_alien", weather="spores", accent=Color(.3,1,.85)},
	{name="EMBER RIFT", sub="The planet's open wound", g="burned_ground_01", r="dark_rock", t="burned_ground_01", gc=Color(.26,.24,.24), rc=Color(.50,.48,.48), tc=Color(.22,.20,.20), style=6, glow=Color(1,.32,.05),
		top=Color(.10,.04,.06), hor=Color(.78,.24,.10), sun=Color(1,.55,.30), sun_e=1.15, sun_a=Vector2(-26,-24), amb=Color(.72,.40,.34), amb_e=.75, fog=Color(.42,.14,.09), fd=.0040, clouds=.7, stars=0., aurora=0., planet=0., night=.6,
		yamp=1.1, water=3, wc=[Color(.3,.02,0),Color(1,.3,0)], amb_snd="amb_ember", weather="embers", accent=Color(1,.45,.12)},
]
