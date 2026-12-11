#!/usr/bin/env python3
"""Check local page and asset links in a rendered Quarto website."""

from __future__ import annotations

import argparse
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urljoin, urlsplit


def srcset_urls(value: str):
    """Read srcset URL tokens, leaving commas inside data URLs intact."""
    remaining = value
    while remaining:
        remaining = remaining.lstrip(" \t\n\r\f,")
        if not remaining:
            return
        fields = remaining.split(None, 1)
        token = fields[0]
        remaining = fields[1] if len(fields) == 2 else ""
        yield token.rstrip(",")
        if not token.endswith(","):
            # Width/pixel-density descriptors end at the next candidate comma.
            _, separator, remaining = remaining.partition(",")
            if not separator:
                return


class PageLinks(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.base = None
        self.links = []

    def handle_starttag(self, tag, attrs):
        attributes = dict(attrs)
        if tag == "base" and self.base is None:
            self.base = attributes.get("href")
            return
        for name in ("href", "src", "poster"):
            value = attributes.get(name)
            if value is not None:
                self.links.append((self.getpos()[0], value))
        if tag == "object" and attributes.get("data"):
            self.links.append((self.getpos()[0], attributes["data"]))
        if attributes.get("srcset"):
            self.links.extend(
                (self.getpos()[0], value)
                for value in srcset_urls(attributes["srcset"])
            )

    handle_startendtag = handle_starttag


def check_site(site: Path) -> tuple[int, int, list[str]]:
    site = site.resolve()
    pages = sorted(site.rglob("*.html"))
    if not pages:
        return 0, 0, [f"No HTML pages found in {site}"]
    checked = set()
    problems = []
    local_origin = "https://site-check.invalid"
    for page in pages:
        relative_page = page.relative_to(site).as_posix()
        parser = PageLinks()
        parser.feed(page.read_text(encoding="utf-8"))
        document_url = f"{local_origin}/{relative_page}"
        base_url = urljoin(document_url, parser.base or "")
        for line, value in parser.links:
            value = value.strip()
            if not value or value.startswith("#"):
                continue
            original = urlsplit(value)
            # External links, protocol-relative URLs, data, and other schemes
            # do not name files inside this rendered website.
            if original.scheme or original.netloc:
                continue
            resolved = urlsplit(urljoin(base_url, value))
            if resolved.netloc != "site-check.invalid":
                continue
            target = site / unquote(resolved.path).lstrip("/")
            key = (relative_page, str(target))
            if key in checked:
                continue
            checked.add(key)
            if target.is_dir():
                target = target / "index.html"
            if not target.is_file():
                problems.append(f"{relative_page}:{line}: missing {value}")
    return len(pages), len(checked), problems


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("site", nargs="?", type=Path, default=Path("_site"))
    args = parser.parse_args()
    pages, links, problems = check_site(args.site)
    if problems:
        print("Website link check failed:")
        for problem in problems:
            print(f"  {problem}")
        print(f"Checked {pages} HTML pages and {links} local references.")
        return 1
    print(f"Website links OK: {pages} HTML pages, {links} local references.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
