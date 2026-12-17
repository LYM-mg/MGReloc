"""Write the release tag verbatim into each localized README version label."""

import argparse
import re
from pathlib import Path


LABELS = {
    "README.md": ("最新版本：", "）"),
    "README_en.md": ("latest version: ", ")"),
    "README_ja.md": ("最新バージョン：", "）"),
    "README_ar.md": ("أحدث إصدار: ", ")"),
}


def update_versions(root, tag):
    if not tag or any(character in tag for character in "\r\n"):
        raise ValueError("A nonempty, single-line release tag is required")
    updates = {}
    for name, (label, closing) in LABELS.items():
        path = Path(root) / name
        text = path.read_text(encoding="utf-8")
        pattern = re.escape(label) + r"[^\r\n]*?" + re.escape(closing)
        if len(re.findall(pattern, text)) != 1:
            raise ValueError(f"Expected exactly one latest-version label in {name}")
        updates[path] = re.sub(pattern, lambda _: label + tag + closing, text)
    for path, text in updates.items():
        path.write_text(text, encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("tag")
    args = parser.parse_args()
    update_versions(args.root, args.tag)
