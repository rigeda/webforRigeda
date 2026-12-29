-- plugins2tw.lua: makes a page per plugin ("<name> plugin") from plugins/catalog.lua and each plugin's README. The
-- pages of the catalog's groups (Editor plugins, Simulation ...), which list the plugins, are made by readme2tw.lua.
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
-- The page a plugin's page goes back to: its group's (the documentation's Bundled plugins)
local GROUPPAGE = {project = "Documentation", editor = "Editor plugins", simulation = "Simulation", mcp = "MCP server"}
local byName = {}
for _, p in ipairs(catalog) do
	assert(p.name and p.kind and p.repo and p.folder and p.readme and p.summary, "an entry lacks a field: "
		.. tostring(p.name))
	assert(p.kind == "bundled" or p.kind == "recommended", p.name .. ": kind is bundled or recommended")
	assert(GROUPPAGE[p.group], p.name .. ": group is project, editor, simulation or mcp")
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
	local comes = p.kind ~= "bundled" and "its own repository (recommended)"
		or repoName(p.repo) == "rigeda" and "rigeda (loaded by default)"
		or "rigeda's Windows and Linux packages (loaded by default); with rigeda from its source, get its repository"
	facts[#facts + 1] = "|''Comes with''|" .. comes .. "|"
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
	parts[#parts + 1] = "Made from the plugin's [[README|" .. blob(p, p.readme) .. "]]. Back to [["
		.. GROUPPAGE[p.group] .. "]]."
	page(pageOf(p), table.concat(parts, "\n"))
end

md2tw.writeFile(outDir .. "/pages.txt", table.concat(list, "\n") .. "\n")
print(#list .. " pages written to " .. outDir)
