#!/usr/bin/env bash
# Aus dem Arbeitsverzeichnis gelangen keine lokalen Dateien ins Image.
set -euo pipefail

repo=jonasermert/medi-center-arbeitsprobe
package=medi-center-arbeitsprobe-server
tag=${1:-}
fail() { echo "$1" >&2; exit 1; }
[[ $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail 'Release-Tag im Format v1.2.3 angeben.'
version=${tag#v}
image=ghcr.io/jonasermert/$package:$version
export GH_HOST=github.com
[[ $(gh api "repos/$repo" --jq .private) == true ]] || fail 'Privates Repository erforderlich.'
[[ $(gh api "repos/$repo/releases/tags/$tag" --jq 'select(.draft == false) | .tag_name') == "$tag" ]] ||
  fail 'Kein veröffentlichtes Release für diesen Tag.'
sha=$(gh api "repos/$repo/commits/refs/tags/$tag" --jq .sha)
[[ $sha =~ ^[0-9a-f]{40}$ ]] || fail 'Commit nicht gefunden.'

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
api="users/jonasermert/packages/container/$package"
if details=$(gh api "$api" --jq '[.visibility, .repository.full_name] | join(" ")' 2>"$work/status"); then
  [[ $details == "private $repo" ]] || fail 'Paket ist öffentlich oder gehört zu einem anderen Projekt.'
  tags=$(gh api --paginate "$api/versions?per_page=100" --jq '.[].metadata.container.tags[]')
  if grep -Fxq "$version" <<< "$tags"; then
    fail 'Version existiert bereits.'
  fi
elif ! grep -q 'HTTP 404' "$work/status"; then
  cat "$work/status" >&2
  fail 'Paketstatus nicht prüfbar.'
fi

gh api "repos/$repo/tarball/$sha" | tar -xz -C "$work" --strip-components=1
actual=$(awk '/^version:/ {split($2,v,"[+]"); print v[1]}' "$work/app/pubspec.yaml")
[[ $actual == "$version" ]] || fail 'Tag und App-Version stimmen nicht überein.'

if [[ ${GITHUB_ACTIONS:-} == true ]]; then
  printf '%s' "$GH_TOKEN" | docker login ghcr.io -u jonasermert --password-stdin
fi
docker buildx build --platform linux/amd64,linux/arm64 \
  --label "org.opencontainers.image.source=https://github.com/$repo" \
  --label "org.opencontainers.image.version=$version" \
  --label "org.opencontainers.image.revision=$sha" \
  --label "org.opencontainers.image.description=MediFlow – Serverpod für die lokale Praxisdemo" \
  --tag "$image" --push "$work/backend"
docker buildx imagetools inspect "$image"
