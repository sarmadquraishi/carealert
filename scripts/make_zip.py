"""Create CareAlert_Code.zip without build folders, node_modules, or secret keys."""

import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "CareAlert_Code.zip"

SKIP_DIR_NAMES = {
    "build",
    "node_modules",
    ".dart_tool",
    ".gradle",
    ".idea",
    "__pycache__",
}
SKIP_FILE_NAMES = {
    "google-services.json",
    "serviceAccountKey.json",
    "data.json",
    "CareAlert_Code.zip",
    "CareAlert_Assignment3.pdf",
    ".env",
}
SKIP_SUFFIXES = {".iml"}


def should_skip(path: Path) -> bool:
    if any(part in SKIP_DIR_NAMES for part in path.parts):
        return True
    if path.name in SKIP_FILE_NAMES:
        return True
    if path.name.startswith("_tmp"):
        return True
    if path.suffix in SKIP_SUFFIXES:
        return True
    return False


def main() -> None:
    include_roots = [
        ROOT / "carealert",
        ROOT / "backend",
        ROOT / "screenshots",
        ROOT / "test_output",
        ROOT / "scripts",
        ROOT / "README.md",
    ]
    if OUT.exists():
        OUT.unlink()
    with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as zf:
        for item in include_roots:
            if item.is_file():
                zf.write(item, item.relative_to(ROOT).as_posix())
                continue
            for path in item.rglob("*"):
                if path.is_file() and not should_skip(path.relative_to(ROOT)):
                    zf.write(path, path.relative_to(ROOT).as_posix())
    print(f"Wrote {OUT} ({OUT.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
