class_name Looks
## Time of day and weather. Every look is one captured sky; its real sun position drives light and shadow.
## az = where the sun stands (0 = straight ahead, + = right). e = sky brightness, sun_e = sunlight, amb = image-based light.
const BASE := {sky="clouds", az=60., sun=Color(1, .95, .86), sun_e=2.3, e=1.15, amb=1.0, tint=Color(1, 1, 1), fd=.0022, veil=0., night=0., wet=0., snowfall=0., stars=0., aurora=0., planet=0., wind=1., weather="", w=0., light=0., disc=1., el=0., haze=Color(1, 1, 1), birds=1., hzk=1.}
const L := {
	noon = {},
	bright = {sky="table1", az=48., sun=Color(1, .93, .80), sun_e=2.4, e=1.0, fd=.0017},
	clearing = {sky="table2", az=-52., sun=Color(1, .90, .74), sun_e=2.4, e=1.0, fd=.0018, wind=1.3},
	morning = {sky="morning", az=-30., el=15., sun=Color(1, .76, .52), sun_e=2.1, e=1.35, amb=1.05, fd=.0034},
	golden = {sky="sunset", az=34., el=13., sun=Color(1, .68, .38), sun_e=2.4, e=1.25, amb=1.1, fd=.0030},
	sunset = {sky="belfast", az=-16., el=10., sun=Color(1, .60, .38), sun_e=1.8, e=1.0, amb=1.25, fd=.0024},
	ember_sun = {sky="industrial", az=14., el=10., sun=Color(1, .55, .30), sun_e=2.0, e=1.3, amb=1.1, fd=.0026},
	afternoon = {sky="waste", az=52., el=26., sun=Color(1, .88, .68), sun_e=2.4, e=1.3, fd=.0024},
	evening = {sky="evening", az=-40., el=20., sun=Color(1, .82, .60), sun_e=2.1, e=1.3, fd=.0026},
	night = {sky="moon", az=-24., el=26., sun=Color(.62, .74, 1), sun_e=.62, e=.30, amb=1.5, tint=Color(.62, .78, 1.1), fd=.0030, night=1., stars=.8, disc=.35, birds=0.},
	citynight = {sky="dusk", az=20., el=20., sun=Color(.62, .68, 1), sun_e=.35, e=.24, amb=1.9, tint=Color(.72, .85, 1.2), fd=.0030, night=1., stars=.25, wet=.85, disc=0., birds=0.},
	storm = {sky="overcast", az=40., el=40., sun=Color(.75, .82, .92), sun_e=.55, e=.62, amb=1.15, tint=Color(.88, .96, 1.05), fd=.0052, wet=1., wind=2.4, weather="rain", w=1., light=1., disc=0., night=.35, birds=0.},
	blizzard = {sky="white", az=30., el=40., sun=Color(.9, .94, 1), sun_e=.7, e=.95, amb=1.0, tint=Color(.95, 1, 1.05), fd=.0098, veil=.35, snowfall=.75, wind=2.6, weather="snow", w=1., disc=0., birds=0.},
	mist = {sky="mist", az=-28., el=30., sun=Color(1, .94, .82), sun_e=1.0, e=1.05, amb=1.0, fd=.0105, veil=.3, disc=0., wind=.6},
	xeno = {sky="dusk", az=42., el=24., sun=Color(1, .78, .72), sun_e=1.9, e=.80, amb=1.3, hzk=.6, tint=Color(.86, .78, 1.08), fd=.0026, stars=.8, aurora=.35, planet=1., night=.55, birds=0., disc=.6},
	xeno_night = {sky="moon", az=-38., el=28., sun=Color(.70, .92, 1), sun_e=1.1, e=.42, amb=1.5, tint=Color(.55, .95, 1.05), fd=.0032, stars=1., aurora=1., planet=1., night=.9, birds=0., disc=.3},
	inferno = {sky="belfast", az=-14., el=13., sun=Color(1, .46, .22), sun_e=1.5, e=.40, amb=1.6, hzk=.42, tint=Color(1.0, .66, .50), fd=.0036, veil=.0, night=.5, birds=0., wind=1.5},
	ashfall = {sky="overcast", az=30., el=30., sun=Color(1, .62, .42), sun_e=1.0, e=.40, amb=1.5, hzk=.55, tint=Color(1.05, .70, .56), fd=.0068, veil=.15, night=.6, light=.35, disc=0., birds=0., wind=1.8},
}
## what each dimension can look like; the first entry opens a run
const OF := [
	["bright", "morning", "blizzard", "golden", "night", "clearing"],
	["sunset", "citynight", "noon", "storm", "ember_sun"],
	["mist", "afternoon", "golden", "storm", "noon", "morning"],
	["afternoon", "golden", "ember_sun", "noon", "night"],
	["clearing", "noon", "storm", "evening", "morning"],
	["xeno", "xeno_night"],
	["inferno", "ashfall"]]

static var cache := {}
static func of(n: String) -> Dictionary:
	if not cache.has(n):
		var d := BASE.duplicate()
		d.merge(L[n], true)
		var k: Dictionary = ScanIndex.SKY[d.sky]
		d.ra = (k.az - d.az) / 360.
		if d.el <= 0.:
			d.el = maxf(k.el, 10.)
		var c := Vector3.ZERO
		for i in range(-3, 4):
			var h: Array = k.hor[posmod(int(floorf(d.ra * 32.)) + i, 32)]
			c += Vector3(h[0], h[1], h[2]) / 7.
		d.hz = Color(minf(c.x, 1.1) * d.tint.r, minf(c.y, 1.1) * d.tint.g, minf(c.z, 1.1) * d.tint.b) * d.e
		var lum: float = d.hz.get_luminance()
		d.hz = d.hz * minf(1., .60 / maxf(lum, .01)) * d.hzk
		d.top = Color(k.zen[0] * d.tint.r, k.zen[1] * d.tint.g, k.zen[2] * d.tint.b) * d.e
		var a := deg_to_rad(d.az)
		var e := deg_to_rad(d.el)
		d.dir = Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e))
		cache[n] = d
	return cache[n]
