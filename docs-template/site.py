"""Write a stage's docs/_quarto.yml from its docs/site.yml, so every lowpoly site shares one
look, footer and Pipeline menu (quarto-hi package-docs style).

    python docs-template/site.py <repo>/docs        (make docs-sync does every stage)

site.yml keys: title, description, repo (GitHub name), navbar (list of {text: href}),
sidebar (Quarto sidebar contents), optional pre_render and resources.
"""

from __future__ import annotations

import shutil
import sys
from pathlib import Path

import yaml

TEMPLATE = Path(__file__).resolve().parent
FOOTER = "© 2026 Helga Ingimundardóttir, University of Iceland"
PIPELINE = [
    ("lowpoly (overview)", "https://hi-idn.github.io/lowpoly/"),
    ("lowpoly-trace: PDF to SVG", "https://hi-idn.github.io/lowpoly-trace/"),
    ("lowpoly-fold: SVG to 3D", "https://hi-idn.github.io/lowpoly-fold/"),
    ("lowpoly-unfold: 3D to template", "https://hi-idn.github.io/lowpoly-unfold/"),
    ("papercraft-nester: sheets", "https://tungufoss.github.io/papercraft-nester/"),
]
HEADER = """<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Jost:wght@400;500;600;700;800;900&display=swap" rel="stylesheet">
<link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.7.2/css/all.min.css" crossorigin="anonymous" referrerpolicy="no-referrer">
"""


class DocsSite:
    def __init__(self, folder: Path):
        self.folder = folder
        self.spec = yaml.safe_load((folder / "site.yml").read_text(encoding="utf-8"))

    def config(self) -> dict:
        s, repo = self.spec, self.spec["repo"]
        site_url = f"https://hi-idn.github.io/{repo}/"
        project = {"type": "website", "output-dir": "_site",
                   "resources": ["styles/hi-watermark.css", "img/hi/hi_logo.svg", *s.get("resources", [])]}
        if s.get("render"):
            project["render"] = s["render"]
        if s.get("pre_render"):
            project["pre-render"] = s["pre_render"]
        menu = [{"text": text, "href": href} for text, href in PIPELINE if href != site_url]
        return {
            "project": project,
            "lang": "en",
            "website": {
                "title": s["title"], "description": s["description"], "site-url": site_url,
                "repo-url": f"https://github.com/HI-IDN/{repo}", "repo-subdir": "docs",
                "repo-actions": ["edit", "issue"], "favicon": "img/hi/favicon.svg",
                "page-navigation": True, "search": {"location": "navbar", "type": "overlay"},
                "navbar": {
                    "logo": "img/hi/hi_named_logo-en.svg", "logo-alt": "University of Iceland",
                    "background": "primary",
                    "left": [{"text": t, "href": h} for item in s["navbar"] for t, h in item.items()],
                    "right": [{"text": "Pipeline", "menu": menu},
                              {"icon": "github", "href": f"https://github.com/HI-IDN/{repo}",
                               "aria-label": "Source on GitHub"}],
                },
                "sidebar": {"style": "floating", "collapse-level": 1, "contents": s["sidebar"]},
                "page-footer": {"left": FOOTER,
                                "right": [{"text": "quarto-hi", "href": "https://github.com/HI-IDN/quarto-hi"}]},
            },
            "format": {"html": {"theme": ["cosmo", "styles/hi-site.scss"], "css": "styles/hi-watermark.css",
                                "include-in-header": [{"text": HEADER}], "toc": True,
                                "code-copy": True, "code-overflow": "wrap"}},
            "execute": {"echo": False, "warning": False, "message": False},
        }

    def write(self) -> None:
        for sub in ("styles", "img/hi"):
            shutil.copytree(TEMPLATE / sub, self.folder / sub, dirs_exist_ok=True)
        shutil.copy2(TEMPLATE / "publish.sh", self.folder / "publish.sh")
        text = ("# Written by lowpoly's docs-template/site.py from site.yml: edit site.yml, then run\n"
                "# `make docs-sync` in the lowpoly umbrella (or python docs-template/site.py docs).\n")
        text += yaml.safe_dump(self.config(), sort_keys=False, allow_unicode=True, width=120)
        (self.folder / "_quarto.yml").write_text(text, encoding="utf-8")


if __name__ == "__main__":
    for arg in sys.argv[1:]:
        DocsSite(Path(arg)).write()
        print(f"wrote {arg}/_quarto.yml")
