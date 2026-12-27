#!/usr/bin/env bash
# The world this run filmed (scripts/film_world.py) put where the README shows it: the branch `worlds`, which holds the latest
# one alone, a single commit written over the last, so the repository keeps no old film.
# Usage: scripts/publish_world.sh OWNER/REPO FULL_COMMIT_SHA WORLD_DIR
# Requires contents:write (GH_TOKEN in Actions). Nothing in WORLD_DIR: nothing to show, and the last one stays.
#
# A release's file is served as a download, which a README cannot show; a branch's picture can be.
set -euo pipefail

if [ "$#" -ne 3 ]; then
	echo "usage: scripts/publish_world.sh OWNER/REPO FULL_COMMIT_SHA WORLD_DIR" >&2
	exit 2
fi
repo=$1
sha=$2
world=$3
if [ ! -s "$world/world.webp" ]; then
	echo "publish_world.sh: no world was filmed; the README keeps the last one."
	exit 0
fi
at=$(mktemp -d)
trap 'rm -rf "$at"' EXIT
cp "$world/world.webp" "$at/latest.webp"
cp "$world/world.json" "$world/distributions.json" "$at/"
{
	echo "# The latest world"
	echo
	echo "![The latest world](latest.webp)"
	echo
	cat "$world/world.md"
	echo
	echo "Made from a number by the build of $sha, with no agent. Written over by every build."
} >"$at/README.md"
git -C "$at" init -q -b worlds
git -C "$at" add .
git -C "$at" -c user.name="github-actions[bot]" -c user.email="41898282+github-actions[bot]@users.noreply.github.com" \
	commit -q -m "The world of ${sha:0:7}"
git -C "$at" -c credential.helper= -c credential.helper='!f() { echo username=x-access-token; echo "password=$GH_TOKEN"; }; f' \
	push -q --force "https://github.com/$repo.git" worlds
echo "publish_world.sh: $(head -n 1 "$world/world.md")"
