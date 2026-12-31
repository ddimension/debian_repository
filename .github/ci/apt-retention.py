#!/usr/bin/env python3
"""Keep the newest N versions per source package in an APT pool.

    apt-retention.py <pool> <N> [<withdrawn>]

pool/<dist>/<comp>/<prefix>/<source>/ holds name_version_arch.deb,
name_version.dsc, name_version.debian.tar.*, name_upstream.orig*.tar.*.
The versions of a source dir are those of its .dsc files (or, without one,
of its .debs). Everything of an older version goes; an orig tarball stays as
long as a kept version uses that upstream version. The debug component
follows the versions kept in main. Versions listed in the file <withdrawn>
("<source> <dist> <version>" per line) are never kept.
"""
import os, re, subprocess, sys
from functools import cmp_to_key

def vcmp(a, b):
    if a == b: return 0
    return -1 if subprocess.run(["dpkg", "--compare-versions", a, "lt", b]).returncode == 0 else 1

def upstream(v): return v.split(":", 1)[-1].rsplit("-", 1)[0]

def file_version(fn):
    m = re.match(r"^[^_]+_([^_]+?)(?:_[^_]+)?\.(?:deb|ddeb|dsc|debian\.tar\.\w+|diff\.gz|tar\.\w+)$", fn)
    return m.group(1) if m else None

def keep_set(d, n, gone):
    files = os.listdir(d)
    vers = {file_version(f) for f in files if f.endswith(".dsc")} or \
           {file_version(f) for f in files if f.endswith((".deb", ".ddeb"))}
    vers -= gone | {None}
    return sorted(vers, key=cmp_to_key(vcmp))[-n:]

pool, n = sys.argv[1], int(sys.argv[2])
withdrawn = set()
if len(sys.argv) > 3:
    for line in open(sys.argv[3]):
        if line.split("#")[0].strip():
            withdrawn.add(tuple(line.split("#")[0].split()))
for dist in sorted(os.listdir(pool)):
    for prefix_dir in [os.path.join(pool, dist, "main", p) for p in os.listdir(os.path.join(pool, dist, "main"))] \
            if os.path.isdir(os.path.join(pool, dist, "main")) else []:
        for src in os.listdir(prefix_dir):
            main_dir = os.path.join(prefix_dir, src)
            kept = keep_set(main_dir, n, {v for s, t, v in withdrawn if (s, t) == (src, dist)})
            # versions without epoch, as they appear in file names
            kept_fn = {v.split(":", 1)[-1] for v in kept}
            kept_up = {upstream(v) for v in kept_fn}
            dbg_dir = main_dir.replace(f"/{dist}/main/", f"/{dist}/debug/", 1)
            for d in (main_dir, dbg_dir):
                if not os.path.isdir(d): continue
                for f in os.listdir(d):
                    if ".orig" in f:
                        up = f.split("_", 1)[1].split(".orig", 1)[0]
                        drop = up not in kept_up
                    else:
                        v = file_version(f)
                        drop = v is not None and v not in kept_fn
                    if drop:
                        print(f"retention: remove {os.path.join(d, f)}")
                        os.remove(os.path.join(d, f))
