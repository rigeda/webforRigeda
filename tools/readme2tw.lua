-- readme2tw.lua: makes the documentation pages of the wiki from rigeda's README.md.
-- > lua readme2tw.lua <rigeda README.md> <output folder>
-- Writes one TiddlyWiki Classic text file per page (<title>.tw2.txt) and pages.txt (title|tags per line).
-- Add them to wiki/rigeda.html with tw_classic.py add, then publish with LuaTiddly (see README.md).

local readmePath, outDir = arg[1], arg[2]
assert(readmePath and outDir, "usage: lua readme2tw.lua <README.md> <output folder>")

local GITHUB = "https://github.com/rigeda/rigeda/blob/master/"
local TAGS = "Published rigeda excludeWikiWords"

-- The pages, in order, and the README's ## sections each one holds, or a markdown file of rigeda's (file: relative
-- to the README's folder; its # title line is left out)
local PAGES = {
	{title = "Getting started", sections = {"Run rigeda", "Make a project", "Tutorials"},
		intro = "Install rigeda, start it, make your first project, and the tutorials."},
	{title = "Your first plugin", file = "doc/tutorials/bom.md",
		intro = "Tutorial: a bill of materials plugin, step by step, and how to try it."},
	{title = "Add a simulator", file = "doc/tutorials/xyce.md",
		intro = "Tutorial: a plugin that runs Xyce in the background and shows its waveforms."},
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
	{title = "Tests and layout", sections = {"Tests", "Layout", "License"},
		intro = "The automatic tests, how to run and add them, and where things are in the repository."},
}

local function readFile(p)
	local f = assert(io.open(p, "rb"))
	local s = f:read("a"):gsub("\r\n", "\n")
	f:close()
	return s
end

local readmeDir = readmePath:match("^(.*)[/\\]") or "."

-- The lines of a file page (without its # title line), and the page of each file's name (for links like (bom.md))
local pageOfFile = {}
local function fileLines(p)
	local lines = {}
	for line in (readFile(readmeDir .. "/" .. p.file) .. "\n"):gmatch("(.-)\n") do
		if not (#lines == 0 and line:match("^# ")) then lines[#lines + 1] = line end
	end
	while lines[1] == "" do table.remove(lines, 1) end
	return lines
end
for _, p in ipairs(PAGES) do
	if p.file then pageOfFile[p.file:match("([^/]+)$")] = p.title end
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
local function anchor(h)
	return (h:lower():gsub("[^%w%- ]", ""):gsub(" ", "-"))
end
local pageOfAnchor = {}
for _, p in ipairs(PAGES) do
	for _, s in ipairs(p.sections or {}) do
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
		for _, ps in ipairs(p.sections or {}) do used = used or ps == s end
	end
	if not used then io.stderr:write("note: README section not on any page: " .. s .. "\n") end
end

local function htmlEscape(s)
	return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

-- Inline markdown to WikiText
local function inline(s)
	local codes = {}
	-- Code spans first, kept aside so nothing inside them is touched
	s = s:gsub("`([^`]+)`", function(c)
		local w
		if c:find("[{}]") then
			w = "<html><code>" .. htmlEscape(c) .. "</code></html>"
		else
			w = "{{{" .. c .. "}}}"
		end
		codes[#codes + 1] = w
		return "\1" .. #codes .. "\2"
	end)
	-- Links
	s = s:gsub("%[([^%]]+)%]%(([^%)]+)%)", function(text, url)
		local readmeAnchor = url:match("README%.md(#.+)$")	-- a tutorial's link to a README section
		if readmeAnchor then url = readmeAnchor end
		if url:match("^#") then
			local page = pageOfAnchor[url:sub(2)]
			return page and ("[[" .. text .. "|" .. page .. "]]") or text
		elseif pageOfFile[url:match("[^/]+$")] then
			return "[[" .. text .. "|" .. pageOfFile[url:match("[^/]+$")] .. "]]"
		elseif url:match("^https?:") then
			return "[[" .. text .. "|" .. url .. "]]"
		elseif url:match("^%.%./") then
			return "[[" .. text .. "|https://github.com/rigeda/" .. url:sub(4) .. "]]"
		else
			return "[[" .. text .. "|" .. GITHUB .. url .. "]]"
		end
	end)
	s = s:gsub("%*%*(.-)%*%*", "''%1''")
	s = s:gsub("\1(%d+)\2", function(i) return codes[tonumber(i)] end)
	return s
end

local function convert(lines)
	local out = {}
	local i, n = 1, #lines
	local function emit(s) out[#out + 1] = s end
	while i <= n do
		local line = lines[i]
		local h, htext = line:match("^(#+) (.+)$")
		local fence = line:match("^%s*```")
		if h then
			emit(("!"):rep(#h - 1) .. " " .. inline(htext))
			i = i + 1
		elseif fence then
			emit("{{{")
			i = i + 1
			local indent = #line:match("^(%s*)")
			while i <= n and not lines[i]:match("^%s*```") do
				emit(lines[i]:sub(1, indent):match("^%s*$") and lines[i]:sub(indent + 1) or lines[i])
				i = i + 1
			end
			emit("}}}")
			i = i + 1
		elseif line:match("^|") then
			local header = true
			while i <= n and lines[i]:match("^|") do
				local row = lines[i]
				if not row:match("^|[%-|%s:]+|$") then
					local cells = {}
					for c in row:sub(2):gmatch("(.-)|") do
						c = c:match("^%s*(.-)%s*$")
						if c == "" then c = " " end
						cells[#cells + 1] = (header and "!" or "") .. inline(c)
					end
					emit("|" .. table.concat(cells, "|") .. "|")
					header = false
				end
				i = i + 1
			end
		elseif line:match("^%s*$") then
			emit("")
			i = i + 1
		else
			-- A list item or a paragraph: join its wrapped lines
			local indent, mark, rest = line:match("^(%s*)([%*%-]) (.*)$")
			local prefix
			if mark then
				prefix = ("*"):rep(#indent // 2 + 1)
			else
				indent, mark, rest = line:match("^(%s*)(%d+)%. (.*)$")
				if mark then prefix = ("#"):rep(#indent // 3 + 1) end
			end
			local text = rest or line
			local cont = mark and (#indent + #mark + (prefix:sub(1, 1) == "#" and 2 or 1)) or 0
			i = i + 1
			while i <= n do
				local l = lines[i]
				local lind = #l:match("^(%s*)")
				if mark and lind >= cont and l:match("^%s*```") then
					-- A code block in a list item: one line of HTML, so the list goes on after it
					local code = {}
					i = i + 1
					while i <= n and not lines[i]:match("^%s*```") do
						code[#code + 1] = htmlEscape(lines[i]:sub(1, lind):match("^%s*$") and lines[i]:sub(lind + 1) or lines[i])
						i = i + 1
					end
					text = text .. "<html><pre>" .. table.concat(code, "&#10;") .. "</pre></html>"
					i = i + 1
					goto continue
				end
				if l:match("^%s*$") or l:match("^#") or l:match("^|") or l:match("^%s*```")
				  or l:match("^%s*[%*%-] ") or l:match("^%s*%d+%. ") then
					break
				end
				if mark and lind < cont then break end
				if not mark and lind > 0 then break end
				text = text .. " " .. l:match("^%s*(.-)$")
				i = i + 1
				::continue::
			end
			emit((prefix and (prefix .. " ") or "") .. inline(text))
		end
	end
	-- No more than one blank line in a row, none at the ends
	local s = table.concat(out, "\n"):gsub("\n\n\n+", "\n\n"):gsub("^\n+", ""):gsub("\n+$", "")
	return s
end

local function writeFile(p, s)
	local f = assert(io.open(p, "wb"))
	f:write(s)
	f:close()
end

local list = {}
for _, p in ipairs(PAGES) do
	local parts = {"<<showtoc>>", "", p.intro, ""}
	local source = "rigeda's [[README|https://github.com/rigeda/rigeda#readme]]"
	if p.file then
		local text = convert(fileLines(p))
		parts[#parts + 1] = text
		parts[#parts + 1] = ""
		source = "[[" .. p.file .. "|" .. GITHUB .. p.file .. "]] in rigeda"
	end
	for _, s in ipairs(p.sections or {}) do
		parts[#parts + 1] = "! " .. inline(s)
		parts[#parts + 1] = convert(sections[s])
		parts[#parts + 1] = ""
	end
	parts[#parts + 1] = "----"
	parts[#parts + 1] = "Made from " .. source .. ". Back to [[the documentation|Documentation]]."
	writeFile(outDir .. "/" .. p.title .. ".tw2.txt", table.concat(parts, "\n") .. "\n")
	list[#list + 1] = p.title .. "|" .. TAGS
end

-- The index page
local idx = {"rigeda's documentation, a page per subject:", ""}
for _, p in ipairs(PAGES) do
	idx[#idx + 1] = "* [[" .. p.title .. "]]: " .. p.intro
end
idx[#idx + 1] = "* [[API reference]]: every function, class and event, from the source (help() in the Lua terminal "
	.."shows the same)."
idx[#idx + 1] = ""
idx[#idx + 1] = "The source is on [[GitHub|https://github.com/rigeda/rigeda]]; the design is in "
	.. "[[Plan.md|" .. GITHUB .. "doc/Plan.md]]."
writeFile(outDir .. "/Documentation.tw2.txt", table.concat(idx, "\n") .. "\n")
list[#list + 1] = "Documentation|" .. TAGS
writeFile(outDir .. "/pages.txt", table.concat(list, "\n") .. "\n")
print(#list .. " pages written to " .. outDir)
