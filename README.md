# The rigeda website

The site of [rigeda](https://github.com/rigeda/rigeda), the cross-platform, fully customizable schematic editor.
It is plain HTML and CSS, published by GitHub Pages: every push to `master` runs `.github/workflows/pages.yml`,
which publishes the files as they are.

| Path | What it is |
|---|---|
| `index.html`, `css/style.css` | the home page |
| `docs/`, `css/docs.css` | the documentation pages, made by LuaTiddly from the wiki (do not edit them by hand) |
| `wiki/rigeda.html` | the documentation wiki (TiddlyWiki Classic); its tiddlers tagged Published are the pages |
| `tools/checktutorials.lua` | checks the code in the tutorials against their plugins in rigeda |
| `tools/readme2tw.lua` | makes the documentation tiddlers from rigeda's README.md (rigeda's `tools/apidoc.lua` makes the API reference ones) |
| `plugins/catalog.lua` | the catalog of plugins: the ones rigeda ships and the ones we recommend (a pull request adding an entry suggests one) |
| `tools/plugins2tw.lua` | makes the All plugins page and a page per plugin from the catalog and each plugin's README |
| `tools/md2tw.lua` | Markdown to WikiText, for readme2tw.lua and plugins2tw.lua |
| `tools/luatiddly/` | LuaTiddly's configuration and the page template for the docs |
| `images/hero.png` | the hero image (how it is made: `images/hero-src/README.md`) |
| `images/icon*.png`, `favicon.ico` | rigeda's icon |
| `tools/mirror.lua` | makes the hero image from screenshots |

To look at the site before pushing: open `index.html` in a browser.

## Update the documentation

1. If rigeda's README changed, make the pages from it (each is a `.tw2.txt` file, listed in `pages.txt`):
   ```
   lua tools/readme2tw.lua ../rigeda/README.md <a folder>
   ```
   and put them in the wiki, each with the title and tags `pages.txt` gives it:
   ```
   python -I tw_classic.py add --wiki wiki/rigeda.html --title "<title>" --tags "<tags>" --replace --text-file "<folder>/<title>.tw2.txt"
   ```
   The API reference pages come from rigeda's source the same way: from `rigeda/src`, run
   `lua ../tools/apidoc.lua <a folder>` and put its pages in the wiki as above (they are made again each time: do not
   edit them in the wiki).
   (Or edit the tiddlers in the wiki itself. A tiddler tagged Published is a page; tag it excludeWikiWords too.
   If the wiki is open in a browser, reload it before saving there.)

   The plugins' pages come from `plugins/catalog.lua` and each plugin's README, read from the checkouts beside this
   folder (`../rigeda`, `../switchcap`; or give one: `switchcap=<folder>`):
   ```
   lua tools/plugins2tw.lua <a folder>
   ```
   and go in the wiki the same way. A new plugin in the catalog is a new page: run it again and add the page.

   The tutorials are written in the wiki only: the page Tutorials lists them, and each is tagged Tutorial. Its
   plugin is in rigeda (`doc/tutorials/<name>/init.lua`, which the page names), where rigeda's tests run it. Its
   code blocks must be parts of that file and its last one the whole file; check them with
   ```
   lua tools/checktutorials.lua
   ```
2. Make the pages with LuaTiddly (Lua 5.3):
   ```
   lua <LuaTiddly>/Source/InternalC/LuaTiddly.lua tools/luatiddly/Config.lua
   ```
   It exports the Published tiddlers with headless Chrome, puts each in `tools/luatiddly/docpage.html`, and copies
   the pages that are new or changed into `docs/` (the run's files are in `build/`, which git ignores).
3. A new page also needs its link in the template's list (`docpage.html`) and on the home page.
4. Commit and push.
