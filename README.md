# The rigeda website

The site of [rigeda](https://github.com/rigeda/rigeda), the cross-platform, fully customizable schematic editor.
It is plain HTML and CSS, published by GitHub Pages: every push to `master` runs `.github/workflows/pages.yml`,
which publishes the files as they are.

| Path | What it is |
|---|---|
| `index.html`, `css/style.css` | the home page |
| `images/hero.png` | the hero image (how it is made: `images/hero-src/README.md`) |
| `images/icon*.png`, `favicon.ico` | rigeda's icon |
| `wiki/rigeda.html` | the documentation wiki (TiddlyWiki Classic), to be published with LuaTiddly |
| `tools/mirror.lua` | makes the hero image from screenshots |

To look at the site before pushing: open `index.html` in a browser.
