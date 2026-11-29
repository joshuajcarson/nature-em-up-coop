#!/usr/bin/env bash
# Publish dist/* as GitHub pre-releases: a numbered one (dev-N, last KEEP kept) and the rolling
# `dev-latest`, whose page and download links never change. Runs in CI with GH_TOKEN set.
#   BUILD=<n> tools/ci/publish_dev_release.sh
set -euo pipefail
cd "$(dirname "$0")/../.."
n="${BUILD:?set BUILD to the build number}"
KEEP="${KEEP:-10}"
sha=$(git rev-parse HEAD)
repo="${GITHUB_REPOSITORY:-$(gh repo view --json nameWithOwner -q .nameWithOwner)}"
notes=$(cat <<NOTES
Development build #$n of Nature-em-up Coop, a prototype. Expect rough edges.
Built from $(git log -1 --format='%h "%s"') ($(git log -1 --format=%cs)).

**Windows:** download \`NatureEmUp-windows.zip\`, unzip, run \`NatureEmUp.exe\`. The build is unsigned, so
Windows SmartScreen will warn: choose *More info* → *Run anyway*.

**Linux / Steam Deck (desktop mode):** download \`NatureEmUp-linux.zip\`, unzip, run \`NatureEmUp.x86_64\`
(mark it executable first if your file manager asks).

**Controls:** keyboard or any gamepad. **Co-op:** one player picks *Host co-op*; the others type the host's IP
and *Join*. Over the internet the host must forward UDP port 24680.

macOS builds aren't available yet.
NOTES
)

gh release create "dev-$n" dist/* --repo "$repo" --target "$sha" --prerelease --title "Dev build #$n" --notes "$notes"

# rolling release: move the tag, then replace the files in place so links never 404
git tag -f dev-latest "$sha"
git push -f origin refs/tags/dev-latest
if gh release view dev-latest --repo "$repo" > /dev/null 2>&1; then
  gh release edit dev-latest --repo "$repo" --title "Latest dev build (#$n)" --notes "$notes" --prerelease
  gh release upload dev-latest dist/* --repo "$repo" --clobber
else
  gh release create dev-latest dist/* --repo "$repo" --target "$sha" --prerelease --title "Latest dev build (#$n)" --notes "$notes"
fi

# keep only the newest KEEP numbered builds
gh release list --repo "$repo" --limit 200 --json tagName,createdAt \
  --jq "[.[] | select(.tagName | test(\"^dev-[0-9]+\$\"))] | sort_by(.createdAt) | reverse | .[$KEEP:] | .[].tagName" |
  while read -r tag; do gh release delete "$tag" --repo "$repo" --yes --cleanup-tag; done
