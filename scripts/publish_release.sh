#!/usr/bin/env bash
# Publish one checked build, then retain the newest build releases and their tags.
# Usage: scripts/publish_release.sh OWNER/REPO FULL_COMMIT_SHA ASSET_DIR KEEP_COUNT [WORLD_DIR]
# What its page says is scripts/release_notes.md, COMMIT its commit; and, where WORLD_DIR holds the film of a world
# (scripts/film_world.py), what world it is, the film among the assets.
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
	if [ -n "$world" ] && [ -s "$world/world.mp4" ]; then
		cp "$world/world.mp4" "$assets_dir/ghost-notes-world.mp4"
		assets+=("$assets_dir/ghost-notes-world.mp4")
		notes+=$'\n\n**[This build'"'"$'s world](https://github.com/'"$repo/releases/download/$tag/ghost-notes-world.mp4"$'), made from a number with no agent.** '"$(cat "$world/world.md")"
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
