#!/usr/bin/env bash
# Publish one checked build, then retain the newest build releases and their tags.
# Usage: scripts/publish_release.sh OWNER/REPO FULL_COMMIT_SHA ASSET_DIR KEEP_COUNT [WORLD_DIR]
# What its page says is scripts/release_notes.md, COMMIT its commit; and, where WORLD_DIR holds the film of a world
# (scripts/film_world.py), what world it is, over everything else: the film moving on the page (`world.webp`; GitHub plays no
# release's mp4 in place), which opens the whole one. Both are among the assets under names that never change, so
# `releases/latest/download/ghost-notes-world.mp4`, the README's link, is always the newest. A build with no film of its own
# carries the last release's.
# Requires gh authentication with contents:write (GH_TOKEN in Actions, or gh auth locally).
set -euo pipefail

if [ "$#" -ne 4 ] && [ "$#" -ne 5 ]; then
	echo "usage: scripts/publish_release.sh OWNER/REPO FULL_COMMIT_SHA ASSET_DIR KEEP_COUNT [WORLD_DIR]" >&2
	exit 2
fi

repo=$1
sha=$2
assets_dir=$3
keep=$4
world=${5:-}
if [[ ! "$sha" =~ ^[0-9a-f]{40}$ ]] || [[ ! "$keep" =~ ^[1-9][0-9]*$ ]]; then
	echo "publish_release.sh: expected a full lowercase commit SHA and a positive retention count" >&2
	exit 2
fi

tag="build-${sha:0:7}"
if gh release view "$tag" --repo "$repo" >/dev/null 2>&1; then
	echo "Release $tag already exists; leaving its assets as they are."
else
	shopt -s nullglob
	assets=("$assets_dir"/*)
	if [ "${#assets[@]}" -eq 0 ]; then
		echo "publish_release.sh: no assets in $assets_dir" >&2
		exit 2
	fi
	notes=$(sed "s/COMMIT/$sha/" "$(dirname "${BASH_SOURCE[0]}")/release_notes.md")
	if [ -n "$world" ]; then
		said="made from this build's number, with no agent. $(cat "$world/world.md" 2>/dev/null || true)"
		if [ ! -s "$world/world.mp4" ] || [ ! -s "$world/world.webp" ]; then
			mkdir -p "$world"
			said="an earlier build's: this one filmed none."
			for kind in mp4 webp; do
				gh release download --repo "$repo" --pattern "ghost-notes-world.$kind" --output "$world/world.$kind" --clobber || true
			done
		fi
		if [ -s "$world/world.mp4" ]; then
			at="https://github.com/$repo/releases/download/$tag/ghost-notes-world"
			shown=""
			for kind in mp4 webp; do
				[ -s "$world/world.$kind" ] || continue
				cp "$world/world.$kind" "$assets_dir/ghost-notes-world.$kind"
				assets+=("$assets_dir/ghost-notes-world.$kind")
			done
			[ -s "$world/world.webp" ] && shown="<a href=\"$at.mp4\"><img src=\"$at.webp\" width=\"640\" alt=\"This build's world\"></a>"$'\n\n'
			notes="$shown**[Watch the whole video]($at.mp4)** - $said"$'\n\n---\n\n'"$notes"
		fi
	fi
	gh release create "$tag" "${assets[@]}" \
		--repo "$repo" \
		--target "$sha" \
		--title "Build ${sha:0:7}" \
		--notes "$notes"
fi

# Only build releases are eligible. Other releases and tags are untouched.
# Pagination is needed once the repository has more than 100 releases.
gh api --paginate "repos/$repo/releases?per_page=100" \
	--jq '.[] | select(.draft == false and .published_at != null and (.tag_name | test("^build-[0-9a-f]+$"))) | [.published_at, .tag_name] | @tsv' \
	| sort -r | tail -n "+$((keep + 1))" \
	| while IFS=$'\t' read -r published old_tag; do
		echo "Removing old build release and tag: $old_tag (published $published)"
		gh release delete "$old_tag" --repo "$repo" --cleanup-tag --yes
	done
