#!/bin/bash
# Release derp VERSION: tag main, publish a GitHub release, and open a PR that
# points the Homebrew formula at the new tag. Cargo.toml must already say
# VERSION, so that `derp --version` matches the tag.
#
#   scripts/release.sh 0.2.0
set -euo pipefail

version=${1:?usage: scripts/release.sh VERSION}
tag=v$version
repo=mlogan/derp
cd "$(git rev-parse --show-toplevel)"

git fetch -q origin
[[ -z $(git status --porcelain) ]] || { echo "the working tree has changes" >&2; exit 1; }
[[ $(git rev-parse HEAD) == $(git rev-parse origin/main) ]] || { echo "check out origin/main first" >&2; exit 1; }
grep -q "^version = \"$version\"$" Cargo.toml || { echo "Cargo.toml does not say version = \"$version\"" >&2; exit 1; }
! git rev-parse -q --verify "refs/tags/$tag" >/dev/null || { echo "$tag already exists" >&2; exit 1; }

git tag -a "$tag" -m "derp $version"
git push -q origin "$tag"
gh release create "$tag" --repo "$repo" --title "derp $version" --notes "Install with Homebrew:

\`\`\`sh
brew tap mlogan/derp https://github.com/mlogan/derp
brew install mlogan/derp/derp
\`\`\`"

url=https://github.com/$repo/archive/refs/tags/$tag.tar.gz
sha=$(curl -sfL "$url" | shasum -a 256 | cut -d' ' -f1)
git switch -q -c "formula-$version"
# The bottle block is for the previous release; scripts/bottle.sh adds the new one.
sed -i '' -e '/^  bottle do$/,/^  end$/d' Formula/derp.rb
sed -i '' -e "s|^  url \".*\"$|  url \"$url\"|" -e "s|^  sha256 \".*\"$|  sha256 \"$sha\"|" -e '/^$/N;/^\n$/D' Formula/derp.rb
git commit -q -am "Formula: derp $version"
git push -q -u origin "formula-$version"
gh pr create --repo "$repo" --base main --head "formula-$version" \
    --title "Formula: derp $version" --body "Points the Homebrew formula at $tag."
