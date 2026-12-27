#!/bin/bash
# Builds the signed apt repository in <out> from the release files in <in>:
# the pm Linux archives and the desktop app's .deb.
# Needs dpkg-deb, apt-ftparchive and the signing key imported into gpg.
set -euo pipefail

IN="$(cd "$1" && pwd)"
mkdir -p "$2"
OUT="$(cd "$2" && pwd)"
SOURCE_DIR="$(cd "$(dirname "$0")" && pwd)"
WORK_DIR=$(mktemp -d)
trap 'rm -rf "$WORK_DIR"' EXIT

for archive in "$IN"/apm-v*-linux_*.tar.gz; do
    name=$(basename "$archive" .tar.gz)
    version=${name#apm-v}
    version=${version%-linux_*}
    arch=${name##*_}
    root="$WORK_DIR/$arch"

    # The same release always gives the same .deb.
    SOURCE_DATE_EPOCH=$(tar -tvzf "$archive" --full-time --utc "$name" | awk '{print $4, $5 "Z"}' | date -u -f - +%s)
    export SOURCE_DATE_EPOCH

    tar -xzf "$archive" -C "$WORK_DIR"
    install -Dm755 "$WORK_DIR/$name" "$root/usr/bin/pm"
    install -Dm644 "$SOURCE_DIR/pm/copyright" "$root/usr/share/doc/pm/copyright"
    install -d "$root/DEBIAN"
    sed -e "s/{{version}}/$version/" -e "s/{{arch}}/$arch/" \
        -e "s/{{size}}/$(du -k --apparent-size "$root/usr/bin/pm" | cut -f1)/" \
        "$SOURCE_DIR/pm/control" > "$root/DEBIAN/control"
    # xz, because older Debian cannot read zstd packages.
    dpkg-deb -Zxz --root-owner-group --build "$root" "$OUT/pm_${version}_${arch}.deb"
done

cp "$IN"/APM-*-linux-*.deb "$OUT/"

cd "$OUT"
rm -f Packages Packages.gz Release Release.gpg InRelease apm.asc
apt-ftparchive packages . | sed 's#^Filename: \./#Filename: #' > "$WORK_DIR/Packages"
mv "$WORK_DIR/Packages" .
gzip -9nk Packages
apt-ftparchive \
    -o APT::FTPArchive::Release::Origin=APM \
    -o APT::FTPArchive::Release::Label=APM \
    -o APT::FTPArchive::Release::Suite=stable \
    -o APT::FTPArchive::Release::Architectures="amd64 arm64" \
    release . > "$WORK_DIR/Release"
mv "$WORK_DIR/Release" .
gpg --batch --yes --armor --detach-sign --output Release.gpg Release
gpg --batch --yes --clearsign --output InRelease Release
gpg --batch --yes --armor --export > apm.asc
