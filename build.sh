#!/usr/bin/env bash
set -euo pipefail

usage() {
    cat <<'EOF'
Usage: ./build.sh [output.iso]

Build the T2 NixOS installer on macOS or Linux using xorriso, tar, and
either sha256sum or shasum. Downloads use curl.

To reuse files already downloaded, set these environment variables:
  BASE_ISO          t2linux v6.18.35 minimal ISO
  INSTALLER_BINARY  nixos-installer v0.5.7 x86_64-linux binary
  INSTALLER_SOURCE  nixos-installer source archive for commit cd91c13

Every input is checked against its pinned SHA-256. XORRISO may point to
the executable if it is outside PATH. The default output is
nixos-t2-iso-minimal-installer.iso.

WITH_APPLE_FIRMWARE=1 makes a local-use ISO with embedded Apple Broadcom
firmware. This requires Python 3 and zstd, and changes the default output
to nixos-t2-iso-minimal-installer-wifi.iso. For locally cached firmware,
set BROADCOM_ARCHIVE (t2-apple-fw commit d254342) and BCM4355_ARCHIVE
(apple-bcm-firmware-14.0-1-any.pkg.tar.zst). Set ZSTD if outside PATH.
EOF
}

fail() {
    printf '%s\n' "$*" >&2
    exit 1
}

case "${1:-}" in
    -h|--help) usage; exit 0 ;;
esac
[[ "$#" -le 1 ]] || { usage >&2; exit 1; }
with_apple_firmware=${WITH_APPLE_FIRMWARE:-0}
case "$with_apple_firmware" in
    0) default_output_iso=nixos-t2-iso-minimal-installer.iso ;;
    1) default_output_iso=nixos-t2-iso-minimal-installer-wifi.iso ;;
    *) fail 'WITH_APPLE_FIRMWARE must be 0 or 1.' ;;
esac
repo_dir=$(cd -- "$(dirname -- "$0")" && pwd -P)
output_iso=${1:-$default_output_iso}
output_dir=$(cd -- "$(dirname -- "$output_iso")" && pwd -P)
output_iso="$output_dir/$(basename -- "$output_iso")"
[[ ! -e "$output_iso" && ! -L "$output_iso" ]] || fail "Output already exists: $output_iso"
[[ -f "$repo_dir/INSTALL-T2.md" ]] || fail "Missing INSTALL-T2.md beside build.sh"

xorriso=${XORRISO:-xorriso}
zstd=${ZSTD:-zstd}
required_tools=("$xorriso" tar)
if [[ "$with_apple_firmware" == 1 ]]; then
    required_tools+=("$zstd" python3)
fi
for tool in "${required_tools[@]}"; do
    command -v "$tool" >/dev/null || fail "Required tool unavailable: $tool"
done
if command -v sha256sum >/dev/null; then
    sha256=(sha256sum)
elif command -v shasum >/dev/null; then
    sha256=(shasum -a 256)
else
    fail 'Install sha256sum or shasum.'
fi

work_dir=$(mktemp -d "$output_dir/.t2nixos-build.XXXXXXXX")
trap 'rm -rf -- "$work_dir"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

input_file() {
    local provided=$1 name=$2 url=$3 expected=$4
    local file digest
    if [[ -n "$provided" ]]; then
        file=$provided
    else
        command -v curl >/dev/null || fail "Install curl or provide the local file $name."
        file="$work_dir/$name"
        printf 'Downloading %s\n' "$name" >&2
        curl --fail --location --retry 3 --output "$file" "$url"
    fi
    [[ -f "$file" ]] || fail "Missing input: $file"
    printf 'Checking %s\n' "$name" >&2
    digest=$("${sha256[@]}" < "$file")
    [[ "${digest%% *}" == "$expected" ]] || fail "SHA-256 mismatch: $file"
    printf '%s\n' "$file"
}

base_iso=$(input_file "${BASE_ISO:-}" nixos-t2-iso-minimal.iso \
    https://github.com/t2linux/nixos-t2-iso/releases/download/v6.18.35/nixos-t2-iso-minimal.iso \
    29ec02ed3a1e35efd72089b9df339c00cf9a93e8474646e700d60d2a49683194)
installer_binary=$(input_file "${INSTALLER_BINARY:-}" nixos-installer-x86_64-linux \
    https://github.com/acup1/nixos-installer/releases/download/v0.5.7/nixos-installer-x86_64-linux \
    91a6431dc31eeb85371a67d833768c08cb95a4628971db6d59c1c6e55be5637e)
installer_commit=cd91c1314ba169c337dd0b2a5f609fcbae6ce02c
installer_source=$(input_file "${INSTALLER_SOURCE:-}" nixos-installer-v0.5.7-source.tar.gz \
    "https://codeload.github.com/acup1/nixos-installer/tar.gz/$installer_commit" \
    c57198a5bbb44c53e7bd09a517ecfd7344e080c6f3ca7251813cd6674d9be4a5)
payload_dir="$work_dir/t2-installer"
mkdir -p "$payload_dir/bin"
install -m 0755 "$installer_binary" "$payload_dir/nixos-installer"
install -m 0755 "$repo_dir/iso/bin/nixos-generate-config" "$payload_dir/bin/nixos-generate-config"
install -m 0644 "$repo_dir/apple-t2/nixos.nix" "$payload_dir/apple-t2.nix"
install -m 0644 "$installer_source" "$payload_dir/nixos-installer-v0.5.7-source.tar.gz"
tar -xOzf "$installer_source" "nixos-installer-$installer_commit/LICENSE" > "$payload_dir/COPYING"

staged_iso="$work_dir/output.iso"
iso_options=(
    -indev "$base_iso" -outdev "$staged_iso" -boot_image any replay
    -map "$repo_dir/iso/nixos-installer" /nixos-installer
    -map "$payload_dir" /t2-installer
    -map "$repo_dir/INSTALL-T2.md" /INSTALL-T2.md
)

if [[ "$with_apple_firmware" == 1 ]]; then
    broadcom_commit=d25434275e67a4230f1c5d27f0e32a41fb5de404
    broadcom_archive=$(input_file "${BROADCOM_ARCHIVE:-}" t2-apple-fw.tar.gz \
        "https://codeload.github.com/RNGDesign/t2-apple-fw/tar.gz/$broadcom_commit" \
        4e79164eab89aa4b72a386aa96e14d4725eee3f756f9579d194cabc1350d2f4c)
    bcm4355_archive=$(input_file "${BCM4355_ARCHIVE:-}" apple-bcm-firmware-14.0-1-any.pkg.tar.zst \
        https://github.com/NoaHimesaka1873/apple-bcm-firmware/releases/download/v14.0/apple-bcm-firmware-14.0-1-any.pkg.tar.zst \
        f2cd47d9e3fb9658f16997b2d9ace3033b57925b8c6ddd86ccc3d07d0c3e9559)

    firmware_dir="$payload_dir/firmware/brcm"
    mkdir -p "$firmware_dir" "$work_dir/broadcom" "$work_dir/bcm4355"
    tar -xzf "$broadcom_archive" -C "$work_dir/broadcom"
    broadcom_dir="$work_dir/broadcom/t2-apple-fw-$broadcom_commit"
    install -m 0644 "$broadcom_dir"/brcmfmac* "$broadcom_dir"/brcmbt* "$firmware_dir/"
    "$zstd" -dc -- "$bcm4355_archive" | tar -xf - -C "$work_dir/bcm4355"
    install -m 0644 "$work_dir/bcm4355/usr/lib/firmware/brcm"/brcmfmac4355c1-pcie.* "$firmware_dir/"
    [[ -s "$firmware_dir/brcmfmac4355c1-pcie.apple,hawaii.bin" ]] || fail 'Missing BCM4355 firmware.'

    # Both bootloaders already load this initrd from the pinned base image.
    initrd_path=/boot/nix/store/lby9a6hr5l22cdhag0890lgxzkj1jgm2-initrd-linux-t2-6.18.35/initrd
    "$xorriso" -indev "$base_iso" -osirrox on -extract "$initrd_path" "$work_dir/initrd"
    python3 "$repo_dir/iso/append-initrd.py" "$work_dir/initrd" \
        "$repo_dir/iso/initrd-switch-root-wifi.conf" "$work_dir/initrd-wifi"
    iso_options+=(-map "$work_dir/initrd-wifi" "$initrd_path")
fi

"$xorriso" "${iso_options[@]}"

mv -n -- "$staged_iso" "$output_iso"
[[ ! -e "$staged_iso" ]] || fail "Output already exists: $output_iso"
printf 'Built %s\n' "$output_iso"
