#!/usr/bin/env bash
# Bump PKGBUILD to upstream's latest Kite release when it is newer and ships
# the Linux desktop archive. Prints the new version on stdout when it bumped,
# nothing otherwise. Run from the repository root.
set -euo pipefail

repo=kite-org/kite
current=$(sed -n 's/^pkgver=//p' PKGBUILD)

auth=()
if [[ -n ${GH_API_TOKEN:-} ]]; then
  auth=(-H "Authorization: Bearer ${GH_API_TOKEN}")
fi

# releases/latest skips drafts and prereleases.
release=$(curl -fsSL "${auth[@]}" -H 'Accept: application/vnd.github+json' \
  "https://api.github.com/repos/${repo}/releases/latest")
tag=$(jq -r .tag_name <<<"$release")
latest=${tag#v}

if [[ ! $latest =~ ^[0-9]+(\.[0-9]+)*$ ]]; then
  echo "unexpected upstream tag: ${tag}" >&2
  exit 1
fi

if [[ $(vercmp "$latest" "$current") -le 0 ]]; then
  echo "up to date: ${current} (upstream ${latest})" >&2
  exit 0
fi

asset="kite-${latest}-linux-amd64.tar.gz"
if ! jq -e --arg a "$asset" '.assets | any(.name == $a)' <<<"$release" >/dev/null; then
  # Upstream says desktop packages can land after the release itself.
  echo "upstream ${latest} has no ${asset} yet; will retry on the next run" >&2
  exit 0
fi

echo "bumping ${current} -> ${latest}" >&2
sed -i -e "s/^pkgver=.*/pkgver=${latest}/" -e "s/^pkgrel=.*/pkgrel=1/" PKGBUILD

sums=$(makepkg -g 2>/dev/null)
sources=$(makepkg --printsrcinfo | sed -n 's/^\tsource = //p')
python3 - "$sums" "$sources" <<'EOF'
import re, sys
sums = re.findall(r"'([^']*)'", sys.argv[1])
sources = sys.argv[2].splitlines()
if not sums or len(sums) != len(sources):
    sys.exit(f"{len(sums)} checksums for {len(sources)} sources")
# The update manifest is authenticated by upstream's signature (see
# PKGBUILD) and may be re-uploaded, so it stays unpinned.
sums = ["SKIP" if s.split("::")[0].startswith("update-linux-amd64-") else h
        for s, h in zip(sources, sums)]
block = "sha256sums=(" + "\n            ".join(f"'{h}'" for h in sums) + ")"
path = "PKGBUILD"
text = open(path).read()
new, n = re.subn(r"sha256sums=\([^)]*\)", lambda _: block, text)
if n != 1:
    sys.exit("could not find sha256sums in PKGBUILD")
open(path, "w").write(new)
EOF

makepkg --printsrcinfo > .SRCINFO
echo "$latest"
