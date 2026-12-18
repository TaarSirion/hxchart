#!/usr/bin/env python3
from pathlib import Path

PAGES_DIR = Path(__file__).resolve().parent
CORE_DIR = PAGES_DIR.parent.parent
SHELL_PATH = PAGES_DIR / "html" / "index.html"
TEMPLATE_PATH = PAGES_DIR / "demos.html"
OUTPUT_PATH = CORE_DIR / "docs" / "demos.html"

START_MARKER = "<!-- HTML_DEMO_START -->"
END_MARKER = "<!-- HTML_DEMO_END -->"
PLACEHOLDER = "<!-- HTML_DEMO_SHELL -->"


def extract_shell(markup: str) -> str:
    start = markup.index(START_MARKER) + len(START_MARKER)
    end = markup.index(END_MARKER)
    return markup[start:end].strip()


def main() -> None:
    shell = extract_shell(SHELL_PATH.read_text())
    template = TEMPLATE_PATH.read_text()
    if template.count(PLACEHOLDER) != 1:
        raise SystemExit(f"Expected one {PLACEHOLDER} in {TEMPLATE_PATH}")
    OUTPUT_PATH.write_text(template.replace(PLACEHOLDER, shell))


if __name__ == "__main__":
    main()
