-- readme2tw.lua: makes the documentation pages of the wiki from rigeda's README.md.
-- > lua readme2tw.lua <rigeda README.md> <output folder>
-- Writes one TiddlyWiki Classic text file per page (<title>.tw2.txt) and pages.txt (title|tags per line).
-- Add them to wiki/rigeda.html with tw_classic.py add, then publish with LuaTiddly (see README.md).

local readmePath, outDir = arg[1], arg[2]
local toolDir = arg[0]:match("^(.*)[/\\]") or "."
local md2tw = dofile(toolDir .. "/md2tw.lua")
local catalog = dofile(toolDir .. "/../plugins/catalog.lua")	-- the plugins, each with its group
assert(readmePath and outDir, "usage: lua readme2tw.lua <README.md> <output folder>")

local GITHUB = "https://github.com/rigeda/rigeda/blob/master/"
local TAGS = "Published rigeda excludeWikiWords"

-- The pages, in order, and the README's ## sections each one holds. plugins = <a catalog group>: the page lists
-- that group's plugins (each links to its page, made by plugins2tw.lua); link = <page>: no page of its own, the
-- index links to that one
local PAGES = {
	-- using rigeda
	{title = "Getting started", group = "use", sections = {"Run rigeda", "Dependencies", "Make a project"},
		intro = "Install rigeda, start it, and make your first project."},
	{title = "User guide", group = "use", sections = {"Draw a schematic", "Make a part (a component with a symbol)",
		"Make a block (a component with a schematic and a symbol)", "Keep files with a component", "Edit a library",
		"The log", "Keys and mouse", "Preferences"},
		intro = "Placing parts, wiring, net names, buses and arrays, properties, saving and printing; making parts and "
			.. "blocks, keeping files with them, editing a library; the log."},
	-- building on rigeda
	{title = "How rigeda is built", group = "build", sections = {"How rigeda is built"},
		intro = "The core and the plugins: what the core does, what it leaves to libraries and plugins, and how they meet."},
	{title = "Components and libraries", group = "build", sections = {"Libraries and components"},
		intro = "What a library is and how the core uses it, then projects, components (each describes itself in its "
			.. "component.lua) and the parts placed from them."},
	{title = "Writing plugins", group = "build", sections = {"Tutorials", "Plugins"},
		intro = "The plugin manager, the plugins rigeda ships, their menus, and long work in the background."},
	{title = "The Lua API", group = "build", sections = {"Use the API (Lua terminal or plugins)"},
		intro = "Projects, schematics, instances and nets, from plugins or the Lua terminal."},
	-- the plugins rigeda ships, by what they are for (the catalog's groups)
	{title = "Project manager", group = "plugins", link = "projectmanager plugin",
		intro = "The projectmanager plugin: the Project manager window, with projects, libraries, components and "
			.. "placing; the hierarchy, and numbering the references."},
	{title = "Editor plugins", group = "plugins", plugins = "editor", sections = {},
		intro = "Plugins that add to the editor: the Properties page, the Instances page, and an annotator that shows "
			.. "on each pin how many pins of other parts its net reaches."},
	{title = "Simulation", group = "plugins", plugins = "simulation", sections = {"Simulate"},
		intro = "Plugins, not the core: the netlister, ngspice and waves plugins (and switchcap for switched capacitor "
			.. "circuits). Netlists, ngspice in the background, the waveform viewer and back annotation."},
	{title = "MCP server", group = "plugins", plugins = "mcp", sections = {"Control rigeda from Claude Code (MCP)"},
		intro = "The mcpserver plugin: AI clients such as Claude Code control rigeda. Connect Claude Code, the tools "
			.. "and the admin token."},
	-- the project
	{title = "Tests and layout", group = "project", sections = {"Tests", "Windows package", "Linux package", "Layout",
		"License"},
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
local pageOfAnchor, headingOfAnchor = {}, {}
for _, p in ipairs(PAGES) do
	for _, s in ipairs(p.sections or {}) do
		assert(sections[s], "no section in the README: " .. s)
		pageOfAnchor[anchor(s)], headingOfAnchor[anchor(s)] = p.title, s
		for _, l in ipairs(sections[s]) do
			local h = l:match("^###+ (.+)$")
			if h then pageOfAnchor[anchor(h)], headingOfAnchor[anchor(h)] = p.title, h end
		end
	end
end
for _, s in ipairs(order) do
	local used
	for _, p in ipairs(PAGES) do
		for _, ps in ipairs(p.sections or {}) do used = used or ps == s end
	end
	if not used then io.stderr:write("note: README section not on any page: " .. s .. "\n") end
end

-- Where the README's links go: its headings to their pages, the site's pages and a plugin's README (plugins/<name>/
-- README.md: its page, "<name> plugin", made by plugins2tw.lua) to wiki links, other files to GitHub
local conv = md2tw.new{link = function(url)
	if url:match("^#") then		-- a heading: its page, at the heading (Page##Heading)
		local a = url:sub(2)
		return pageOfAnchor[a] and (pageOfAnchor[a] .. "##" .. headingOfAnchor[a])
	end
	local plugin = url:match("^plugins/([%w_]+)/README%.md$")
	if plugin then return plugin .. " plugin" end
	if md2tw.sitePage(url) then return md2tw.sitePage(url) end
	if url:match("^https?:") then return url end
	if url:match("^%.%./") then return "https://github.com/rigeda/" .. url:sub(4) end
	return GITHUB .. url
end}
local inline, convert, writeFile = conv.inline, conv.convert, md2tw.writeFile

-- The table of a catalog group's plugins
local function pluginTable(group)
	local rows = {"|!Plugin|!What it does|"}
	for _, q in ipairs(catalog) do
		if q.group == group then
			rows[#rows + 1] = "|[[" .. q.name .. "|" .. q.name .. " plugin]]|" .. q.summary
				.. (q.kind == "recommended" and " //Not shipped with rigeda: in its own repository (its page says how "
					.. "to add it).//" or "") .. "|"
		end
	end
	assert(#rows > 1, "no plugin in the catalog's group " .. group)
	return table.concat(rows, "\n")
end

local list = {}
for _, p in ipairs(PAGES) do if not p.link then
	local parts = {"<<showtoc>>", "", p.intro, ""}
	if p.plugins then
		parts[#parts + 1] = "! The plugins"
		parts[#parts + 1] = "Each one's page has what it does, its menus, its settings and its functions."
		parts[#parts + 1] = ""
		parts[#parts + 1] = pluginTable(p.plugins)
		parts[#parts + 1] = ""
	end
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
end end

-- The index page: the core's pages, the plugins', the project's
local EXTRA = {	-- pages not made from the README, by group: {after = <page>, line}
	build = {{after = "Components and libraries", "[[Tutorials]]: write a plugin step by step, with its code "
			.. "explained, and try it."},
		{"[[API reference]]: every function, class and event, from the source (help() in the Lua terminal shows the "
			.. "same)."}},
}
local GROUPS = {
	{"use", "!! Using rigeda", "Install it, draw schematics, make parts and blocks."},
	{"build", "!! Building on rigeda", "How the core works, libraries and components, writing plugins, the API "
		.. "(start with [[How rigeda is built]])."},
	{"plugins", "!! Bundled plugins", "The plugins rigeda ships, by what they are for. Not part of the core: each one "
		.. "can be left out or replaced (Tools > Plugin manager, see [[Writing plugins]])."},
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
			idx[#idx + 1] = "* [[" .. p.title .. (p.link and ("|" .. p.link) or "") .. "]]: " .. p.intro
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
idx[#idx + 1] = "The source is on [[GitHub|https://github.com/rigeda/rigeda]]."
writeFile(outDir .. "/Documentation.tw2.txt", table.concat(idx, "\n") .. "\n")
list[#list + 1] = "Documentation|" .. TAGS
writeFile(outDir .. "/pages.txt", table.concat(list, "\n") .. "\n")
print(#list .. " pages written to " .. outDir)
