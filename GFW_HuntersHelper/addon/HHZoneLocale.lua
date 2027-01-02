local addonName = ...
---@type HuntersHelper
local addon = _G.LibStub("AceAddon-3.0"):GetAddon(addonName)
---@class HHZoneLocale
local HHZoneLocale = addon:NewModule("HHZoneLocale", "AceConsole-3.0")

local SubZone = _G.LibStub("LibBabble-SubZone-3.0")
HHZoneLocale.babble_table = SubZone:GetLookupTable()
HHZoneLocale.babble_table_reverse = SubZone:GetReverseLookupTable()

function HHZoneLocale.unlocalize(zoneName)
    local key = HHZoneLocale.babble_table_reverse[zoneName]
    if (key) then
        return key;
    else
        return zoneName;
    end
end

function HHZoneLocale.localize(zoneName)
    local key = HHZoneLocale.babble_table[zoneName]
    if (key) then
        return key;
    else
        return zoneName;
    end
end

function HHZoneLocale.zoneIdFromName(zoneName)
    assert(SubZone.MapData.AreaToID[zoneName], ("Zone ID for %s not found"):format(zoneName))
    return SubZone.MapData.AreaToID[zoneName]
end