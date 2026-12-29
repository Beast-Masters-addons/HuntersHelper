local addonName = ...
---@class HuntersHelper
local addon = _G.LibStub("AceAddon-3.0"):NewAddon(addonName)

function addon:OnEnable()
    addon:GetModule("HHEvents")
end


addon.name = 'Hunters Helper'
addon.real_name = addonName
addon.internal_name = 'GFW_HuntersHelper'
addon.version = '@version@'
