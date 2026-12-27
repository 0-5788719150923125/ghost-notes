#!/usr/bin/env bash
# Publish one checked build, then retain the newest build releases and their tags.
# Usage: scripts/publish_release.sh OWNER/REPO FULL_COMMIT_SHA ASSET_DIR KEEP_COUNT [WORLD_DIR]
# What its page says is scripts/release_notes.md, COMMIT its commit; and, where WORLD_DIR holds the film of a world
# (scripts/film_world.py), what world it is, over everything else: the film moving on the page (`world.webp`; GitHub plays no
# release's mp4 in place), which opens the whole one, and its code, by which this build's app draws and plays it again. A build
# with no film of its own carries the last release's.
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
		said="drawn from a seed, with no agent. $(cat "$world/world.md" 2>/dev/null || true)"
		if [ ! -s "$world/world.mp4" ] || [ ! -s "$world/world.webp" ]; then
			mkdir -p "$world"
			said="an earlier build's: this one filmed none."
			rm -f "$world/world.json"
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
			again=""
			code=$(python3 -c 'import json, sys; print(json.load(open(sys.argv[1]))["code"])' "$world/world.json" 2>/dev/null || true)
			if [ -n "$code" ]; then
				again=$'\n\n'"**Make it yourself.** Its code is \`$code\`, and that is all there is of it: no file, no cache. In this page's app, press **#** on the notes list and paste it: the same world is drawn on your machine, as a note of yours. Or play it from a terminal (\`ghost-notes.exe\` on Windows):"
				again+=$'\n\n```\n'"ghost-notes -- --world $code"$'\n```\n\n'
				again+="With no code, either draws a world nobody has seen. To film it, from the source at this commit: \`scripts/film_world.py all --world $code --dir $code\`."
			fi
			[ -s "$world/world.webp" ] && shown="<a href=\"$at.mp4\"><img src=\"$at.webp\" width=\"640\" alt=\"This build's world\"></a>"$'\n\n'
			notes="$shown**[Watch the whole video]($at.mp4)** - $said"$again$'\n\n---\n\n'"$notes"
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
