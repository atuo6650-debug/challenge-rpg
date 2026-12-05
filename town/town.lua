
-- town/town.lua
-- 拠点シーン全体の進行、施設遷移、町イベントを管理する責務。

local timeUi = require("ui.time")
local state = require("core.state")
local scene = require("core.scene")
local transition = require("core.transition")

local M = {}

local currentDistrict = "grass"
local playerUnit = nil
local message = "町に到着した"

-- 拠点へ到着したときの情報を設定する。
-- scene.change("town", district, unit, reason) から呼び出される。
function M.load(district, unit, reason)
    M.returnToTown(district, unit, reason)
end

-- 拠点への帰還情報を設定する。
-- HP回復と帰還メッセージを維持する。
-- 敗北時の旧処理からも利用できるよう、当面残す。
function M.returnToTown(district, unit, reason)
    currentDistrict = district or currentDistrict
    playerUnit = unit or playerUnit

    if playerUnit then
        playerUnit.hp = playerUnit.maxhp
    end

    if reason == "defeat" then
        message = "敗北したため、同地区の町へ戻った"
    else
        message = "同地区の町へ戻った"
    end
end

-- 拠点シーンの更新処理。
function M.update(dt)
    -- 現時点では時間経過による処理はない。
end

-- 拠点シーンのキー入力処理。
function M.keypressed(key)
    -- Escapeキーでワールドマップへ戻る。
    if key == "escape" then
        local success = scene.change("world")

        -- シーン切り替えに成功した場合だけ進入情報を解除する。
        if success then
            transition.clear()
        end

        return success
    end
end

function M.currentDistrict()
    return currentDistrict
end

-- 拠点画面を描画する。
function M.draw()
    local dateTime = timeUi.formatDateTime(state.worldTime.totalSeconds)

    love.graphics.setColor(1, 1, 1)
    love.graphics.print("Town - " .. currentDistrict, 40, 40)
    love.graphics.print(dateTime, 40, 64)
    love.graphics.print(message, 40, 88)
    love.graphics.print("Escape: ワールドマップへ戻る", 40, 112)
end

return M
