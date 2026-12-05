#!/bin/sh
# Build the patched sing-box (README.md).
# Clones upstream at the commit pinned in build.conf, applies
# the patches, builds linux/arm64 (the router's image) and linux/amd64 (the
# controller's `sing-box check`) with the pinned Go version (go on PATH,
# GOTOOLCHAIN=local), and keeps each binary only if its SHA-256 matches the
# pin. With --image, also builds the arm64 image with podman.
#   ./build.sh [--image REPOSITORY]
# Output: out/<version>/sing-box-{arm64,amd64}
set -eu
root=$(cd "$(dirname "$0")" && pwd)
dir=$root
setting() {
	sed -n "s/^$1=\([^ #]*\).*/\1/p" "$dir/build.conf"
}
image=
if [ "${1:-}" = --image ]; then
	image=${2:?--image needs a repository, e.g. ghcr.io/nosini/sing-box}
elif [ $# -gt 0 ]; then
	echo "usage: ./build.sh [--image REPOSITORY]" >&2
	exit 2
fi
version=$(setting version)-$(setting build)
commit=$(setting commit)
go_version=$(setting go_version)

found=$(GOTOOLCHAIN=local go env GOVERSION)
if [ "$found" != "$go_version" ]; then
	echo "build.sh: need $go_version on PATH, found $found" >&2
	exit 1
fi
out=$root/out/$version
mkdir -p "$out"
work=$(mktemp -d "$out/build.XXXXXX")
trap 'rm -rf "$work"' EXIT
git init --quiet "$work/src"
git -C "$work/src" fetch --quiet --depth 1 https://github.com/SagerNet/sing-box.git "$commit"
git -C "$work/src" -c advice.detachedHead=false checkout --quiet FETCH_HEAD
if [ "$(git -C "$work/src" rev-parse HEAD)" != "$commit" ]; then
	echo "build.sh: fetched $(git -C "$work/src" rev-parse HEAD), not $commit" >&2
	exit 1
fi
for patch in "$dir"/patches/*.patch; do
	git -C "$work/src" apply "$patch"
done
tags=$(cat "$work/src/release/DEFAULT_BUILD_TAGS_OTHERS")
ldflags=$(cat "$work/src/release/LDFLAGS")
for arch in arm64 amd64; do
	(cd "$work/src" && CGO_ENABLED=0 GOOS=linux GOARCH=$arch GOTOOLCHAIN=local GOFLAGS='' \
		go build -trimpath -buildvcs=false -tags "$tags" -o "$work/sing-box-$arch" \
		-ldflags "-X github.com/sagernet/sing-box/constant.Version=$version $ldflags -s -w -buildid=" \
		./cmd/sing-box)
	built=$(sha256sum "$work/sing-box-$arch" | cut -d' ' -f1)
	expected=$(setting "sha256_$arch")
	if [ "$built" != "$expected" ]; then
		echo "build.sh: $arch built $built, expected $expected; not kept" >&2
		exit 1
	fi
	mv "$work/sing-box-$arch" "$out/sing-box-$arch"
	echo "$out/sing-box-$arch ($built)"
done
if [ -n "$image" ]; then
	context=$work/image
	mkdir "$context"
	cp "$out/sing-box-arm64" "$context/sing-box"
	# IMAGE_SOURCE: the repository URL, so that GitHub links the package.
	podman build --quiet --platform linux/arm64 --timestamp 0 \
		${IMAGE_SOURCE:+--label "org.opencontainers.image.source=$IMAGE_SOURCE"} \
		-f "$dir/Dockerfile" -t "$image:v$version" "$context"
	echo "Built $image:v$version; push it with: podman push --digestfile $out/digest $image:v$version"
fi
