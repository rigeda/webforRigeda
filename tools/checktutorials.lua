-- checktutorials.lua: checks the code in the wiki's tutorials against their plugins in rigeda.
-- > lua tools/checktutorials.lua [wiki/rigeda.html [../rigeda]]
-- A tutorial is a tiddler tagged Tutorial. Its plugin is the first {{{doc/tutorials/<name>/init.lua}}} it names (in
-- rigeda's folder). Every code block of several lines in it ({{{ and }}} on their own lines) must be a part of the
-- plugin's file, and the last one must be the whole file. Ends with an error when one is not.

local wikiPath = arg[1] or "wiki/rigeda.html"
local rigedaDir = arg[2] or "../rigeda"

local function readFile(p)
	local f = assert(io.open(p, "rb"))
	local s = f:read("a"):gsub("\r\n", "\n")
	f:close()
	return s
end

-- The text a tiddler's <pre> holds
local function unescape(s)
	s = s:gsub("&#(%d+);", function(n) return utf8.char(tonumber(n)) end)
	return (s:gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&quot;", '"'):gsub("&#39;", "'"):gsub("&amp;", "&"))
end

local wiki = readFile(wikiPath)
local problems, count = {}, 0
for attrs, text in wiki:gmatch('<div (title="[^"]*"[^>]*)>%s*<pre>(.-)</pre>') do
	local tags = attrs:match('tags="([^"]*)"') or ""
	if (" " .. tags .. " "):find(" Tutorial ", 1, true) then
		local title = unescape(attrs:match('title="([^"]*)"'))
		text = unescape(text)
		local file = text:match("{{{(doc/tutorials/[^}]-/init%.lua)}}}")
		if not file then
			problems[#problems + 1] = title .. ": names no doc/tutorials/<name>/init.lua"
		else
			local code = readFile(rigedaDir .. "/" .. file):gsub("\n$", "")
			local blocks = {}
			for b in text:gmatch("\n{{{\n(.-)\n}}}") do blocks[#blocks + 1] = b end
			for i, b in ipairs(blocks) do
				if i == #blocks then
					if b ~= code then
						problems[#problems + 1] = title .. ": its last code block is not the whole of " .. file
					end
				elseif not code:find(b, 1, true) then
					problems[#problems + 1] = title .. ": a code block is not in " .. file .. ": " .. b:match("[^\n]*")
				end
			end
			print(title .. ": " .. #blocks .. " code blocks, " .. file)
			count = count + 1
		end
	end
end
for _, p in ipairs(problems) do print("PROBLEM " .. p) end
print(count .. " tutorials, " .. #problems .. " problems")
if #problems > 0 or count == 0 then os.exit(1) end
