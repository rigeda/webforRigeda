-- Make the hero image: window pictures standing on a mirror surface (a dark floor with their reflection).
-- Run with Lua 5.3 and wxLua:
--   lua mirror.lua <out.png> <main window.png> [<second window.png>] [width] [second size]
-- The main window stands on the floor at the left; the second (the waveform viewer) stands beside it, overlapping
-- its right part, in front. width: the width of the result (default 1900); the pictures are scaled to fit.
-- second size: the second window's size against its picture (0.6: 60 %; default 1).
require("wx")

local out,mainFile,secondFile,width,secondSize = arg[1],arg[2],arg[3],tonumber(arg[4]) or 1900,tonumber(arg[5]) or 1
if tonumber(secondFile) then secondFile,width = nil,tonumber(secondFile) end
assert(out and mainFile,"lua mirror.lua <out.png> <main window.png> [<second window.png>] [width]")

local main = wx.wxImage(mainFile)
assert(main:IsOk(),"cannot read "..mainFile)
local second = secondFile and wx.wxImage(secondFile)
if second then
	assert(second:IsOk(),"cannot read "..secondFile)
	if secondSize ~= 1 then
		second = second:Scale(math.floor(second:GetWidth()*secondSize),math.floor(second:GetHeight()*secondSize),
			wx.wxIMAGE_QUALITY_HIGH)
	end
end

-- the layout: margins, the main window, the second window overlapping its right part by a third of its width
local M = 60
local mw,mh = main:GetWidth(),main:GetHeight()
local sw,sh = second and second:GetWidth() or 0,second and second:GetHeight() or 0
local overlap = second and math.floor(sw/3) or 0
local groupW = mw + sw - overlap
local groupH = math.max(mh,sh)
local scale = math.min(1,(width - 2*M)/groupW)
local function scaled(img,w,h)
	if scale >= 1 then return img end
	return img:Scale(math.floor(w*scale),math.floor(h*scale),wx.wxIMAGE_QUALITY_HIGH)
end
main = scaled(main,mw,mh)
if second then second = scaled(second,sw,sh) end
mw,mh = main:GetWidth(),main:GetHeight()
if second then sw,sh = second:GetWidth(),second:GetHeight() end
overlap = math.floor(overlap*math.min(scale,1))
groupW,groupH = mw + sw - overlap,math.max(mh,sh)
local floorY = M + groupH					-- where the windows stand
local reflH = math.floor(groupH*0.35)		-- the reflection's height
local W,H = width,floorY + reflH + 20

local bmp = wx.wxBitmap(W,H,24)
local dc = wx.wxMemoryDC()
dc:SelectObject(bmp)
-- the background: dark at the top, darker at the floor
dc:GradientFillLinear(wx.wxRect(0,0,W,floorY),wx.wxColour(44,46,56),wx.wxColour(22,23,28),wx.wxSOUTH)
dc:GradientFillLinear(wx.wxRect(0,floorY,W,H - floorY),wx.wxColour(16,17,21),wx.wxColour(10,10,13),wx.wxSOUTH)
local x0 = math.floor((W - groupW)/2)
-- a soft shadow under each window, then the windows (they stand on the floor)
local function shadow(x,y,w,h)
	for i = 12,1,-1 do
		local a = 6 + (12 - i)*2
		dc:SetPen(wx.wxTRANSPARENT_PEN)
		dc:SetBrush(wx.wxBrush(wx.wxColour(a,a,a + 2),wx.wxBRUSHSTYLE_SOLID))
		dc:DrawRoundedRectangle(x - i,y - i + 6,w + 2*i,h + 2*i - 6,i)
	end
end
local mx,my = x0,floorY - mh
shadow(mx,my,mw,mh)
dc:DrawBitmap(wx.wxBitmap(main),mx,my,false)
if second then
	local sx,sy = x0 + mw - overlap,floorY - sh
	shadow(sx,sy,sw,sh)
	dc:DrawBitmap(wx.wxBitmap(second),sx,sy,false)
end
dc:SelectObject(wx.wxNullBitmap)

-- the reflection: the rows above the floor mirrored below it, fading out
local img = bmp:ConvertToImage()
local data = img:GetData()
local rowLen = W*3
local rows = {}
for y = 0,H - 1 do rows[y] = data:sub(y*rowLen + 1,(y + 1)*rowLen) end
for r = 0,reflH - 1 do
	local src,dst = rows[floorY - 1 - r],rows[floorY + r]
	local a = 0.28*(1 - r/reflH)^1.6
	local t = {}
	for i = 1,rowLen do
		t[i] = string.char(math.floor(dst:byte(i)*(1 - a) + src:byte(i)*a + 0.5))
	end
	rows[floorY + r] = table.concat(t)
end
local outRows = {}
for y = 0,H - 1 do outRows[#outRows + 1] = rows[y] end
img:SetData(table.concat(outRows))
-- a faint line where the windows meet the floor
local final = wx.wxBitmap(img)
dc:SelectObject(final)
dc:SetPen(wx.wxPen(wx.wxColour(70,74,88),1,wx.wxPENSTYLE_SOLID))
dc:DrawLine(x0 - 40,floorY,x0 + groupW + 40,floorY)
dc:SelectObject(wx.wxNullBitmap)
assert(final:SaveFile(out,wx.wxBITMAP_TYPE_PNG),"cannot write "..out)
print("written "..out.." ("..W.." x "..H..")")
