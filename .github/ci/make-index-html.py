#!/usr/bin/env python3
"""index.html of the APT site: how to add the repository, what is in it.

    make-index-html.py <site> <site-url>
"""
import html, os, sys

site, url = sys.argv[1], sys.argv[2].rstrip("/")
rows = []
for dist in sorted(os.listdir(os.path.join(site, "dists"))):
    src = os.path.join(site, "dists", dist, "main", "source", "Sources")
    if not os.path.exists(src):
        continue
    cur = {}
    for line in open(src, encoding="utf-8"):
        if not line.strip():
            if cur:
                rows.append((dist, cur.get("Package"), cur.get("Version"), cur.get("Binary", "")))
            cur = {}
        elif ":" in line and not line.startswith(" "):
            k, v = line.split(":", 1)
            cur[k] = v.strip()
    if cur:
        rows.append((dist, cur.get("Package"), cur.get("Version"), cur.get("Binary", "")))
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
