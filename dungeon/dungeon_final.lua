
-- dungeon/dungeon_final.lua
-- ラストダンジョンの独立シーン。
-- 今回は入退場の接続と退出先の選択だけを担当する。

local M = {}

local transition = require("core.transition")
local scene = require("core.scene")

local currentDungeonId = nil
local selectedIndex = 1

-- 退出先を選択してワールドマップへ戻る。
local function returnToWorldMap()
    local success, exitOption = transition.takeExit(selectedIndex)

    if not success then
        return false
    end

    -- 選択した座標をワールドマップへ渡す。
    success = scene.change(
        exitOption.sceneId,
        exitOption.position
    )

    -- シーン切り替えに成功した場合だけ遷移情報を消す。
    if success then
        transition.clear()
        return true
    end

    return false
end

-- シーン開始時の処理。
function M.load(targetId)
    currentDungeonId = targetId
    selectedIndex = 1
end

-- シーン更新処理。
function M.update(dt)
end

-- キー入力。
function M.keypressed(key)
    local options = transition.getExitOptions()
    local optionCount = #options

    if optionCount == 0 then
        return false
    end

    -- 選択肢を上へ移動。
    if key == "up" or key == "w" then
        selectedIndex = selectedIndex - 1

        if selectedIndex < 1 then
            selectedIndex = optionCount
        end

        return true
    end

    -- 選択肢を下へ移動。
    if key == "down" or key == "s" then
        selectedIndex = selectedIndex + 1

        if selectedIndex > optionCount then
            selectedIndex = 1
        end

        return true
    end

    -- 選択した座標へ戻る。
    if key == "return"
        or key == "kpenter"
        or key == "space" then
        return returnToWorldMap()
    end

    return false
end

-- 仮シーンの描画。
function M.draw()
    love.graphics.setColor(1, 1, 1)

    love.graphics.print("ラストダンジョン（仮）", 20, 20)
    love.graphics.print(
        "施設ID: " .. tostring(currentDungeonId),
        20,
        50
    )

    love.graphics.print("退出先を選択してください", 20, 100)

    local options = transition.getExitOptions()

    local labels = {
        "北西",
        "北東",
        "南西",
        "南東"
    }

    for i, option in ipairs(options) do
        local marker = " "

        if i == selectedIndex then
            marker = ">"
        end

        local label = labels[i] or "候補"

        local position = option.position

        local line = string.format(
            "%s %s  (%d, %d)",
            marker,
            label,
            position.x,
            position.y
        )

        love.graphics.print(
            line,
            30,
            140 + (i - 1) * 28
        )
    end

    love.graphics.print(
        "上下キー: 選択  Enter: 決定",
        20,
        280
    )

    love.graphics.setColor(1, 1, 1)
end

return M
