#!/usr/bin/env python3
"""Adds the strings the catalog test reports as missing from app/src/i18n/en.json (English maps to itself)."""
import json, re, subprocess, sys, os
root = os.path.join(os.path.dirname(os.path.realpath(__file__)), "..", "app")
out = subprocess.run([os.path.join(root, "build", sys.argv[1] if len(sys.argv) > 1 else "warpchy-helm_tests")], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
                     env=dict(os.environ, QT_QPA_PLATFORM="offscreen")).stdout
p = os.path.join(root, "src", "i18n", "en.json"); d = json.load(open(p))
msgs = [m for m in re.findall(r"missing from en.json: (.*?)\)?$", out, flags=re.M) if "\n" not in m]
for m in msgs: d[m.strip().rstrip(")")] = m.strip().rstrip(")")
json.dump(dict(sorted(d.items())), open(p, "w"), indent=2, ensure_ascii=False); open(p, "a").write("\n")
print(len(msgs), "added")
