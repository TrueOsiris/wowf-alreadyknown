local items = {}
local hooks = {}
local overlays = {}
local requested = {}
local scanner
local eventFrame
local controls = {}
local scheduled
local category

C_Timer = { After = function(_, callback) scheduled = callback end }
Settings = {
    RegisterCanvasLayoutCategory = function(panel, name)
        assert(name == "AlreadyKnown")
        return { panel = panel, name = name }
    end,
    RegisterAddOnCategory = function(value) category = value end,
}
ColorPickerFrame = {}
function ColorPickerFrame:SetupColorPickerAndShow(info) self.info = info end
function ColorPickerFrame:GetColorRGB() return self.r, self.g, self.b end

Enum = { ItemClass = { Recipe = 9 } }
ITEM_SPELL_KNOWN = "Already Known"
UIParent = {}
MERCHANT_ITEMS_PER_PAGE = 2
MerchantFrame = { page = 1, selectedTab = 1, shown = true }
function MerchantFrame:IsShown() return self.shown end

local function itemFromLink(link)
    return items[tonumber(link:match("%d+"))]
end

C_Item = {
    GetItemInfoInstant = function(link)
        local item = itemFromLink(link)
        return nil, nil, nil, nil, nil, item.class
    end,
    IsItemDataCachedByID = function(id) return items[id].cached end,
    RequestLoadItemDataByID = function(id) requested[id] = true end,
}

function GetMerchantNumItems() return #items end
function GetMerchantItemID(index) return items[index] and index end
function GetMerchantItemLink(index)
    return items[index] and items[index].link and ("item:" .. index)
end

function hooksecurefunc(name, callback) hooks[name] = callback end
local function widget()
    local result = {}
    function result:SetPoint() end
    function result:SetSize() end
    function result:SetText(text) self.text = text end
    function result:SetScript(name, callback) self[name] = callback end
    function result:SetColorTexture(r, g, b, a) self.color = { r, g, b, a } end
    function result:CreateFontString() return widget() end
    function result:CreateTexture()
        local texture = widget()
        controls.swatch = texture
        return texture
    end
    return result
end
function CreateFrame(kind)
    if kind == "GameTooltip" then
        scanner = {}
        function scanner:SetOwner() end
        function scanner:ClearLines() self.lines = {} end
        function scanner:SetHyperlink(link)
            self.lines = itemFromLink(link).lines
            for i, text in ipairs(self.lines) do
                _G["AlreadyKnownScanTooltipTextLeft" .. i] = {
                    GetText = function() return text end,
                }
            end
        end
        function scanner:NumLines() return #self.lines end
        return scanner
    end
    if kind == "Frame" and not eventFrame then
        eventFrame = { events = {} }
        function eventFrame:RegisterEvent(event) self.events[event] = true end
        function eventFrame:UnregisterEvent(event) self.events[event] = nil end
        function eventFrame:SetScript(_, callback) self.callback = callback end
        return eventFrame
    end
    local control = widget()
    if kind == "Button" then controls[#controls + 1] = control end
    return control
end

for i = 1, MERCHANT_ITEMS_PER_PAGE do
    local button = { icon = {} }
    function button:CreateTexture(_, layer, _, sublevel)
        assert(layer == "ARTWORK" and sublevel == -1)
        local overlay = { shown = false }
        function overlay:SetAllPoints(target) assert(target == button.icon) end
        function overlay:SetTexture(path)
            assert(path == "Interface\\AddOns\\AlreadyKnown\\EdgeGradient.tga")
        end
        function overlay:SetVertexColor(r, g, b) self.color = { r, g, b } end
        function overlay:Show() self.shown = true end
        function overlay:Hide() self.shown = false end
        overlays[i] = overlay
        return overlay
    end
    _G["MerchantItem" .. i .. "ItemButton"] = button
end

assert(loadfile("AlreadyKnown.lua"))("AlreadyKnown")
local function update() hooks.MerchantFrame_UpdateMerchantInfo() end
local function fire(event, ...)
    assert(eventFrame.events[event])
    eventFrame.callback(eventFrame, event, ...)
end
local function shown(index) return overlays[index] and overlays[index].shown or false end

fire("ADDON_LOADED", "AlreadyKnown")
assert(AlreadyKnownDB.color.r == 115 / 255 and AlreadyKnownDB.color.g == 1
    and AlreadyKnownDB.color.b == 115 / 255, "light green is the default")
fire("PLAYER_ENTERING_WORLD")
assert(scheduled, "settings registration must be scheduled")
scheduled()
assert(category and controls[1].text == "Choose color"
    and controls[2].text == "Reset to default", "settings controls must be registered")

items[1] = { class = 9, cached = true, link = true, lines = { "Recipe", ITEM_SPELL_KNOWN } }
items[2] = { class = 9, cached = true, link = true, lines = { "Recipe" } }
items[3] = { class = 2, cached = true, link = true, lines = { ITEM_SPELL_KNOWN } }
items[4] = { class = 9, cached = false, link = false, lines = { ITEM_SPELL_KNOWN } }

update()
assert(shown(1) and not shown(2), "only known recipes should be highlighted")
controls[1].OnClick()
assert(ColorPickerFrame.info.r == 115 / 255 and ColorPickerFrame.info.g == 1,
    "picker must start with the saved color")
ColorPickerFrame.r, ColorPickerFrame.g, ColorPickerFrame.b = 1, 0, 0
ColorPickerFrame.info.swatchFunc()
assert(AlreadyKnownDB.color.r == 1 and AlreadyKnownDB.color.g == 0
    and overlays[1].color[1] == 1 and overlays[1].color[2] == 0
    and controls.swatch.color[2] == 0, "picker changes must update settings and overlays")
ColorPickerFrame.info.cancelFunc()
assert(AlreadyKnownDB.color.g == 1 and overlays[1].color[2] == 1,
    "cancel must restore the previous color")
controls[1].OnClick()
ColorPickerFrame.r, ColorPickerFrame.g, ColorPickerFrame.b = 0, 0, 1
ColorPickerFrame.info.swatchFunc()
assert(AlreadyKnownDB.color.b == 1 and overlays[1].color[1] == 0,
    "a selected color must be saved and applied")
controls[2].OnClick()
assert(AlreadyKnownDB.color.r == 115 / 255 and AlreadyKnownDB.color.g == 1
    and overlays[1].color[2] == 1 and controls.swatch.color[2] == 1,
    "reset must restore the default everywhere")
MerchantFrame.page = 2
update()
assert(not shown(1) and not shown(2), "changing pages must clear old overlays")
assert(requested[4], "uncached merchant items must be requested")
items[4].cached, items[4].link = true, true
fire("ITEM_DATA_LOAD_RESULT", 4, true)
assert(shown(2), "loaded known recipes should be highlighted")
hooks.MerchantFrame_UpdateBuybackInfo()
assert(not shown(2), "buyback must not retain merchant overlays")

MerchantFrame.page = 1
MerchantFrame.selectedTab = 2
fire("SPELLS_CHANGED")
assert(not shown(1), "events must not highlight buyback")
MerchantFrame.selectedTab = 1
update()
items[1].lines = { "Recipe" }
items[2].lines = { "Recipe", ITEM_SPELL_KNOWN }
fire("SPELLS_CHANGED")
assert(not shown(1) and shown(2), "known status must refresh after spell changes")
items[2].link = false
update()
assert(not shown(2), "missing item links must clear previous highlights")
items[2].link = true
fire("GET_ITEM_INFO_RECEIVED", 2, true)
assert(shown(2), "item info arrival must refresh the visible page")
MerchantFrame.shown = false
items[2].lines = { "Recipe" }
fire("SPELLS_CHANGED")
assert(shown(2), "events must not update a closed merchant")
MerchantFrame.shown = true
update()
assert(not shown(2), "reopening the merchant must refresh the overlay")
items[2] = nil
update()
assert(not shown(2), "empty slots must clear overlays")

AlreadyKnownDB.color = { r = 0.1, g = 0.2, b = 0.9 }
AlreadyKnownDB.colorVersion = nil
eventFrame = nil
assert(loadfile("AlreadyKnown.lua"))("AlreadyKnown")
fire("ADDON_LOADED", "AlreadyKnown")
items[1].lines = { "Recipe", ITEM_SPELL_KNOWN }
update()
assert(overlays[1].color[1] == 0.1 and overlays[1].color[3] == 0.9,
    "saved colors must be used after reload")

AlreadyKnownDB.color = { r = 4, g = 0, b = 0 }
eventFrame = nil
assert(loadfile("AlreadyKnown.lua"))("AlreadyKnown")
local originalPrint = print
local warning
print = function(message) warning = message end
fire("ADDON_LOADED", "AlreadyKnown")
print = originalPrint
assert(warning and AlreadyKnownDB.color.r == 115 / 255 and AlreadyKnownDB.color.g == 1,
    "invalid saved colors must be reported and reset")

AlreadyKnownDB = { color = { r = 1, g = 0.72, b = 0.45 } }
eventFrame = nil
assert(loadfile("AlreadyKnown.lua"))("AlreadyKnown")
fire("ADDON_LOADED", "AlreadyKnown")
assert(AlreadyKnownDB.color.r == 115 / 255 and AlreadyKnownDB.color.g == 1,
    "the old orange default must migrate to green")
AlreadyKnownDB.color = { r = 1, g = 0.72, b = 0.45 }
eventFrame = nil
assert(loadfile("AlreadyKnown.lua"))("AlreadyKnown")
fire("ADDON_LOADED", "AlreadyKnown")
assert(AlreadyKnownDB.color.g == 0.72 and AlreadyKnownDB.color.b == 0.45,
    "orange chosen after migration must be preserved")

local file = assert(io.open("EdgeGradient.tga", "rb"))
local texture = file:read("*a")
file:close()
assert(texture:byte(19) == 255 and texture:byte(20) == 255 and texture:byte(21) == 255,
    "the gradient must be neutral so all picker colors render correctly")
local function alpha(x, y)
    return texture:byte(18 + (y * 128 + x) * 4 + 4)
end
assert(alpha(0, 64) == 128 and alpha(127, 64) == 128
    and alpha(64, 0) == 128 and alpha(64, 127) == 128,
    "all edges must have approximately 50% opacity")
assert(alpha(16, 64) > 0 and alpha(16, 64) < 128,
    "the edge must fade toward the center")
assert(alpha(64, 64) == 0, "the center must be fully transparent")
print("AlreadyKnown tests passed")
