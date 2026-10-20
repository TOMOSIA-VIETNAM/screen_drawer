#!/usr/bin/env python3
"""Register every ScreenDrawerTests/**/*.swift file in the ScreenDrawerTests target.

The project uses manual file references, so a test file on disk is not compiled until it is in
project.pbxproj. This script regenerates the test files' PBXFileReference, PBXBuildFile, groups and
Sources entries from the files on disk. It is idempotent: generated ids start with GEN_PREFIX and
are derived from the file path, and every previous generated entry is removed before re-adding.

Usage (from the repo root): sync_test_files.py
"""
import hashlib
import os
import re
import sys

PBXPROJ = "ScreenDrawer.xcodeproj/project.pbxproj"
TEST_DIR = "ScreenDrawerTests"
ROOT_GROUP_ID = "7E5700000000000000000010"      # ScreenDrawerTests group
SOURCES_PHASE_ID = "7E5700000000000000000003"   # ScreenDrawerTests Sources build phase
GEN_PREFIX = "7E57F"


def gen_id(kind, path):
    return GEN_PREFIX + hashlib.md5(f"{kind}:{path}".encode()).hexdigest()[:19].upper()


def quote(name):
    return name if re.fullmatch(r"[A-Za-z0-9_./]+", name) else f'"{name}"'


def main():
    with open(PBXPROJ) as f:
        text = f.read()
    if ROOT_GROUP_ID not in text:
        sys.exit("ScreenDrawerTests target is not set up in project.pbxproj")

    # Remove previously generated entries.
    gid = GEN_PREFIX + r"[0-9A-F]{19}"
    text = re.sub(r"\t\t" + gid + r" /\*[^*]*\*/ = \{isa = PBX(?:BuildFile|FileReference);[^\n]*\};\n", "", text)
    text = re.sub(r"\t\t" + gid + r" /\*[^*]*\*/ = \{\n\t\t\tisa = PBXGroup;.*?\n\t\t\};\n", "", text, flags=re.S)
    text = re.sub(r"\t\t\t\t" + gid + r" /\*[^*]*\*/,\n", "", text)

    files = []
    for dirpath, _, names in os.walk(TEST_DIR):
        for name in names:
            if name.endswith(".swift"):
                files.append(os.path.relpath(os.path.join(dirpath, name), TEST_DIR))
    files.sort()

    file_refs, build_files, sources = [], [], []
    groups = {"": []}  # relative dir -> children lines
    for rel in files:
        name = os.path.basename(rel)
        ref, bf = gen_id("ref", rel), gen_id("build", rel)
        file_refs.append(f"\t\t{ref} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {quote(name)}; sourceTree = \"<group>\"; }};\n")
        build_files.append(f"\t\t{bf} /* {name} in Sources */ = {{isa = PBXBuildFile; fileRef = {ref} /* {name} */; }};\n")
        sources.append(f"\t\t\t\t{bf} /* {name} in Sources */,\n")
        parent = os.path.dirname(rel)
        # make sure every ancestor group exists and is linked to its parent
        parts = parent.split("/") if parent else []
        for i in range(len(parts)):
            d = "/".join(parts[: i + 1])
            if d not in groups:
                groups[d] = []
                up = "/".join(parts[:i])
                groups[up].append((0, f"\t\t\t\t{gen_id('group', d)} /* {parts[i]} */,\n"))
        groups[parent].append((1, f"\t\t\t\t{ref} /* {name} */,\n"))

    group_blocks = []
    for d, children in sorted(groups.items()):
        if d == "":
            continue
        body = "".join(line for _, line in sorted(children))
        name = os.path.basename(d)
        group_blocks.append(
            f"\t\t{gen_id('group', d)} /* {name} */ = {{\n\t\t\tisa = PBXGroup;\n\t\t\tchildren = (\n{body}\t\t\t);\n"
            f"\t\t\tpath = {quote(name)};\n\t\t\tsourceTree = \"<group>\";\n\t\t}};\n"
        )

    def insert_before(marker, payload):
        nonlocal text
        idx = text.index(marker)
        text = text[:idx] + payload + text[idx:]

    insert_before("/* End PBXBuildFile section */", "".join(build_files))
    insert_before("/* End PBXFileReference section */", "".join(file_refs))
    insert_before("/* End PBXGroup section */", "".join(group_blocks))

    root_children = "".join(line for _, line in sorted(groups[""]))
    m = re.search(r"\t\t" + ROOT_GROUP_ID + r" /\*[^*]*\*/ = \{\n\t\t\tisa = PBXGroup;\n\t\t\tchildren = \(\n", text)
    text = text[: m.end()] + root_children + text[m.end():]
    m = re.search(r"\t\t" + SOURCES_PHASE_ID + r" /\*[^*]*\*/ = \{\n\t\t\tisa = PBXSourcesBuildPhase;\n\t\t\tbuildActionMask = \d+;\n\t\t\tfiles = \(\n", text)
    text = text[: m.end()] + "".join(sources) + text[m.end():]

    with open(PBXPROJ, "w") as f:
        f.write(text)
    print(f"Registered {len(files)} test files.")


if __name__ == "__main__":
    main()
