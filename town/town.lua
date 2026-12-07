
-- town/town.lua
-- 拠点シーン全体の進行、施設遷移、町イベントを管理する責務。

local timeUi = require("ui.time")
local state = require("core.state")
local scene = require("core.scene")
local transition = require("core.transition")
local world = require("field.world")

local M = {}

local currentDistrict = "grass"
local playerUnit = nil
local message = "町に到着した"

-- 地区名から対応する拠点の座標を取得する。
local function getBasePosition(district)
    for _, base in ipairs(world.bases) do
        if base.district == district then
            return {
                x = base.x,
                y = base.y
            }
        end
    end

    return nil
end

-- 拠点へ到着したときの情報を設定する。
-- scene.change("town", district, unit, reason) から呼び出される。
function M.load(district, unit, reason)
    M.returnToTown(district, unit, reason)
end

-- 拠点への帰還情報を設定する。
-- HP回復と帰還メッセージを維持する。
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
    if key == "escape" then
        local hasTransition = transition.isActive()
        local exitOption = nil

        -- 共通退出情報がある場合は取得する。
        if hasTransition then
            local success, option = transition.takeExit()

            if not success then
                return false
            end

            exitOption = option
        end

        -- 地区に対応する拠点タイルを取得する。
        local basePosition = getBasePosition(currentDistrict)

        -- 退出先シーンを決定する。
        local destinationScene = "world"

        if exitOption then
            destinationScene = exitOption.sceneId
        end

        -- 地区が特定できる場合は拠点タイルを優先する。
        -- 特定できない場合は保存済みの退出先を維持する。
        local destinationPosition = basePosition

        if not destinationPosition and exitOption then
            destinationPosition = exitOption.position
        end

        -- ワールドマップへ切り替える。
        local success = scene.change(
            destinationScene,
            destinationPosition
        )

        -- 切り替えに成功した場合だけ共通退出情報を解除する。
        if success and hasTransition then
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
