#!/usr/bin/env python3
"""docs/privacy-policy.md -> docs/privacy-policy.html, a single page with no scripts, cookies or outside files."""
import html, re
from pathlib import Path
D = Path(__file__).resolve().parent.parent / "docs"


def inline(t):
    t = html.escape(t, quote=False)
    t = re.sub(r"\[([^\]]+)\]\((https://[^)]+)\)", r'<a href="\2">\1</a>', t)
    return re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", t)


out, lst = [], False
for line in (D / "privacy-policy.md").read_text().splitlines():
    item = line.startswith("- ")
    if lst and not item:
        out.append("</ul>")
    if item and not lst:
        out.append("<ul>")
    lst = item
    if item:
        out.append(f"<li>{inline(line[2:])}</li>")
    elif m := re.match(r"(#+) (.*)", line):
        out.append(f"<h{len(m[1])}>{inline(m[2])}</h{len(m[1])}>")
    elif line:
        out.append(f"<p>{inline(line)}</p>")
if lst:
    out.append("</ul>")
(D / "privacy-policy.html").write_text("""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Privacy policy for Frostline Dash: Flood Rush</title>
<style>
:root { color-scheme: light dark; --ink: #0d1a33; --paper: #f7fafe; --link: #0b48c9; }
@media (prefers-color-scheme: dark) { :root { --ink: #e6edf8; --paper: #0d1526; --link: #8fb4ff; } }
body { margin: 0; background: var(--paper); color: var(--ink); font: 1.0625rem/1.6 system-ui, sans-serif; }
main { max-width: 42rem; margin: 0 auto; padding: 1.5rem 1.25rem 4rem; overflow-wrap: anywhere; }
h1 { font-size: 1.75rem; line-height: 1.25; }
h2 { font-size: 1.25rem; margin-top: 2.25rem; }
li { margin: .4rem 0; }
a { color: var(--link); }
</style>
</head>
<body>
<main>
""" + "\n".join(out) + "\n</main>\n</body>\n</html>\n")
print("wrote docs/privacy-policy.html")
