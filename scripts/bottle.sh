#!/bin/bash
# Build a Homebrew bottle of the formula's release on this Mac, attach it to
# that GitHub release, and open a PR that adds it to the formula, so that
# installs pour the bottle instead of building with Homebrew's rust. Run it
# after the PR from scripts/release.sh merges.
#
#   scripts/bottle.sh
set -euo pipefail

repo=mlogan/derp
cd "$(git rev-parse --show-toplevel)"
here=$PWD
git fetch -q origin
[[ -z $(git status --porcelain) ]] || { echo "the working tree has changes" >&2; exit 1; }
[[ $(git rev-parse HEAD) == $(git rev-parse origin/main) ]] || { echo "check out origin/main first" >&2; exit 1; }
version=$(sed -n 's|^  url ".*/v\([0-9.]*\)\.tar\.gz"$|\1|p' Formula/derp.rb)
[[ -n $version ]] || { echo "no release url in Formula/derp.rb" >&2; exit 1; }
tag=v$version

# Homebrew would otherwise remove formulae it thinks are unused.
export HOMEBREW_NO_AUTOREMOVE=1 HOMEBREW_NO_AUTO_UPDATE=1
had_rust=0
if brew list --formula rust >/dev/null 2>&1; then had_rust=1; fi

brew tap mlogan/derp https://github.com/mlogan/derp
tap=$(brew --repository mlogan/derp)
git -C "$tap" pull -q --ff-only
brew uninstall --ignore-dependencies mlogan/derp/derp 2>/dev/null || true
brew install --build-bottle mlogan/derp/derp

work=$(mktemp -d)
cd "$work"
brew bottle --json --root-url "https://github.com/$repo/releases/download/$tag" mlogan/derp/derp
json=$(ls ./*.bottle.json)
read -r local_file file < <("${PYTHON:-/usr/bin/python3}" -c '
import json, sys
tags = next(iter(json.load(open(sys.argv[1])).values()))["bottle"]["tags"]
t = next(iter(tags.values()))
print(t["local_filename"], t["filename"])' "$json")
mv "$local_file" "$file"
gh release upload "$tag" "$file" --repo "$repo" --clobber

brew bottle --merge --write --no-commit "$json"
cd "$here"
git switch -q -c "bottle-$version"
cp "$tap/Formula/derp.rb" Formula/derp.rb
git -C "$tap" checkout -q -- Formula/derp.rb
git commit -q -am "Formula: bottle for derp $version"
git push -q -u origin "bottle-$version"
gh pr create --repo "$repo" --base main --head "bottle-$version" \
    --title "Formula: bottle for derp $version" --body "Adds the $tag bottle built by scripts/bottle.sh."

if [[ $had_rust == 0 ]]; then
    # Homebrew's rust links a cargo that shadows rustup's. Formulae poured from
    # bottles still list it as a build dependency, which uninstall would refuse.
    brew uninstall --ignore-dependencies rust
fi
