#!/bin/sh
# Prepare versioned firmware assets after an OpenWrt build.
# Usage: scripts/rename-firmware.sh <version>   (e.g. v1.0 or v2.0)

set -e

ver="${1:-}"
if [ -z "$ver" ]; then
	echo "usage: $0 <version> (e.g. v2.0)" >&2
	exit 2
fi

bin_dir="${BIN_DIR:-bin/targets/zte/zx279133}"
src_bin="$bin_dir/zwrt-zte-zx279133-zte_g7615v2-squashfs-sysupgrade.bin"
src_itb="$bin_dir/zwrt-zte-zx279133-zte_g7615v2-initramfs.itb"
src_manifest="$bin_dir/zwrt-zte-zx279133-zte_g7615v2.manifest"
bin_name="zwrt-zte_g7615v2-squashfs-sysupgrade-$ver.bin"
itb_name="zwrt-zte_g7615v2-initramfs-$ver.itb"
out_dir="${RELEASE_ASSETS_DIR:-release-assets}"

for f in "$src_bin" "$src_itb" "$src_manifest"; do
	if [ ! -f "$f" ]; then
		echo "missing build output: $f" >&2
		exit 1
	fi
done

mv -f "$src_bin" "$bin_dir/$bin_name"
mv -f "$src_itb" "$bin_dir/$itb_name"

mkdir -p "$out_dir"
cp -f "$bin_dir/$bin_name" "$out_dir/$bin_name"
cp -f "$bin_dir/$itb_name" "$out_dir/$itb_name"
cp -f "$src_manifest" "$out_dir/manifest-$ver.txt"
(
	cd "$out_dir"
	sha256sum "$bin_name" "$itb_name" > "sha256sums-$ver.txt"
)

echo "firmware renamed in $bin_dir:"
echo "  $bin_name"
echo "  $itb_name"
echo "release assets prepared in $out_dir/:"
echo "  $bin_name"
echo "  $itb_name"
echo "  sha256sums-$ver.txt"
echo "  manifest-$ver.txt"
