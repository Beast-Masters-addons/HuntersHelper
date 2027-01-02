local addonName = ...
---@type HuntersHelper
local addon = _G.LibStub("AceAddon-3.0"):GetAddon(addonName)
---@class HHEvents
local events = addon:NewModule("HHEvents", "AceEvent-3.0", "AceConsole-3.0")

---@type HHSpells
local spells --Loaded on run
---@type LibHunterPetTraining
local training = _G.LibStub("LibHunterPetTraining")

local canaccessvalue = _G.canaccessvalue
local InCombatLockdown = _G.InCombatLockdown

function events:OnEnable()
    spells = addon:GetModule("HHSpells")
    self:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
    if training.use_trainer_api then
        print('Register trainer events')
        self:RegisterEvent("TRAINER_SHOW")
    else
        print('Register craft events')
        self:RegisterEvent("CRAFT_SHOW");
        self:RegisterEvent("CRAFT_UPDATE");
        self:RegisterEvent("CRAFT_CLOSE");
    end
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

function events:CRAFT_SHOW()
    local _, _, _, _, loadable, _, _ = C_AddOns.GetAddOnInfo("GFW_HuntersHelperUI");
    if (loadable and training:isPetTraining()) then
        if (not C_AddOns.IsAddOnLoaded("GFW_HuntersHelperUI")) then
            UIParentLoadAddOn("GFW_HuntersHelperUI");
        end
        FHH_HideCraftFrame(self);
        spells:scanCraftFrame()
        ShowUIPanel(FHH_UI); --TODO: Do not call this in combat
        FHH_ReplacingCraftFrame = true;
    else
        FHH_RestoreCraftFrame();
        FHH_ReplacingCraftFrame = nil;
    end
end

function events:CRAFT_UPDATE()
    spells:scanCraftFrame()
end

function events:CRAFT_CLOSE()
    if (FHH_ReplacingCraftFrame and C_AddOns.IsAddOnLoaded("GFW_HuntersHelperUI")) then
        HideUIPanel(FHH_UI);
    end
end

function events:TRAINER_SHOW()
    spells:scanCraftFrame()
end