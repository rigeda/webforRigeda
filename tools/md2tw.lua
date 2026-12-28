-- md2tw.lua: Markdown (as rigeda's READMEs write it) to TiddlyWiki Classic WikiText, for readme2tw.lua and
-- plugins2tw.lua.
--   local md2tw = dofile("tools/md2tw.lua")
--   local conv = md2tw.new{link = function(url) ... end}
--   conv.inline(text)       a line's inline markup: code spans, links, bold
--   conv.convert(lines)     an array of lines (headings, code blocks, tables, lists, paragraphs) to WikiText
-- link(url) gives the target of a link: a page title, a full URL, or nil to write the link's text only. The default
-- (md2tw.siteLink) makes pages of the site (https://rigeda.org/docs/<Page>.html) wiki links and keeps other URLs.

local M = {}

local function htmlEscape(s)
	return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end
M.htmlEscape = htmlEscape

-- A heading's anchor, as GitHub makes it
function M.anchor(h)
	return (h:lower():gsub("[^%w%- ]", ""):gsub(" ", "-"))
end

-- A page of this site, or nil; with a #heading, the page and the heading (Page##heading: SectionLinksPlugin, and
-- LuaTiddly links it to the heading's anchor)
function M.sitePage(url)
	local p, h = url:match("^https://rigeda%.org/docs/([^#]+)%.html#?(.*)$")
	if not p then return nil end
	p = p:gsub("_", " ")
	return h ~= "" and (p .. "##" .. h) or p
end

function M.siteLink(url)
	return M.sitePage(url) or (url:match("^https?:") and url) or nil
end

function M.new(opts)
	local link = opts and opts.link or M.siteLink
	local conv = {}

	function conv.inline(s)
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
		s = s:gsub("%[([^%]]+)%]%(([^%)]+)%)", function(text, url)
			local target = link(url)
			return target and ("[[" .. text .. "|" .. target .. "]]") or text
		end)
		s = s:gsub("%*%*(.-)%*%*", "''%1''")
		s = s:gsub("\1(%d+)\2", function(i) return codes[tonumber(i)] end)
		return s
	end
	local inline = conv.inline

	function conv.convert(lines)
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
			elseif line:match("^%s*<!%-%-.-%-%->%s*$") then
				-- an HTML comment line (a README's <!-- API --> mark): not shown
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
							code[#code + 1] = htmlEscape(lines[i]:sub(1, lind):match("^%s*$") and lines[i]:sub(lind + 1)
								or lines[i])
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

	return conv
end

-- A file's lines (\r\n read as \n)
function M.readLines(path)
	local f = assert(io.open(path, "rb"))
	local s = f:read("a"):gsub("\r\n", "\n")
	f:close()
	local lines = {}
	for line in (s .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = line end
	if lines[#lines] == "" then lines[#lines] = nil end
	return lines
end

function M.writeFile(p, s)
	local f = assert(io.open(p, "wb"))
	f:write(s)
	f:close()
end

return M
