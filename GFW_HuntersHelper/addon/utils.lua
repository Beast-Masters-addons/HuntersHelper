local addonName = ...
---@type HuntersHelper
local addon = _G.LibStub("AceAddon-3.0"):GetAddon(addonName)
---@class HHUtils
local lib = addon:NewModule("Utils", "AceConsole-3.0")

---@type LibHunterPetInfo
local LibPet = _G.LibStub("LibHunterPetInfo")
---@type LibHunterPetSpells
local PetSpells = _G.LibStub("LibHunterPetSpells")
---@type HHSpells
local HHSpells = addon:GetModule("HHSpells")
local L = _G.LibStub("AceLocale-3.0"):GetLocale("GFW_HuntersHelper")

local C_Spell = _G.C_Spell
local RANK = _G.RANK --Localized global string

---Replaces FHH_SpellDescription
function lib:spellDescription(spellId, pretty)
    local spellInfo = PetSpells.getSpellInfo(spellId)
    local spellName = C_Spell.GetSpellName(spellId)
    if not spellName then
        self:Print(("Localized name not found for spell %d"):format(spellId))
        spellName = spellInfo["name"]
    end
    if (spellInfo["rank"]) then
        if (pretty) then
            return ("%s (%s %d)"):format(spellName, RANK, spellInfo["rank"])
        else
            return spellName .. " " .. spellInfo["rank"];
        end
    else
        return spellName;
    end
end

---Generate tooltip for LDB or minimap icon
---@param tooltip GameTooltip GameTooltip object
function lib:beastsTooltip(tooltip)
    local zoneCritters = _G.FHH_CurrentZoneLearnableBeasts();
    local zoneCrittersCount = _G.GFWTable.Count(zoneCritters)
    local color;
    if (zoneCrittersCount > 0) then
        color = HIGHLIGHT_FONT_COLOR;
        tooltip:AddLine(L["%d beasts with learnable abilities in this zone"]:format(zoneCrittersCount), color.r, color.g, color.b);
        for petId, petInfo in pairs(zoneCritters) do
            local beastString = LibPet.petLevelString(petInfo)

            for _, spellId in ipairs(LibPet.petSpells(petId) or {}) do
                --TODO: Sort by rank?
                local spellInfo = PetSpells.getSpellInfo(spellId)
                local spellName = C_Spell.GetSpellName(spellId)
                if spellName == nil then
                    error(("Unable to get spell name for spell %d"):format(spellId))
                end

                local spellColor;
                if HHSpells:isSpellKnown(spellInfo['icon'], spellInfo['rank']) then
                    spellColor = GRAY_FONT_COLOR;
                else
                    spellColor = GREEN_FONT_COLOR;
                end
                tooltip:AddDoubleLine(beastString, _G.FHH_SpellDescription(spellName, spellInfo['rank'], true),
                        color.r, color.g, color.b, spellColor.r, spellColor.g, spellColor.b);
                beastString = " ";
            end
        end
    else
        color = GRAY_FONT_COLOR;
        tooltip:AddLine(L["%d beasts with learnable abilities in this zone"]:format(0), color.r, color.g, color.b);
    end
end