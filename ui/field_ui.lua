
-- ui/field_ui.lua
-- 探索中のHUDとキャラクターパラメーター表示を担当する。

local unitBuilder = require("unit.builder")
local timeUi = require("ui.time")

local M = {}

local labels = {
    vitality = "生命力",
    strength = "腕力",
    magic = "魔力",
    focus = "集中力",
    spirit = "精神力"
}

-- 1行分の文字を描画する。
local function printLine(text, x, y)
    love.graphics.print(text, x, y)
    return y + 14
end

-- 探索中のHUDを描画する。
function M.draw(unit, totalSeconds)
    love.graphics.setColor(1, 1, 1, 1)

    love.graphics.print("M: メニュー", 10, 10)

    if type(totalSeconds) == "number" then
        love.graphics.print(
            timeUi.formatDateTime(totalSeconds),
            10,
            26
        )
    end
end

-- 共通メニュー内にキャラクターパラメーターを描画する。
-- メニューの背景を描画した後に呼び出す。
function M.drawStatus(unit)
    if not unit then
        return
    end

    local screenWidth, screenHeight =
        love.graphics.getDimensions()

    local menuWidth = 360
    local menuHeight = 300

    local x = (screenWidth - menuWidth) / 2
    local y = (screenHeight - menuHeight) / 2

    local cy = y + 132

    love.graphics.setColor(1, 1, 1, 1)

    cy = printLine(
        "キャラクターパラメーター",
        x + 16,
        cy
    )

    for _, key in ipairs(unitBuilder.baseStatKeys()) do
        cy = printLine(
            string.format(
                "%s: %d",
                labels[key] or key,
                unit[key] or 0
            ),
            x + 24,
            cy
        )
    end

    cy = printLine(
        string.format(
            "HP: %d/%d",
            math.floor(unit.hp or 0),
            unit.maxhp or 0
        ),
        x + 24,
        cy
    )

    cy = printLine(
        string.format("物理攻撃: %d", unit.physical_atk or 0),
        x + 24,
        cy
    )

    cy = printLine(
        string.format("魔法攻撃: %d", unit.magic_atk or 0),
        x + 24,
        cy
    )

    cy = printLine(
        string.format("物理防御: %d", unit.physical_def or 0),
        x + 24,
        cy
    )

    printLine(
        string.format("魔法防御: %d", unit.magic_def or 0),
        x + 24,
        cy
    )

    love.graphics.setColor(1, 1, 1, 1)
end

return M
