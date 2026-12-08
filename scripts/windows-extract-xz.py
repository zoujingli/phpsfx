"""Unwrap XZ before passing a regular TAR file to the Windows SDK build."""

import lzma
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path


def extract(archive, target):
    with tempfile.TemporaryDirectory(prefix="phpsfx-xz-") as scratch:
        tar_file = Path(scratch) / "source.tar"
        with lzma.open(archive, "rb") as source, tar_file.open("wb") as output:
            shutil.copyfileobj(source, output, length=1024 * 1024)
        subprocess.run(
            [os.environ.get("PHPSFX_WINDOWS_TAR", "tar"), "-xf", tar_file,
             "-C", target, "--strip-components", "1"],
            stdin=subprocess.DEVNULL, check=True, timeout=180,
        )


if __name__ == "__main__":
    extract(*sys.argv[1:])
