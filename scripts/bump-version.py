"""Advance the next build's versions in the XcodeGen source of truth."""

import re
import sys
from pathlib import Path


def bump_versions(text):
    patterns = {
        "MARKETING_VERSION": r'^(\s*MARKETING_VERSION: )"(\d+\.\d+\.\d+)"\s*$',
        "CURRENT_PROJECT_VERSION": r'^(\s*CURRENT_PROJECT_VERSION: )"(\d+)"\s*$',
    }
    for key, pattern in patterns.items():
        if len(list(re.finditer(pattern, text, re.MULTILINE))) != 1:
            raise ValueError(f"Expected exactly one quoted numeric {key}")

    for key, pattern in patterns.items():
        def replace(match):
            parts = match[2].split(".")
            parts[-1] = str(int(parts[-1]) + 1)
            version = ".".join(parts)
            print(f"{key}: {match[2]} -> {version}")
            return f'{match[1]}"{version}"'

        text = re.sub(pattern, replace, text, flags=re.MULTILINE)
    return text


if __name__ == "__main__":
    path = Path(sys.argv[1] if len(sys.argv) > 1 else "project.yml")
    path.write_text(bump_versions(path.read_text(encoding="utf-8")), encoding="utf-8")