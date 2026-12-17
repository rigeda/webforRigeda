-- LuaTiddly configuration for rigeda's documentation pages (docs/ of this site).
-- > lua <LuaTiddly>/Source/InternalC/LuaTiddly.lua <this site>/tools/luatiddly/Config.lua
-- It exports the tiddlers of wiki/rigeda.html tagged Published, puts each in docpage.html and copies the
-- pages that are new or changed into docs/. See the site's README.

-- The site's folder, from where this file is
local here = debug.getinfo(1, "S").source:match("^@(.*)[/\\]") or "."
local SITE = here:gsub("\\", "/"):gsub("/tools/luatiddly$", "")

EXPORT = {
	WIKI = SITE.."/wiki/rigeda.html",
	TAG = "Published",
}
CURRDIR = SITE.."/build/export"	-- the export goes to a fresh export, export(1), ... (build/ is not in git)
OUTDIR = SITE.."/build/output"	-- the pages are made in a fresh output, output(1), ...
ASSETDIR = SITE.."/wiki"		-- images and documents the tiddlers link are relative to the wiki
TEMPLATE = SITE.."/tools/luatiddly/docpage.html"

-- Links between pages are made absolute with this. GitHub Pages sends rigeda.github.io/webforRigeda to the custom
-- domain once it is set, so these keep working; change it to https://rigeda.org/docs then.
BASEURL = "https://rigeda.github.io/webforRigeda/docs"

DEFAULTTAGS = {"rigeda", "schematic editor", "Lua"}
TAGS2EXCLUDE = {"Published", "excludeWikiWords"}
FILES2EXCLUDE = {}
EXTDOCS = "docs"

-- The published copy: new and changed pages are copied into it, nothing there is deleted
DEPLOYDIR = SITE.."/docs"
DEPLOYKEEP = {}
