#!/bin/bash
# Build the rage binary packages (.deb), one per architecture for every suite,
# from upstream's own release .debs.
#
# Upstream's glibc .debs (rage_<ver>-1_<arch>.deb) carry what the tarballs
# lack: the man pages and the bash, zsh, fish and elvish completions. The
# binaries need only glibc >= 2.34 and libgcc_s, so one package per
# architecture installs on every suite. rage-mount (FUSE) is built for amd64
# only; it mounts through fusermount3 or fusermount, so amd64 also depends on
# fuse3 | fuse. Upstream's man pages are duplicated under man1/man1/; only
# the man1/ copies are kept.
#
# Produces: rage_<ver>-<build>~gaofn_<arch>.deb
#
# Usage: ./build_debian.sh <rage_version> <build_version> [amd64|arm64|armhf|all]
set -euo pipefail

rage_VERSION="${1:-}"
BUILD_VERSION="${2:-}"
ARCH="${3:-all}"

if [ -z "$rage_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <rage_version> <build_version> [architecture]" >&2
    echo "Example: $0 0.13.0 1 all" >&2
    echo "Supported architectures: amd64, arm64, armhf, all" >&2
    exit 1
fi

# Extra Depends per architecture (rage-mount exists on amd64 only)
get_extra_depends() {
    case "$1" in
        amd64) echo ", fuse3 | fuse" ;;
        *) echo "" ;;
    esac
}

build_architecture() {
    local build_arch=$1 dir f
    case "$build_arch" in
        amd64|arm64|armhf) ;;
        *) echo "❌ Unsupported architecture: $build_arch (rage-debian ships amd64, arm64, armhf)" >&2; return 1 ;;
    esac
    dir="rage-linux-${build_arch}"

    echo "Building for architecture: $build_arch"
    rm -rf "$dir" "$dir.deb"
    if ! wget -q "https://github.com/str4d/rage/releases/download/v${rage_VERSION}/rage_${rage_VERSION}-1_${build_arch}.deb" -O "$dir.deb"; then
        echo "❌ Failed to download rage_${rage_VERSION}-1_${build_arch}.deb" >&2
        return 1
    fi
    dpkg-deb -x "$dir.deb" "$dir"
    rm -f "$dir.deb"
    for f in usr/bin/rage usr/bin/rage-keygen usr/share/man/man1/rage.1.gz usr/share/man/man1/rage-keygen.1.gz \
             usr/share/bash-completion/completions/rage usr/share/zsh/vendor-completions/_rage \
             usr/share/fish/vendor_completions.d/rage.fish usr/share/elvish/lib/rage.elv; do
        if [ ! -f "$dir/$f" ]; then
            echo "❌ Unexpected package layout: $f not found in rage_${rage_VERSION}-1_${build_arch}.deb" >&2
            return 1
        fi
    done
    if [ "$build_arch" = amd64 ] && [ ! -f "$dir/usr/bin/rage-mount" ]; then
        echo "❌ rage-mount missing from the amd64 package" >&2
        return 1
    fi
    # Upstream's duplicate man pages and its own doc dir (ours replaces it)
    rm -rf "$dir/usr/share/man/man1/man1" "$dir/usr/share/doc"

    # One package for every suite; ~gaofn keeps it below a distro's own build.
    FULL_VERSION="${rage_VERSION}-${BUILD_VERSION}~gaofn_${build_arch}"
    echo "  Building $FULL_VERSION"

    docker build . -t "rage-$build_arch" \
        --build-arg rage_VERSION="$rage_VERSION" \
        --build-arg BUILD_VERSION="$BUILD_VERSION" \
        --build-arg FULL_VERSION="$FULL_VERSION" \
        --build-arg ARCH="$build_arch" \
        --build-arg EXTRA_DEPENDS="$(get_extra_depends "$build_arch")" \
        --build-arg RAGE_RELEASE="$dir"

    id="$(docker create "rage-$build_arch")"
    docker cp "$id:/rage_$FULL_VERSION.deb" - > "./rage_$FULL_VERSION.deb"
    docker rm "$id" > /dev/null
    # docker cp streams a tar; unpacking it leaves the real .deb in place (trap 5)
    tar -xf "./rage_$FULL_VERSION.deb"

    rm -rf "$dir"
    echo "✅ Successfully built for $build_arch"
}

if [ "$ARCH" = "all" ]; then
    # Upstream publishes glibc .debs for amd64, arm64 and armhf.
    for build_arch in amd64 arm64 armhf; do
        echo "==========================================="
        echo "Building for architecture: $build_arch"
        echo "==========================================="
        build_architecture "$build_arch"
        echo ""
    done
    echo "🎉 All architectures built successfully!"
    ls -la rage_*.deb
else
    build_architecture "$ARCH"
fi
