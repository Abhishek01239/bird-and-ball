#!/usr/bin/env python3
"""Looks inside a finished .aab and at the owner's settings, and says what still stands between it and an upload.
   python3 tools/check_release.py build/FrostlineFloodRush.aab
Exit code 0 only when nothing is missing. It cannot judge Play Console answers or policy: see docs/google-play-release-checklist.md."""
import configparser, re, struct, subprocess, sys, zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TARGET = 36
FAMILIES_OK = "25.5.0"  # see docs/target-audience-checklist.md
ALLOWED = {
    "android.permission.INTERNET", "android.permission.ACCESS_NETWORK_STATE", "android.permission.VIBRATE",
    "android.permission.WAKE_LOCK", "android.permission.FOREGROUND_SERVICE",
    "com.google.android.gms.permission.AD_ID"}
bad = 0


def say(ok, text):
    global bad
    bad += not ok
    print(("ok      " if ok else "MISSING ") + text)


def fields(b):
    i = 0
    def varint():
        nonlocal i
        n = s = 0
        while True:
            c = b[i]; i += 1
            n |= (c & 127) << s; s += 7
            if c < 128:
                return n
    while i < len(b):
        k = varint(); w = k & 7
        if w == 0:
            v = varint()
        elif w == 2:
            n = varint(); v = b[i:i + n]; i += n
        else:
            n = 4 if w == 5 else 8; v = b[i:i + n]; i += n
        yield k >> 3, v


def element(b):
    """XmlNode of the bundle's protobuf manifest -> (name, attributes, children)"""
    for f, v in fields(b):
        if f == 1:
            name, at, kids = "", {}, []
            for g, w in fields(v):
                if g == 3:
                    name = w.decode()
                elif g == 4:
                    a = {h: x for h, x in fields(w) if h in (2, 3)}
                    at[a[2].decode()] = a.get(3, b"").decode()
                elif g == 5:
                    e = element(w)
                    if e:
                        kids.append(e)
            return name, at, kids
    return None


def walk(e):
    yield e
    for k in e[2]:
        yield from walk(k)


def align(b):
    """smallest alignment of the loadable segments of an ELF library"""
    big = b[4] == 2
    off, size, n = (struct.unpack_from("<Q", b, 32)[0], *struct.unpack_from("<HH", b, 54)) if big else (struct.unpack_from("<I", b, 28)[0], *struct.unpack_from("<HH", b, 42))
    return min(struct.unpack_from("<Q", b, off + i * size + 48)[0] if big else struct.unpack_from("<I", b, off + i * size + 28)[0]
               for i in range(n) if struct.unpack_from("<I", b, off + i * size)[0] == 1)


def main():
    c = configparser.ConfigParser(comment_prefixes=(";",), interpolation=None)
    c.read(ROOT / "release.cfg")
    get = lambda s, k: c.get(s, k, fallback="").strip().strip('"')
    app = get("admob", "app_id")
    say(bool(re.fullmatch(r"ca-app-pub-\d{16}~\d{10}", app)) and "3940256099942544" not in app, "release.cfg: your AdMob app id")
    for k in ("rewarded", "interstitial"):
        u = get("admob", k)
        say(bool(re.fullmatch(r"ca-app-pub-\d{16}/\d{10}", u)) and "3940256099942544" not in u and u[:27] == app[:27], f"release.cfg: your {k} ad unit, from the same AdMob account")
    say(get("privacy", "policy_url").startswith("https://"), "release.cfg: public https address of the privacy policy")
    mode = get("audience", "mode")
    say(mode in ("children", "mixed", "teens", "adults"), "release.cfg: target audience decided")
    if mode in ("children", "mixed"):
        say(get("audience", "families_sdk_verified") == "true", "release.cfg: ads SDK version checked as approved for children (they see no ads until then)")
        say(f"play-services-ads:{FAMILIES_OK}" in (ROOT / "addons/frost_ads/export_plugin.gd").read_text(), f"ads SDK is the version that was checked, play-services-ads {FAMILIES_OK}")
    for f in ("privacy-policy.md", "privacy-policy.html"):
        left = sorted(set(re.findall(r"\[(?:Developer or legal entity name|Privacy contact email|Effective date|Public privacy policy URL)\]", (ROOT / "docs" / f).read_text())))
        say(not left, f"docs/{f}: filled in" + (f" (still has {', '.join(left)})" if left else ""))
    if len(sys.argv) < 2:
        sys.exit("give the .aab to look inside as well")
    z = zipfile.ZipFile(sys.argv[1])
    names = z.namelist()
    root = element(z.read("base/manifest/AndroidManifest.xml"))
    every = list(walk(root))
    of = lambda n: [e[1] for e in every if e[0] == n]
    one = of("uses-sdk")[0]
    print(f"        {root[1].get('package')} {root[1].get('versionName')} (code {root[1].get('versionCode')}), Android API {one.get('minSdkVersion')} to {one.get('targetSdkVersion')}")
    say(int(one["targetSdkVersion"]) >= TARGET, f"targets API {TARGET} or newer")
    a = of("application")[0]
    say(a.get("debuggable", "false") != "true", "not debuggable")
    say(a.get("usesCleartextTraffic", "false") != "true", "no unencrypted traffic allowed")
    perms = {p["name"] for p in of("uses-permission")}
    extra = {p for p in perms if p not in ALLOWED and not p.endswith(".DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION")}
    say(not extra, "only expected permissions" + (f": also {sorted(extra)}" if extra else ""))
    if mode == "children":
        say("com.google.android.gms.permission.AD_ID" not in perms, "no advertising id permission in a children's game")
    meta = {m.get("name"): m.get("value") for m in of("meta-data")}
    say(meta.get("com.google.android.gms.ads.APPLICATION_ID") == app != "", "your AdMob app id is in the build")
    say("com.google.android.gms.ads.MobileAdsInitProvider" not in {p.get("name") for p in of("provider")}, "no ads code runs at launch, before consent")
    say("android.intent.category.HOME" not in {q.get("name") for q in of("category")}, "not registered as a home screen")
    libs = [n for n in names if n.endswith(".so")]
    say(any("arm64-v8a" in n for n in libs), "has 64-bit libraries")
    small = [n for n in libs if ("arm64" in n or "x86_64" in n) and align(z.read(n)) < 0x4000]
    say(not small, "64-bit libraries fit 16 KB memory pages" + (f": not {small}" if small else ""))
    say(not [n for n in names if re.search(r"\.(jks|keystore|pem|p12)$", n)], "no key files inside")
    r = subprocess.run(["keytool", "-printcert", "-jarfile", sys.argv[1]], capture_output=True, text=True).stdout
    own = "Owner:" in r and not re.search(r"Android Debug|Test only", r)
    say(own, "signed with your upload key")
    print(f"\n{bad} item(s) missing" if bad else "\nnothing missing here; Play Console steps remain")
    sys.exit(bad > 0)


main()
