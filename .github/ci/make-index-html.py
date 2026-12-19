#!/usr/bin/env python3
"""index.html of the APT site: how to add the repository, what is in it.

    make-index-html.py <site> <site-url>
"""
import html, os, sys

def stanzas(path):
    cur = {}
    for line in open(path, encoding="utf-8"):
        if not line.strip():
            if cur:
                yield cur
            cur = {}
        elif ":" in line and not line.startswith((" ", "\t")):
            k, v = line.split(":", 1)
            cur[k] = v.strip()
    if cur:
        yield cur

site, url = sys.argv[1], sys.argv[2].rstrip("/")
rows = []
for dist in sorted(os.listdir(os.path.join(site, "dists"))):
    main = os.path.join(site, "dists", dist, "main")
    src = os.path.join(main, "source", "Sources")
    have = set()
    if os.path.exists(src):
        for s in stanzas(src):
            have.add(s.get("Package"))
            rows.append((dist, s.get("Package"), s.get("Version"), s.get("Binary", "")))
    # binary-only imports (no .dsc): group the Packages entries by source
    binonly = {}
    for d in sorted(os.listdir(main)) if os.path.isdir(main) else []:
        pk = os.path.join(main, d, "Packages")
        if not d.startswith("binary-") or not os.path.exists(pk):
            continue
        for s in stanzas(pk):
            name = s.get("Source", s.get("Package", "")).split(" ")[0]
            if name not in have:
                binonly.setdefault((name, s.get("Version")), set()).add(s.get("Package"))
    for (name, ver), bins in binonly.items():
        rows.append((dist, name, ver, ", ".join(sorted(bins))))
dists = sorted({r[0] for r in rows}) or ["trixie"]

e = html.escape
table = "\n".join(
    f"<tr><td>{e(d)}</td><td><b>{e(p)}</b></td><td><code>{e(v)}</code></td><td>{e(b)}</td></tr>"
    for d, p, v, b in sorted(rows))
print(f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>ddimension Debian repository</title>
<style>
body{{font:15px/1.5 system-ui,sans-serif;max-width:60rem;margin:2rem auto;padding:0 1rem;color:#222}}
pre{{background:#f4f4f4;padding:.8rem;overflow-x:auto}} code{{font-size:13px}}
table{{border-collapse:collapse;width:100%}}
td,th{{border-bottom:1px solid #ddd;padding:.3rem .5rem;text-align:left;vertical-align:top}}
@media (prefers-color-scheme:dark){{body{{background:#111;color:#ddd}} pre{{background:#222}} td,th{{border-color:#333}}}}
</style></head><body>
<h1>ddimension Debian repository</h1>
<p>Signed APT repository, built by GitHub Actions from
<a href="https://github.com/ddimension/debian_repository">ddimension/debian_repository</a>.
Distributions: {", ".join(e(d) for d in dists)}.</p>
<h2>Set up</h2>
<pre>sudo curl -fsSLo /usr/share/keyrings/ddimension-archive-keyring.gpg \\
    {e(url)}/ddimension-archive-keyring.gpg
sudo tee /etc/apt/sources.list.d/ddimension.sources &lt;&lt;EOF
Types: deb deb-src
URIs: {e(url)}
Suites: {e(dists[0])}
Components: main
Signed-By: /usr/share/keyrings/ddimension-archive-keyring.gpg
EOF
sudo apt update</pre>
<p>Debug symbols: add <code>debug</code> to <code>Components</code>.
To prefer these packages over Debian's own of the same name, pin
<code>release o=ddimension</code> (see the repository README).</p>
<h2>Packages</h2>
<table><tr><th>Dist</th><th>Source</th><th>Version</th><th>Binary packages</th></tr>
{table}
</table>
</body></html>""")
