"""Generates a CycloneDX 1.5 software bill of materials and a licence report
from pubspec.lock and the local pub cache. Nothing is downloaded.

Usage (repo root): python tool/gen_sbom.py
Writes docs/SBOM.cdx.json and docs/DEPENDENCY_LICENSE_REPORT.md.

Licence detection reads each package's LICENSE file and matches well-known
phrases. Anything it cannot recognise is listed as UNKNOWN so a person checks
it. This is an aid for review, not legal advice.
"""
import json
import os
import re
import sys
from datetime import datetime, timezone

LOCK = "pubspec.lock"
CACHE = os.path.join(
    os.environ.get("PUB_CACHE") or os.path.join(os.environ.get("LOCALAPPDATA", ""), "Pub", "Cache"),
    "hosted",
    "pub.dev",
)

RULES = [
    ("Apache-2.0", r"apache license,? version 2\.0"),
    ("MIT", r"permission is hereby granted, free of charge"),
    ("ISC", r"permission to use, copy, modify, and/or distribute this software for any purpose"),
    ("BSD-3-Clause", r"neither the name of .* nor the names of its contributors"),
    ("BSD-2-Clause", r"redistributions of source code must retain the above copyright notice"),
    ("MPL-2.0", r"mozilla public license"),
    ("LGPL", r"gnu lesser general public license"),
    ("GPL", r"gnu general public license"),
    ("Syncfusion", r"syncfusion"),
    ("Unlicense", r"this is free and unencumbered software released into the public domain"),
]


def detect(text):
    low = re.sub(r"\s+", " ", text.lower())
    found = [name for name, pattern in RULES if re.search(pattern, low)]
    if "BSD-3-Clause" in found and "BSD-2-Clause" in found:
        found.remove("BSD-2-Clause")
    return found


def parse_lock(path):
    packages = []
    current = None
    for line in open(path, encoding="utf-8"):
        m = re.match(r"^  ([a-zA-Z0-9_]+):$", line)
        if m:
            current = {"name": m.group(1)}
            packages.append(current)
            continue
        if current is None:
            continue
        m = re.match(r"^    (dependency|source|version): \"?([^\"\n]+)\"?$", line)
        if m:
            current[m.group(1)] = m.group(2)
    return packages


def licence_for(name, version):
    folder = os.path.join(CACHE, f"{name}-{version}")
    for filename in ("LICENSE", "LICENSE.md", "LICENSE.txt", "license", "COPYING"):
        path = os.path.join(folder, filename)
        if os.path.isfile(path):
            try:
                text = open(path, encoding="utf-8", errors="replace").read()
            except OSError:
                continue
            return detect(text) or ["UNKNOWN"]
    return ["NO-LICENSE-FILE"] if os.path.isdir(folder) else ["NOT-IN-CACHE"]


def main():
    if not os.path.isfile(LOCK):
        sys.exit("run from the repository root (pubspec.lock not found)")
    packages = [p for p in parse_lock(LOCK) if p.get("source") == "hosted"]
    rows = []
    components = []
    for pkg in sorted(packages, key=lambda p: p["name"]):
        name, version = pkg["name"], pkg.get("version", "")
        licences = licence_for(name, version)
        rows.append((name, version, pkg.get("dependency", ""), ", ".join(licences)))
        component = {
            "type": "library",
            "name": name,
            "version": version,
            "purl": f"pkg:pub/{name}@{version}",
            "scope": "required" if pkg.get("dependency", "").startswith(("direct main", "transitive")) else "optional",
        }
        known = [l for l in licences if l not in ("UNKNOWN", "NO-LICENSE-FILE", "NOT-IN-CACHE")]
        if known:
            component["licenses"] = [{"license": {"id": l}} for l in known if re.match(r"^[A-Za-z0-9.-]+$", l)]
        components.append(component)

    # Native runtime and models that are not pub packages.
    components += [
        {"type": "library", "name": "llama.cpp", "version": "bundled by llamadart 0.21.0",
         "purl": "pkg:github/ggml-org/llama.cpp", "licenses": [{"license": {"id": "MIT"}}]},
        {"type": "library", "name": "androidx.work:work-runtime-ktx", "version": "2.9.1",
         "purl": "pkg:maven/androidx.work/work-runtime-ktx@2.9.1", "licenses": [{"license": {"id": "Apache-2.0"}}]},
        {"type": "library", "name": "com.google.mlkit:text-recognition", "version": "16.0.1",
         "purl": "pkg:maven/com.google.mlkit/text-recognition@16.0.1",
         "licenses": [{"license": {"name": "ML Kit Terms (proprietary SDK)"}}]},
        {"type": "data", "name": "PulsoIcon icon data", "version": "6.2.0",
         "licenses": [{"license": {"id": "ISC"}}]},
    ]

    bom = {
        "bomFormat": "CycloneDX",
        "specVersion": "1.5",
        "version": 1,
        "metadata": {
            "timestamp": datetime.now(timezone.utc).isoformat(),
            "component": {"type": "application", "name": "pocketllm_lite", "licenses": [{"license": {"id": "MIT"}}]},
            "tools": [{"name": "tool/gen_sbom.py"}],
        },
        "components": components,
    }
    with open("docs/SBOM.cdx.json", "w", encoding="utf-8") as f:
        json.dump(bom, f, indent=2)

    flagged = [r for r in rows if any(t in r[3] for t in ("UNKNOWN", "GPL", "Syncfusion", "NO-LICENSE-FILE", "NOT-IN-CACHE", "MPL"))]
    with open("docs/DEPENDENCY_LICENSE_REPORT.md", "w", encoding="utf-8") as f:
        f.write("# Dependency licence report\n\n")
        f.write("Generated by `tool/gen_sbom.py` from `pubspec.lock` and the local pub cache. ")
        f.write("Detection matches standard licence phrases; **UNKNOWN** means a person must read the licence. Not legal advice.\n\n")
        f.write(f"{len(rows)} hosted Dart packages. A CycloneDX SBOM is in `docs/SBOM.cdx.json`.\n\n")
        f.write("## Needs a human look\n\n")
        if flagged:
            f.write("| Package | Version | Licence found |\n| --- | --- | --- |\n")
            for name, version, _, lic in flagged:
                f.write(f"| {name} | {version} | {lic} |\n")
        else:
            f.write("None.\n")
        f.write("\n## All packages\n\n| Package | Version | Kind | Licence |\n| --- | --- | --- | --- |\n")
        for name, version, kind, lic in rows:
            f.write(f"| {name} | {version} | {kind} | {lic} |\n")
        f.write("\n## Not pub packages\n\n")
        f.write("- llama.cpp (MIT), bundled through `llamadart`.\n")
        f.write("- androidx.work (Apache-2.0).\n")
        f.write("- Google ML Kit text recognition: proprietary SDK terms. Blocks F-Droid, allowed on Google Play.\n")
        f.write("- PulsoIcon icon data (ISC), see `third_party/pulsoicon/LICENSE`.\n")
        f.write("- Models are downloaded by the user; each model's licence is shown in the app and pinned in `lib/services/gguf_starter_catalog.dart`.\n")
    print(f"{len(rows)} packages, {len(flagged)} flagged")


main()
