"""Append a root-owned systemd drop-in to the pinned NixOS initrd."""

import shutil
import sys
from pathlib import Path
from stat import S_IFREG


DROP_IN = (
    "nix/store/bq3zvar6fj3041qrdbdngzf9za0r1nbv-initrd-units/"
    "initrd-switch-root.service.d/90-t2-firmware.conf"
)


def pad(output):
    output.write(b"\0" * (-output.tell() % 4))


def write_cpio_entry(output, name, data, mode, inode):
    # Linux initramfs accepts a series of compressed and uncompressed newc archives.
    name = name.encode("ascii") + b"\0"
    fields = (inode, mode, 0, 0, 1, 0, len(data), 0, 0, 0, 0, len(name), 0)
    output.write(b"070701" + "".join(f"{field:08x}" for field in fields).encode("ascii"))
    output.write(name)
    pad(output)
    output.write(data)
    pad(output)


def main():
    initrd, drop_in, output = map(Path, sys.argv[1:])
    with initrd.open("rb") as source, output.open("xb") as result:
        shutil.copyfileobj(source, result)
        pad(result)
        write_cpio_entry(result, DROP_IN, drop_in.read_bytes(), S_IFREG | 0o644, 1)
        write_cpio_entry(result, "TRAILER!!!", b"", 0, 0)


if __name__ == "__main__":
    main()
