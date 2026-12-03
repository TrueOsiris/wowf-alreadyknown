local addonName = ...
local RECIPE_CLASS = Enum.ItemClass.Recipe
local getItemInfoInstant = C_Item.GetItemInfoInstant
local DEFAULT_R, DEFAULT_G, DEFAULT_B = 115 / 255, 1, 115 / 255
local overlays = {}
local checkmarks = {}
local swatch
local settingsScheduled = false

local function updateCheckmark(index)
    local checkmark = checkmarks[index]
    if AlreadyKnownDB.showCheckmark and overlays[index]:IsShown() then
        checkmark:Show()
    else
        checkmark:Hide()
    end
end

local function setColor(r, g, b)
    AlreadyKnownDB.color = { r = r, g = g, b = b }
    for _, overlay in pairs(overlays) do
        overlay:SetVertexColor(r, g, b)
    end
    if swatch then
        swatch:SetColorTexture(r, g, b, 1)
    end
end

local function validComponent(value)
    return type(value) == "number" and value >= 0 and value <= 1
end

local function loadSettings()
    if AlreadyKnownDB ~= nil and type(AlreadyKnownDB) ~= "table" then
        print("AlreadyKnown: Invalid saved settings; restoring defaults.")
        AlreadyKnownDB = nil
    end
    AlreadyKnownDB = AlreadyKnownDB or {}
    local color = AlreadyKnownDB.color
    if color == nil then
        setColor(DEFAULT_R, DEFAULT_G, DEFAULT_B)
    elseif type(color) ~= "table" or not validComponent(color.r)
        or not validComponent(color.g) or not validComponent(color.b) then
        print("AlreadyKnown: Invalid saved color; restoring the default.")
        setColor(DEFAULT_R, DEFAULT_G, DEFAULT_B)
    -- Migrate the previous default once, so users can still choose it later.
    elseif AlreadyKnownDB.colorVersion == nil
        and color.r == 1 and color.g == 0.72 and color.b == 0.45 then
        setColor(DEFAULT_R, DEFAULT_G, DEFAULT_B)
    end
    AlreadyKnownDB.colorVersion = 1
    if AlreadyKnownDB.showCheckmark == nil then
        AlreadyKnownDB.showCheckmark = true
    elseif type(AlreadyKnownDB.showCheckmark) ~= "boolean" then
        print("AlreadyKnown: Invalid checkmark setting; restoring the default.")
        AlreadyKnownDB.showCheckmark = true
    end
end

local function registerSettings()
    local panel = CreateFrame("Frame")
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("AlreadyKnown")

    local label = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -24)
    label:SetText("Known recipe overlay color")

    local colorButton = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    colorButton:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -12)
    colorButton:SetSize(130, 24)
    colorButton:SetText("Choose color")

    swatch = panel:CreateTexture(nil, "ARTWORK")
    swatch:SetPoint("LEFT", colorButton, "RIGHT", 12, 0)
    swatch:SetSize(24, 24)
    local color = AlreadyKnownDB.color
    swatch:SetColorTexture(color.r, color.g, color.b, 1)

    colorButton:SetScript("OnClick", function()
        local previous = AlreadyKnownDB.color
        local r, g, b = previous.r, previous.g, previous.b
        ColorPickerFrame:SetupColorPickerAndShow({
            r = r, g = g, b = b, hasOpacity = false,
            swatchFunc = function()
                setColor(ColorPickerFrame:GetColorRGB())
            end,
            cancelFunc = function()
                setColor(r, g, b)
            end,
        })
    end)

    local reset = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    reset:SetPoint("TOPLEFT", colorButton, "BOTTOMLEFT", 0, -16)
    reset:SetSize(130, 24)
    reset:SetText("Reset to default")
    reset:SetScript("OnClick", function()
        setColor(DEFAULT_R, DEFAULT_G, DEFAULT_B)
    end)

    local checkbox = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    checkbox:SetPoint("TOPLEFT", reset, "BOTTOMLEFT", -3, -16)
    checkbox:SetSize(24, 24)
    checkbox:SetChecked(AlreadyKnownDB.showCheckmark)
    checkbox:SetScript("OnClick", function(self)
        AlreadyKnownDB.showCheckmark = not not self:GetChecked()
        for index in pairs(checkmarks) do
            updateCheckmark(index)
        end
    end)

    local checkboxLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    checkboxLabel:SetPoint("LEFT", checkbox, "RIGHT", 4, 0)
    checkboxLabel:SetText("Show green checkmark on known recipes")

    local category = Settings.RegisterCanvasLayoutCategory(panel, "AlreadyKnown")
    Settings.RegisterAddOnCategory(category)
end

local scanner = CreateFrame("GameTooltip", "AlreadyKnownScanTooltip", UIParent, "GameTooltipTemplate")
scanner:SetOwner(UIParent, "ANCHOR_NONE")

local function isKnownRecipe(link)
    if not link then
        return false
    end

    local _, _, _, _, _, classID = getItemInfoInstant(link)
    if classID ~= RECIPE_CLASS then
        return false
    end

    scanner:ClearLines()
    scanner:SetHyperlink(link)
    for i = 1, scanner:NumLines() do
        local line = _G["AlreadyKnownScanTooltipTextLeft" .. i]
        if line and line:GetText() == ITEM_SPELL_KNOWN then
            return true
        end
    end
    return false
end

local function hideOverlay(index)
    if overlays[index] then
        overlays[index]:Hide()
        checkmarks[index]:Hide()
    end
end

local function hideOverlays()
    for index in pairs(overlays) do
        hideOverlay(index)
    end
end

local function updateMerchant()
    if not MerchantFrame:IsShown() or MerchantFrame.selectedTab ~= 1 then
        hideOverlays()
        return
    end

    local count = GetMerchantNumItems()
    for i = 1, MERCHANT_ITEMS_PER_PAGE do
        local overlay = overlays[i]
        local index = (MerchantFrame.page - 1) * MERCHANT_ITEMS_PER_PAGE + i
        if index <= count then
            local itemID = GetMerchantItemID(index)
            if itemID and not C_Item.IsItemDataCachedByID(itemID) then
                C_Item.RequestLoadItemDataByID(itemID)
            end
            if isKnownRecipe(GetMerchantItemLink(index)) then
                if not overlay then
                    local button = _G["MerchantItem" .. i .. "ItemButton"]
                    overlay = button:CreateTexture(nil, "ARTWORK", nil, -1)
                    overlay:SetAllPoints(button.icon)
                    overlay:SetTexture("Interface\\AddOns\\AlreadyKnown\\EdgeGradient.tga")
                    overlays[i] = overlay

                    local checkmark = button:CreateTexture(nil, "OVERLAY", nil, 3)
                    checkmark:SetSize(24, 24)
                    checkmark:SetPoint("BOTTOMRIGHT", button.icon, "BOTTOMRIGHT", 2, -2)
                    checkmark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
                    checkmark:SetVertexColor(0.25, 1, 0.25)
                    checkmarks[i] = checkmark
                end
                local color = AlreadyKnownDB.color
                overlay:SetVertexColor(color.r, color.g, color.b)
                overlay:Show()
                updateCheckmark(i)
            elseif overlay then
                hideOverlay(i)
            end
        elseif overlay then
            hideOverlay(i)
        end
    end
end

hooksecurefunc("MerchantFrame_UpdateMerchantInfo", updateMerchant)
hooksecurefunc("MerchantFrame_UpdateBuybackInfo", hideOverlays)

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
events:RegisterEvent("ITEM_DATA_LOAD_RESULT")
events:RegisterEvent("SPELLS_CHANGED")
events:SetScript("OnEvent", function(_, event, itemID, success)
    if event == "ADDON_LOADED" then
        if itemID == addonName then
            loadSettings()
            events:UnregisterEvent("ADDON_LOADED")
        end
        return
    elseif event == "PLAYER_ENTERING_WORLD" then
        if not settingsScheduled then
            settingsScheduled = true
            C_Timer.After(0, registerSettings)
            events:UnregisterEvent("PLAYER_ENTERING_WORLD")
        end
        return
    end

    if not MerchantFrame:IsShown() or MerchantFrame.selectedTab ~= 1 then
        return
    end
    if event == "SPELLS_CHANGED" then
        updateMerchant()
    elseif success and itemID then
        local first = (MerchantFrame.page - 1) * MERCHANT_ITEMS_PER_PAGE + 1
        local last = math.min(first + MERCHANT_ITEMS_PER_PAGE - 1, GetMerchantNumItems())
        for index = first, last do
            if GetMerchantItemID(index) == itemID then
                updateMerchant()
                break
            end
        end
    end
end)
