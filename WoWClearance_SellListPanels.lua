-- WoWClearance_SellListPanels - the Sell List page (character + account lists).
-- Author:  Serv
-- Source:  https://github.com/powerfulqa/WoWClearance
-- License: see LICENSE; attribution preservation is required.
--
-- Stage 8e-iv of the multi-stage file split (docs/CODE_REVIEW.md item 4).
-- Both lists are list-management UIs anchored on the shared CreateListUI
-- helper.
--
-- 2026-12-05 (owner's decision): the two lists share ONE sidebar page. A
-- "This character / All characters" switch at the top shows one list at a
-- time. Both frames keep their names: WoWClearanceOptionsAccountWhitelist
-- is now a child view inside WoWClearanceOptionsWhitelist instead of a page
-- of its own, so every caller that refreshes `_G[name].listUI` (the bag
-- context menu, profile load, import) still works unchanged.
--
-- Keep the two lists visibly separate: they behave differently when an item
-- is rescued from deletion (WC-TRAP in WoWClearance_Decision.lua), so never
-- show them as one combined list.
--
-- Cross-file dependencies satisfied by NS:
--   * NS.compCache (Core) - initPanel, setPanelWidth, registerWidth
--   * NS.MakeHeader / NS.MakeLabel (8e-i)
--   * NS.CreateListUI / NS.AddScanByQualityRow (8e-iv prep)
--   * Various WoW globals - CreateFrame, etc.

local NS = select(2, ...)
local WC_compCache = NS.compCache
local L = NS.L

-- Where each list's own text starts: below the page heading (-16) and the
-- scope switch (-44).
local VIEW_TOP = -72

-- Shared body of both list views: description, grey note, add-from-bags
-- row, then the list filling the rest of the page.
local function buildListView(view, listKey, listName, scanName, desc, note)
    local descLabel = NS.MakeLabel(view, desc, 16, VIEW_TOP)
    local descNote = view:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    descNote:SetPoint("TOPLEFT", descLabel, "BOTTOMLEFT", 0, -6)
    WC_compCache.setPanelWidth(descNote, 16)
    descNote:SetJustifyH("LEFT")
    descNote:SetJustifyV("TOP")
    if descNote.SetWordWrap then
        descNote:SetWordWrap(true)
    end
    descNote:SetText(note)

    -- Cascade-anchor the scan row to the grey note's BOTTOMLEFT so it stays
    -- below regardless of how many lines the description / note wrap to.
    local scanRow = NS.AddScanByQualityRow(view, descNote, listKey, scanName, function()
        if view.listUI then
            view.listUI:Refresh()
        end
    end, 0, -10)

    -- v2.76.0 (Serv report): the second argument is the LIST'S NAME, used
    -- in the Clear All confirmation and every chat message about this list
    -- - it is not rendered as a heading.
    view.listUI = NS.CreateListUI(view, listName, listKey, 16, -118)
    view.listUI:ClearAllPoints()
    view.listUI:SetPoint("TOPLEFT", scanRow, "BOTTOMLEFT", 0, -16)
    view.listUI:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", -16, 16)
    view.listUI:Refresh()
end

local WhitelistPanel = CreateFrame("Frame", "WoWClearanceOptionsWhitelist", NS.OptionsHost())
WhitelistPanel.name = "Sell List"
WhitelistPanel.parent = "WoWClearance"

-- The account list: a child view of the Sell List page, hidden until the
-- switch selects it. Built lazily on its first show, like a page.
local AccountWhitelistPanel = CreateFrame("Frame", "WoWClearanceOptionsAccountWhitelist", WhitelistPanel)
-- .name labels Help's "Open ..." button; NS.OpenOptionsPanel opens the
-- Sell List page with this view selected.
AccountWhitelistPanel.name = "Account Sell List"
AccountWhitelistPanel:SetAllPoints(WhitelistPanel)
AccountWhitelistPanel:Hide()

AccountWhitelistPanel:SetScript("OnShow", function(self)
    WC_compCache.initPanel(self, function(self)
        if self.listUI then
            self.listUI:Refresh()
        end
    end, function(self)
        buildListView(
            self,
            "accountWhitelist",
            L["Account-Wide Items"],
            L["the Account Sell List"],
            L["Items |cffffff00every|r character on this account should sell. Good for shared trash like reagents or seasonal drops."],
            L["|cffaaaaaaThis list isn't part of profiles - it stays the same when you switch profiles.|r"]
        )
    end)
end)

WhitelistPanel:SetScript("OnShow", function(self)
    WC_compCache.initPanel(self, function(self)
        local view = self._showAccount and AccountWhitelistPanel or self.charView
        if view and view.listUI then
            view.listUI:Refresh()
        end
    end, function(self)
        local heading = NS.MakeHeader(self, L["Sell List"], -16)
        NS.AddHelpIcon(self, heading, "LEFT", "RIGHT", 8, 0, "what-are-the-lists")

        -- The character list lives in its own child view so the switch can
        -- hide it as one piece.
        local charView = CreateFrame("Frame", nil, self)
        charView:SetAllPoints(self)
        self.charView = charView
        buildListView(
            charView,
            "whitelist",
            L["Sell List"],
            L["the Sell List"],
            L["Items this character should always sell. Use the |cffb6ffb6Add from bags|r buttons to add by colour, or shift-click an item to add it."],
            L["|cffaaaaaaOnly this character sells these. For items every character should sell, switch to |r|cffb6ffb6All characters|r|cffaaaaaa above.|r"]
        )
        -- Callers that refresh the character list read `.listUI` on the page.
        self.listUI = charView.listUI

        local charRadio = CreateFrame("CheckButton", nil, self, "UIRadioButtonTemplate")
        charRadio:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -8)
        local charLbl = self:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        charLbl:SetPoint("LEFT", charRadio, "RIGHT", 4, 0)
        charLbl:SetText(L["This character"])

        local acctRadio = CreateFrame("CheckButton", nil, self, "UIRadioButtonTemplate")
        acctRadio:SetPoint("LEFT", charLbl, "RIGHT", 16, 0)
        local acctLbl = self:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        acctLbl:SetPoint("LEFT", acctRadio, "RIGHT", 4, 0)
        acctLbl:SetText(L["All characters"])
        NS.AddHelpIcon(self, acctLbl, "LEFT", "RIGHT", 6, 0, "share-sell-list-across-chars")

        local function showScope(account)
            self._showAccount = account
            charRadio:SetChecked(not account)
            acctRadio:SetChecked(account)
            charView:SetShown(not account)
            AccountWhitelistPanel:SetShown(account)
        end
        charRadio:SetScript("OnClick", function()
            showScope(false)
            PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
        end)
        acctRadio:SetScript("OnClick", function()
            showScope(true)
            PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
        end)
        self.ShowSellListScope = showScope
        showScope(self._showAccount == true)
    end)
end)
