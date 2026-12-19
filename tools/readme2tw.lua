-- readme2tw.lua: makes the documentation pages of the wiki from rigeda's README.md.
-- > lua readme2tw.lua <rigeda README.md> <output folder>
-- Writes one TiddlyWiki Classic text file per page (<title>.tw2.txt) and pages.txt (title|tags per line).
-- Add them to wiki/rigeda.html with tw_classic.py add, then publish with LuaTiddly (see README.md).

local readmePath, outDir = arg[1], arg[2]
local md2tw = dofile((arg[0]:match("^(.*)[/\\]") or ".") .. "/md2tw.lua")
assert(readmePath and outDir, "usage: lua readme2tw.lua <README.md> <output folder>")

local GITHUB = "https://github.com/rigeda/rigeda/blob/master/"
local TAGS = "Published rigeda excludeWikiWords"

-- The pages, in order, and the README's ## sections each one holds
local PAGES = {
	{title = "Getting started", sections = {"Run rigeda", "Dependencies", "Make a project", "Tutorials"},
		intro = "Install rigeda, start it, and make your first project."},
	{title = "User guide", sections = {"Draw a schematic", "The log", "Keys and mouse", "Preferences"},
		intro = "Placing parts, wiring, net names, buses and arrays, properties, saving and printing, the log."},
	{title = "Components and libraries", sections = {"Components, symbols and schematics",
		"Make a part (a component with a symbol)", "Make a block (a component with a schematic and a symbol)",
		"Keep files with a component", "Edit a library", "Libraries"},
		intro = "Parts, blocks and top level schematics, and what a library's code does."},
	{title = "Simulation", sections = {"Simulate"},
		intro = "ngspice in the background, the waveform viewer, and switched capacitor circuits."},
	{title = "Writing plugins", sections = {"Plugins"},
		intro = "The plugin manager, the plugins rigeda ships, and long work in the background."},
	{title = "The Lua API", sections = {"Use the API (Lua terminal or plugins)"},
		intro = "Projects, schematics, instances and nets, from plugins or the Lua terminal."},
	{title = "Connecting an AI", sections = {"Control rigeda from Claude Code (MCP)"},
		intro = "The MCP server: connect Claude Code, the tools and the admin token."},
	{title = "Tests and layout", sections = {"Tests", "Windows package", "Linux package", "Layout", "License"},
		intro = "The automatic tests, how to run and add them, how the packages are made, and where things are."},
}

local function readFile(p)
	local f = assert(io.open(p, "rb"))
	local s = f:read("a"):gsub("\r\n", "\n")
	f:close()
	return s
end

-- Split the README into its ## sections: name -> list of lines
local sections, order = {}, {}
do
	local cur
	for line in (readFile(readmePath) .. "\n"):gmatch("(.-)\n") do
		local h = line:match("^## (.+)$")
		if h then
			cur = {}
			sections[h] = cur
			order[#order + 1] = h
		elseif cur then
			cur[#cur + 1] = line
		end
	end
end

-- The page of every heading (for README links like (#libraries))
local anchor = md2tw.anchor
local pageOfAnchor = {}
for _, p in ipairs(PAGES) do
	for _, s in ipairs(p.sections) do
		assert(sections[s], "no section in the README: " .. s)
		pageOfAnchor[anchor(s)] = p.title
		for _, l in ipairs(sections[s]) do
			local h = l:match("^###+ (.+)$")
			if h then pageOfAnchor[anchor(h)] = p.title end
		end
	end
end
for _, s in ipairs(order) do
	local used
	for _, p in ipairs(PAGES) do
		for _, ps in ipairs(p.sections) do used = used or ps == s end
	end
	if not used then io.stderr:write("note: README section not on any page: " .. s .. "\n") end
end

-- Where the README's links go: its headings to their pages, the site's pages and a plugin's README (plugins/<name>/
-- README.md: its page, "<name> plugin", made by plugins2tw.lua) to wiki links, other files to GitHub
local conv = md2tw.new{link = function(url)
	if url:match("^#") then
		return pageOfAnchor[url:sub(2)]
	end
	local plugin = url:match("^plugins/([%w_]+)/README%.md$")
	if plugin then return plugin .. " plugin" end
	if md2tw.sitePage(url) then return md2tw.sitePage(url) end
	if url:match("^https?:") then return url end
	if url:match("^%.%./") then return "https://github.com/rigeda/" .. url:sub(4) end
	return GITHUB .. url
end}
local inline, convert, writeFile = conv.inline, conv.convert, md2tw.writeFile

local list = {}
for _, p in ipairs(PAGES) do
	local parts = {"<<showtoc>>", "", p.intro, ""}
	for _, s in ipairs(p.sections) do
		parts[#parts + 1] = "! " .. inline(s)
		parts[#parts + 1] = convert(sections[s])
		parts[#parts + 1] = ""
	end
	parts[#parts + 1] = "----"
	parts[#parts + 1] = "Made from rigeda's [[README|https://github.com/rigeda/rigeda#readme]]. "
		.. "Back to [[the documentation|Documentation]]."
	writeFile(outDir .. "/" .. p.title .. ".tw2.txt", table.concat(parts, "\n") .. "\n")
	list[#list + 1] = p.title .. "|" .. TAGS
end

-- The index page
local idx = {"rigeda's documentation, a page per subject:", ""}
for i, p in ipairs(PAGES) do
	idx[#idx + 1] = "* [[" .. p.title .. "]]: " .. p.intro
	if i == 1 then
		idx[#idx + 1] = "* [[Tutorials]]: write a plugin step by step, with its code explained, and try it."
	end
end
idx[#idx + 1] = "* [[All plugins]]: what each plugin does, its menus, settings and functions: the ones rigeda ships "
	.. "and the ones we recommend."
idx[#idx + 1] = "* [[API reference]]: every function, class and event, from the source (help() in the Lua terminal "
	.."shows the same)."
idx[#idx + 1] = ""
idx[#idx + 1] = "The source is on [[GitHub|https://github.com/rigeda/rigeda]]; the design is in "
	.. "[[Plan.md|" .. GITHUB .. "doc/Plan.md]]."
writeFile(outDir .. "/Documentation.tw2.txt", table.concat(idx, "\n") .. "\n")
list[#list + 1] = "Documentation|" .. TAGS
writeFile(outDir .. "/pages.txt", table.concat(list, "\n") .. "\n")
print(#list .. " pages written to " .. outDir)
