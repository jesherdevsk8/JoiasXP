-- JoiasXP - caixinha abaixo do tooltip vanilla da pilula (habilidade, dono, bebida)
require "ISUI/ISToolTipInv"
local JXP = require "JoiasXP_Shared"

local PAD = 6

local function buildLines(item)
    local lines = {}
    local perk = JXP.pillPerk(item)
    local skill = perk and getText("IGUI_JXP_TT_Skill", JXP.perkName(perk)) or getText("IGUI_JXP_TT_SkillRandom")
    table.insert(lines, { text = skill, r = 0.5, g = 1, b = 0.5 })

    local owner = JXP.pillOwner(item)
    if owner then
        local player = getPlayer()
        local mine = player and JXP.isPillOwner(player, item)
        table.insert(lines, { text = getText("IGUI_JXP_TT_Owner", owner),
            r = 1, g = mine and 1 or 0.4, b = mine and 0.8 or 0.4 })
    end
    table.insert(lines, { text = getText("IGUI_JXP_TT_NeedWater"), r = 0.8, g = 0.8, b = 0.8 })
    return lines
end

local original_render = ISToolTipInv.render
function ISToolTipInv:render()
    original_render(self)
    if not self.item or not JXP.isPill(self.item) then return end
    if ISContextMenu.instance and ISContextMenu.instance.visibleCheck then return end

    local ok, lines = pcall(buildLines, self.item)
    if not ok or not lines or #lines == 0 then return end

    local font = UIFont.Small
    local tm = getTextManager()
    local lh = tm:getFontHeight(font)
    local w = self.width
    for _, l in ipairs(lines) do
        w = math.max(w, tm:MeasureStringX(font, l.text) + PAD * 2)
    end
    local h = #lines * lh + PAD * 2
    local y = self.height
    if self:getY() + y + h > getCore():getScreenHeight() then
        y = -h
    end

    local bg, bc = self.backgroundColor, self.borderColor
    self:drawRect(0, y, w, h, bg.a, bg.r, bg.g, bg.b)
    self:drawRectBorder(0, y, w, h, bc.a, bc.r, bc.g, bc.b)
    for i, l in ipairs(lines) do
        self:drawText(l.text, PAD, y + PAD + (i - 1) * lh, l.r, l.g, l.b, 1, font)
    end
end
