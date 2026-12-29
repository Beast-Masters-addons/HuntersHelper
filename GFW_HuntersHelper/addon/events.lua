local addonName = ...
---@type HuntersHelper
local addon = _G.LibStub("AceAddon-3.0"):GetAddon(addonName)
---@class HHEvents
local events = addon:NewModule("HHEvents", "AceEvent-3.0", "AceConsole-3.0")
local canaccessvalue = _G.canaccessvalue

function events:OnEnable()
    self:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
end

function events:UNIT_SPELLCAST_CHANNEL_START(event, unitTarget, castGUID, spellID, castBarID)
    if not canaccessvalue(spellID) or spellID ~= 1515 then
        return
    end
    self:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")
    --@debug@
    self:Print(("Taming %s"):format(UnitName("target")))
    --@end-debug@
end

function events:UNIT_SPELLCAST_CHANNEL_STOP(event, unitTarget, castGUID, spellID, interruptedBy, castBarID)
    if not canaccessvalue(spellID) or spellID ~= 1515 then
        return
    end
    --@debug@
    self:Print(("Tamed %s"):format(UnitName("target")))
    --@end-debug@
    FHH_State.TamingCritter = UnitName("target");
    local unlocalizedCreepName = GFWTable.KeyOf(FHH_Localized, FHH_State.TamingCritter);
    if (unlocalizedCreepName) then
        FHH_State.TamingCritter = unlocalizedCreepName;
    end
    FHH_State.TamingType = UnitClassification("target");

    self:UnRegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")
end