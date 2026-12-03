local items = {}
local hooks = {}
local overlays = {}
local checkmarks = {}
local requested = {}
local scanner
local eventFrame
local controls = { swatches = {} }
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
    function result:SetAllPoints() end
    function result:SetHighlightTexture() end
    function result:SetText(text) self.text = text end
    function result:SetScript(name, callback) self[name] = callback end
    function result:SetChecked(value) self.checked = value end
    function result:GetChecked() return self.checked end
    function result:SetColorTexture(r, g, b, a) self.color = { r, g, b, a } end
    function result:CreateFontString() return widget() end
    function result:CreateTexture(_, layer)
        local texture = widget()
        if layer == "ARTWORK" then
            controls.swatches[#controls.swatches + 1] = texture
        end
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
    if kind == "CheckButton" then controls.checkbox = control end
    return control
end

for i = 1, MERCHANT_ITEMS_PER_PAGE do
    local button = { icon = {} }
    function button:CreateTexture(_, layer, _, sublevel)
        assert((layer == "ARTWORK" and sublevel == -1)
            or (layer == "OVERLAY" and sublevel == 3))
        local overlay = { shown = false }
        function overlay:SetAllPoints(target) assert(target == button.icon) end
        function overlay:SetSize(width, height)
            assert(layer == "OVERLAY" and width == 28 and height == 28)
        end
        function overlay:SetPoint(point, target, relativePoint, x, y)
            assert(point == "BOTTOMRIGHT" and target == button.icon
                and relativePoint == "BOTTOMRIGHT" and x == 2 and y == -2)
        end
        function overlay:SetTexture(path)
            if layer == "ARTWORK" then
                assert(path == "Interface\\AddOns\\AlreadyKnown\\EdgeGradient.tga")
            else
                assert(path == "Interface\\Buttons\\UI-CheckBox-Check")
            end
        end
        function overlay:SetVertexColor(r, g, b) self.color = { r, g, b } end
        function overlay:SetDesaturated(value) self.desaturated = value end
        function overlay:Show() self.shown = true end
        function overlay:Hide() self.shown = false end
        function overlay:IsShown() return self.shown end
        if layer == "ARTWORK" then
            overlays[i] = overlay
        else
            checkmarks[i] = overlay
        end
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
local function checked(index) return checkmarks[index] and checkmarks[index].shown or false end

fire("ADDON_LOADED", "AlreadyKnown")
assert(AlreadyKnownDB.color.r == 1 and AlreadyKnownDB.color.g == 0.78
    and AlreadyKnownDB.color.b == 0.18, "yellow-orange is the default")
fire("PLAYER_ENTERING_WORLD")
assert(scheduled, "settings registration must be scheduled")
scheduled()
assert(category and controls[2].text == "Choose color" and controls[3].text == "Reset"
    and controls[5].text == "Choose color" and controls[6].text == "Reset",
    "both color controls must be registered")
assert(AlreadyKnownDB.showCheckmark and controls.checkbox.checked,
    "checkmarks must be enabled by default")
assert(AlreadyKnownDB.checkmarkColor.r == 1 and AlreadyKnownDB.checkmarkColor.g == 0.68
    and AlreadyKnownDB.checkmarkColor.b == 0.1, "checkmark should default to bright orange")

items[1] = { class = 9, cached = true, link = true, lines = { "Recipe", ITEM_SPELL_KNOWN } }
items[2] = { class = 9, cached = true, link = true, lines = { "Recipe" } }
items[3] = { class = 2, cached = true, link = true, lines = { ITEM_SPELL_KNOWN } }
items[4] = { class = 9, cached = false, link = false, lines = { ITEM_SPELL_KNOWN } }

update()
assert(shown(1) and not shown(2), "only known recipes should be highlighted")
assert(checked(1) and not checked(2), "only known recipes should receive a checkmark")
assert(checkmarks[1].desaturated and checkmarks[1].color[1] == 1
    and checkmarks[1].color[2] == 0.68 and checkmarks[1].color[3] == 0.1,
    "checkmark should use the neutral texture and bright orange default")
controls[4].OnClick()
assert(ColorPickerFrame.info.r == 1 and ColorPickerFrame.info.g == 0.68,
    "checkmark picker must start with its saved color")
ColorPickerFrame.r, ColorPickerFrame.g, ColorPickerFrame.b = 0, 0, 1
ColorPickerFrame.info.swatchFunc()
assert(AlreadyKnownDB.checkmarkColor.b == 1 and checkmarks[1].color[1] == 0
    and controls.swatches[2].color[3] == 1 and overlays[1].color[2] == 0.78,
    "checkmark color changes must update the checkmark without changing the overlay")
ColorPickerFrame.info.cancelFunc()
assert(AlreadyKnownDB.checkmarkColor.g == 0.68 and checkmarks[1].color[1] == 1,
    "cancel must restore the previous checkmark color")
controls[5].OnClick()
ColorPickerFrame.r, ColorPickerFrame.g, ColorPickerFrame.b = 1, 1, 0
ColorPickerFrame.info.swatchFunc()
assert(checkmarks[1].color[2] == 1 and controls.swatches[2].color[2] == 1,
    "yellow can be selected using the checkmark picker")
controls[6].OnClick()
assert(AlreadyKnownDB.checkmarkColor.g == 0.68 and checkmarks[1].color[2] == 0.68,
    "reset must restore only the checkmark default")
controls.checkbox:SetChecked(false)
controls.checkbox.OnClick(controls.checkbox)
assert(not AlreadyKnownDB.showCheckmark and not checked(1) and shown(1),
    "disabling the checkmark must leave the overlay visible")
controls.checkbox:SetChecked(true)
controls.checkbox.OnClick(controls.checkbox)
assert(AlreadyKnownDB.showCheckmark and checked(1) and not checked(2),
    "enabling the checkmark must update only known recipes")
controls[1].OnClick()
assert(ColorPickerFrame.info.r == 1 and ColorPickerFrame.info.g == 0.78,
    "picker must start with the saved color")
ColorPickerFrame.r, ColorPickerFrame.g, ColorPickerFrame.b = 1, 0, 0
ColorPickerFrame.info.swatchFunc()
assert(AlreadyKnownDB.color.r == 1 and AlreadyKnownDB.color.g == 0
    and overlays[1].color[1] == 1 and overlays[1].color[2] == 0
    and controls.swatches[1].color[2] == 0, "picker changes must update settings and overlays")
ColorPickerFrame.info.cancelFunc()
assert(AlreadyKnownDB.color.g == 0.78 and overlays[1].color[2] == 0.78,
    "cancel must restore the previous color")
controls[1].OnClick()
ColorPickerFrame.r, ColorPickerFrame.g, ColorPickerFrame.b = 0, 0, 1
ColorPickerFrame.info.swatchFunc()
assert(AlreadyKnownDB.color.b == 1 and overlays[1].color[1] == 0,
    "a selected color must be saved and applied")
controls[3].OnClick()
assert(AlreadyKnownDB.color.r == 1 and AlreadyKnownDB.color.g == 0.78
    and overlays[1].color[2] == 0.78 and controls.swatches[1].color[2] == 0.78,
    "reset must restore the default everywhere")
MerchantFrame.page = 2
update()
assert(not shown(1) and not shown(2), "changing pages must clear old overlays")
assert(not checked(1) and not checked(2), "changing pages must clear old checkmarks")
assert(requested[4], "uncached merchant items must be requested")
items[4].cached, items[4].link = true, true
fire("ITEM_DATA_LOAD_RESULT", 4, true)
assert(shown(2), "loaded known recipes should be highlighted")
assert(checked(2), "loaded known recipes should have a checkmark")
hooks.MerchantFrame_UpdateBuybackInfo()
assert(not shown(2) and not checked(2), "buyback must not retain merchant indicators")
controls.checkbox:SetChecked(false)
controls.checkbox.OnClick(controls.checkbox)
controls.checkbox:SetChecked(true)
controls.checkbox.OnClick(controls.checkbox)
assert(not checked(2), "re-enabling checkmarks must not mark buyback items")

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
assert(not checked(1) and checked(2), "checkmarks must follow known status changes")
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
AlreadyKnownDB.showCheckmark = false
AlreadyKnownDB.checkmarkColor = { r = 0.3, g = 0.4, b = 0.7 }
AlreadyKnownDB.checkmarkColorVersion = nil
eventFrame = nil
assert(loadfile("AlreadyKnown.lua"))("AlreadyKnown")
fire("ADDON_LOADED", "AlreadyKnown")
items[1].lines = { "Recipe", ITEM_SPELL_KNOWN }
update()
assert(overlays[1].color[1] == 0.1 and overlays[1].color[3] == 0.9,
    "saved colors must be used after reload")
assert(not AlreadyKnownDB.showCheckmark and not checked(1) and shown(1),
    "disabled checkmarks must stay disabled after reload")
assert(checkmarks[1].color[1] == 0.3 and checkmarks[1].color[3] == 0.7,
    "saved checkmark colors must be used after reload")

AlreadyKnownDB.color = { r = 4, g = 0, b = 0 }
eventFrame = nil
assert(loadfile("AlreadyKnown.lua"))("AlreadyKnown")
local originalPrint = print
local warning
print = function(message) warning = message end
fire("ADDON_LOADED", "AlreadyKnown")
print = originalPrint
assert(warning and AlreadyKnownDB.color.r == 1 and AlreadyKnownDB.color.g == 0.78,
    "invalid saved colors must be reported and reset")

AlreadyKnownDB.checkmarkColor = { r = 0, g = 2, b = 0 }
eventFrame = nil
assert(loadfile("AlreadyKnown.lua"))("AlreadyKnown")
warning = nil
print = function(message) warning = message end
fire("ADDON_LOADED", "AlreadyKnown")
print = originalPrint
assert(warning and AlreadyKnownDB.checkmarkColor.r == 1
    and AlreadyKnownDB.checkmarkColor.g == 0.68,
    "invalid checkmark colors must be reported and reset")

AlreadyKnownDB = { color = { r = 1, g = 0.72, b = 0.45 } }
eventFrame = nil
assert(loadfile("AlreadyKnown.lua"))("AlreadyKnown")
fire("ADDON_LOADED", "AlreadyKnown")
assert(AlreadyKnownDB.color.r == 1 and AlreadyKnownDB.color.g == 0.78,
    "the old orange default must migrate to yellow-orange")
AlreadyKnownDB.color = { r = 1, g = 0.72, b = 0.45 }
eventFrame = nil
assert(loadfile("AlreadyKnown.lua"))("AlreadyKnown")
fire("ADDON_LOADED", "AlreadyKnown")
assert(AlreadyKnownDB.color.g == 0.72 and AlreadyKnownDB.color.b == 0.45,
    "orange chosen after migration must be preserved")

AlreadyKnownDB = {
    color = { r = 0.4509803921568628, g = 1, b = 0.4509803921568628 },
    colorVersion = 1,
    checkmarkColor = { r = 1, g = 0.25, b = 0.08 },
}
eventFrame = nil
assert(loadfile("AlreadyKnown.lua"))("AlreadyKnown")
fire("ADDON_LOADED", "AlreadyKnown")
assert(AlreadyKnownDB.color.r == 1 and AlreadyKnownDB.color.g == 0.78
    and AlreadyKnownDB.color.b == 0.18,
    "the previous green default must migrate even after saved-value rounding")
assert(AlreadyKnownDB.checkmarkColor.r == 1 and AlreadyKnownDB.checkmarkColor.g == 0.68
    and AlreadyKnownDB.checkmarkColor.b == 0.1, "the previous checkmark default must migrate")
AlreadyKnownDB.color = { r = 115 / 255, g = 1, b = 115 / 255 }
AlreadyKnownDB.checkmarkColor = { r = 1, g = 0.25, b = 0.08 }
eventFrame = nil
assert(loadfile("AlreadyKnown.lua"))("AlreadyKnown")
fire("ADDON_LOADED", "AlreadyKnown")
assert(AlreadyKnownDB.color.g == 1 and AlreadyKnownDB.checkmarkColor.g == 0.25,
    "old colors deliberately selected after migration must be preserved")

local file = assert(io.open("EdgeGradient.tga", "rb"))
local texture = file:read("*a")
file:close()
assert(texture:byte(19) == 255 and texture:byte(20) == 255 and texture:byte(21) == 255,
    "the gradient must be neutral so all picker colors render correctly")
local function alpha(x, y)
    return texture:byte(18 + (y * 128 + x) * 4 + 4)
end
assert(alpha(0, 64) == 153 and alpha(127, 64) == 153
    and alpha(64, 0) == 153 and alpha(64, 127) == 153,
    "all edges must have approximately 60% opacity")
assert(alpha(16, 64) > 0 and alpha(16, 64) < 153,
    "the edge must fade toward the center")
assert(alpha(64, 64) == 0, "the center must be fully transparent")
print("AlreadyKnown tests passed")
