-- plugins2tw.lua: makes the wiki's All plugins page (not "Plugins": the wiki's own plugins are tagged so) and a
-- page per plugin ("<name> plugin") from plugins/catalog.lua and
-- each plugin's README.
-- > lua tools/plugins2tw.lua <output folder> [<repository>=<its folder> ...]
-- Each plugin's repository is read from a checkout: by default the folder of the repository's name beside this
-- site's folder (../rigeda, ../switchcap); <repository>=<folder> gives another (switchcap=D:/src/switchcap).
-- Writes <title>.tw2.txt files and pages.txt (title|tags per line), as readme2tw.lua does: add them to the wiki with
-- tw_classic.py add.

local outDir = arg[1]
assert(outDir, "usage: lua plugins2tw.lua <output folder> [<repository>=<folder> ...]")
local toolDir = arg[0]:match("^(.*)[/\\]") or "."
local siteDir = toolDir .. "/.."
local md2tw = dofile(toolDir .. "/md2tw.lua")
local catalog = dofile(siteDir .. "/plugins/catalog.lua")

local TAGS = "Published rigeda excludeWikiWords"

local checkouts = {}
for i = 2, #arg do
	local repo, dir = arg[i]:match("^([^=]+)=(.+)$")
	assert(repo, "not <repository>=<folder>: " .. arg[i])
	checkouts[repo] = dir
end

local function repoName(url) return url:match("([^/]+)$") end
local function checkout(p) return checkouts[repoName(p.repo)] or (siteDir .. "/../" .. repoName(p.repo)) end
local function exists(path)
	local f = io.open(path, "rb")
	if f then f:close() end
	return f ~= nil
end
local function pageOf(p) return p.name .. " plugin" end
local byName = {}
for _, p in ipairs(catalog) do
	assert(p.name and p.kind and p.repo and p.folder and p.readme and p.summary, "an entry lacks a field: "
		.. tostring(p.name))
	assert(p.kind == "bundled" or p.kind == "recommended", p.name .. ": kind is bundled or recommended")
	assert(not byName[p.name], p.name .. ": in the catalog twice")
	byName[p.name] = p
end

-- The plugin's _VERSION and _DESCRIPTION, from its init.lua
local function about(p)
	local path = checkout(p) .. "/" .. p.folder .. "/init.lua"
	if not exists(path) then return {} end
	local f = assert(io.open(path, "rb"))
	local s = f:read("a")
	f:close()
	return {version = s:match("_VERSION%s*=%s*\"([^\"]*)\""), description = s:match("_DESCRIPTION%s*=%s*\"([^\"]*)\"")}
end

local function blob(p, path) return p.repo .. "/blob/master/" .. path end
local function tree(p, path) return p.repo .. "/tree/master/" .. path end

-- A relative path from the README's folder, made plain (a/b/../c -> a/c)
local function join(dir, rel)
	local parts = {}
	for part in ((dir ~= "" and (dir .. "/") or "") .. rel):gmatch("[^/]+") do
		if part == ".." and #parts > 0 and parts[#parts] ~= ".." then
			parts[#parts] = nil
		elseif part ~= "." then
			parts[#parts + 1] = part
		end
	end
	return table.concat(parts, "/")
end

local list = {}
local function page(title, text)
	md2tw.writeFile(outDir .. "/" .. title .. ".tw2.txt", text .. "\n")
	list[#list + 1] = title .. "|" .. TAGS
end

-- A page per plugin
for _, p in ipairs(catalog) do
	local readme = checkout(p) .. "/" .. p.readme
	assert(exists(readme), p.name .. ": no README at " .. readme .. " (give its checkout: " .. repoName(p.repo)
		.. "=<folder>)")
	local readmeDir = p.readme:match("^(.*)/") or ""
	local conv = md2tw.new{link = function(url)
		if url:match("^#") then return nil end
		if md2tw.sitePage(url) then return md2tw.sitePage(url) end
		if url:match("^https?:") then return url end
		-- a file of the repository: another plugin's README is its page, else GitHub
		local path = join(readmeDir, url)
		for _, q in ipairs(catalog) do
			if q.repo == p.repo and q.readme == path then return pageOf(q) end
		end
		return path:match("%.[%w]+$") and blob(p, path) or tree(p, path)
	end}
	local lines = md2tw.readLines(readme)
	-- the README's title is the page's
	if lines[1] and lines[1]:match("^# ") then
		table.remove(lines, 1)
	end
	local info = about(p)
	local facts = {}
	facts[#facts + 1] = "|''Comes with''|" .. (p.kind == "bundled" and "rigeda (loaded by default)"
		or "its own repository (recommended)") .. "|"
	facts[#facts + 1] = "|''Repository''|[[" .. p.repo:gsub("^https://", "") .. "|" .. p.repo .. "]]|"
	facts[#facts + 1] = "|''Plugin folder''|[[" .. p.folder .. "|" .. tree(p, p.folder) .. "]]|"
	if p.library then
		facts[#facts + 1] = "|''Its library''|[[" .. p.library .. "|" .. tree(p, p.library) .. "]]|"
	end
	if info.version then facts[#facts + 1] = "|''Version''|" .. info.version .. "|" end
	if p.rigeda then facts[#facts + 1] = "|''Needs rigeda''|" .. p.rigeda .. " or later|" end
	if p.license then facts[#facts + 1] = "|''License''|" .. p.license .. "|" end
	local parts = {"<<showtoc>>", "", p.summary, "", table.concat(facts, "\n"), ""}
	if p.kind == "recommended" then
		parts[#parts + 1] = "''Install:'' get the repository (" .. "{{{git clone " .. p.repo .. "}}}), then in rigeda "
			.. "Tools > Plugin manager > Add the folder {{{" .. repoName(p.repo) .. "/" .. p.folder .. "}}} with the "
			.. "name {{{" .. p.name .. "}}}" .. (p.library and (", and add its library {{{" .. repoName(p.repo) .. "/"
			.. p.library .. "}}} to your project") or "") .. "."
		parts[#parts + 1] = ""
	end
	parts[#parts + 1] = conv.convert(lines)
	parts[#parts + 1] = ""
	parts[#parts + 1] = "----"
	parts[#parts + 1] = "Made from the plugin's [[README|" .. blob(p, p.readme) .. "]]. Back to [[All plugins]]."
	page(pageOf(p), table.concat(parts, "\n"))
end

-- The Plugins page
local idx = {
	"rigeda is a small core and plugins: the plugins give the windows, the netlists, the simulators and the "
		.. "rest. Here are the ones rigeda ships and the ones we recommend, each with its page: what it does, its "
		.. "menus, its settings and its functions.",
	"",
	"! Add or manage a plugin",
	"Tools > Plugin manager: add a plugin's folder, turn plugins on or off, change their order and settings, reload "
		.. "one after changing it. A plugin's menus are in Tools > <its name>. More: [[Writing plugins]] and the "
		.. "[[Tutorials]].",
	"",
	"! The plugins rigeda ships",
	"They come with rigeda and are loaded by default (the configuration's {{{plugins}}} list).",
	"",
	"|!Plugin|!What it does|",
}
local function rows(kind)
	for _, p in ipairs(catalog) do
		if p.kind == kind then
			idx[#idx + 1] = "|[[" .. p.name .. "|" .. pageOf(p) .. "]]|" .. p.summary .. "|"
		end
	end
end
rows("bundled")
idx[#idx + 1] = ""
idx[#idx + 1] = "! Recommended plugins"
idx[#idx + 1] = "Each is in its own repository, with its tests and license. Get it, then add its folder in the Plugin "
	.. "manager (its page says which)."
idx[#idx + 1] = ""
idx[#idx + 1] = "|!Plugin|!What it does|"
rows("recommended")
idx[#idx + 1] = ""
idx[#idx + 1] = "! Suggest a plugin"
idx[#idx + 1] = "The list is [[plugins/catalog.lua|https://github.com/rigeda/webforRigeda/blob/master/plugins/"
	.. "catalog.lua]] in the website's repository: a pull request adding an entry suggests a plugin. It should "
	.. "have a README (what it does, how to use it, its settings and functions), a license and tests."
idx[#idx + 1] = ""
idx[#idx + 1] = "----"
idx[#idx + 1] = "Back to [[the documentation|Documentation]]."
page("All plugins", table.concat(idx, "\n"))

md2tw.writeFile(outDir .. "/pages.txt", table.concat(list, "\n") .. "\n")
print(#list .. " pages written to " .. outDir)
