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
	-- the core
	{title = "Getting started", group = "core", sections = {"Run rigeda", "Dependencies", "Make a project", "Tutorials"},
		intro = "Install rigeda, start it, and make your first project."},
	{title = "How rigeda is built", group = "core", sections = {"How rigeda is built"},
		intro = "The core and the plugins: what the core does, what it leaves to libraries and plugins, and how they meet."},
	{title = "User guide", group = "core", sections = {"Draw a schematic", "The log", "Keys and mouse", "Preferences"},
		intro = "Placing parts, wiring, net names, buses and arrays, properties, saving and printing, the log."},
	{title = "Components and libraries", group = "core", sections = {"Libraries and components",
		"Make a part (a component with a symbol)", "Make a block (a component with a schematic and a symbol)",
		"Keep files with a component", "Edit a library"},
		intro = "What a library is and how the core uses it, then projects, components and the parts placed from them; "
			.. "making parts and blocks with the project manager."},
	{title = "Writing plugins", group = "core", sections = {"Plugins"},
		intro = "The plugin manager, the plugins rigeda ships, and long work in the background."},
	{title = "The Lua API", group = "core", sections = {"Use the API (Lua terminal or plugins)"},
		intro = "Projects, schematics, instances and nets, from plugins or the Lua terminal."},
	-- features of the plugins rigeda ships
	{title = "Simulation", group = "plugins", sections = {"Simulate"},
		intro = "Plugins, not the core: the netlister, ngspice and waves plugins (and switchcap for switched capacitor "
			.. "circuits). Netlists, ngspice in the background, the waveform viewer and back annotation."},
	{title = "Connecting an AI", group = "plugins", sections = {"Control rigeda from Claude Code (MCP)"},
		intro = "A plugin, not the core: the mcpserver plugin. Connect Claude Code, the tools and the admin token."},
	-- the project
	{title = "Tests and layout", group = "project", sections = {"Tests", "Windows package", "Linux package", "Layout", "License"},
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

-- The index page: the core's pages, the plugins', the project's
local EXTRA = {	-- pages not made from the README, by group: {after = <page>, line}
	core = {{after = "Getting started", "[[Tutorials]]: write a plugin step by step, with its code explained, and try it."},
		{"[[API reference]]: every function, class and event, from the source (help() in the Lua terminal shows the "
			.. "same)."}},
	plugins = {{first = true, "[[All plugins]]: what each plugin does, its menus, settings and functions: the ones "
		.. "rigeda ships and the ones we recommend."}},
}
local GROUPS = {
	{"core", "!! The core", "What rigeda itself does: the editor, libraries and components, plugins and the API "
		.. "(see [[How rigeda is built]])."},
	{"plugins", "!! The plugins", "Features of the plugins rigeda ships: simulation, waveforms, the AI connection. "
		.. "Not part of the core: each one can be left out or replaced."},
	{"project", "!! The project", nil},
}
local idx = {"rigeda's documentation, a page per subject.", ""}
for _, g in ipairs(GROUPS) do
	idx[#idx + 1] = g[2]
	if g[3] then idx[#idx + 1] = g[3] end
	idx[#idx + 1] = ""
	local extra = EXTRA[g[1]] or {}
	for _, e in ipairs(extra) do
		if e.first then idx[#idx + 1] = "* " .. e[1] end
	end
	for _, p in ipairs(PAGES) do
		if p.group == g[1] then
			idx[#idx + 1] = "* [[" .. p.title .. "]]: " .. p.intro
			for _, e in ipairs(extra) do
				if e.after == p.title then idx[#idx + 1] = "* " .. e[1] end
			end
		end
	end
	for _, e in ipairs(extra) do
		if not e.first and not e.after then idx[#idx + 1] = "* " .. e[1] end
	end
	idx[#idx + 1] = ""
end
idx[#idx + 1] = "The source is on [[GitHub|https://github.com/rigeda/rigeda]]; the design is in "
	.. "[[Plan.md|" .. GITHUB .. "doc/Plan.md]]."
writeFile(outDir .. "/Documentation.tw2.txt", table.concat(idx, "\n") .. "\n")
list[#list + 1] = "Documentation|" .. TAGS
writeFile(outDir .. "/pages.txt", table.concat(list, "\n") .. "\n")
print(#list .. " pages written to " .. outDir)
