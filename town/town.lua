
-- town/town.lua
-- 拠点シーン全体の進行、施設遷移、町イベントを管理する責務。

local timeUi = require("ui.time")
local state = require("core.state")
local scene = require("core.scene")
local transition = require("core.transition")
local world = require("field.world")
local menu = require("ui.menu")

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
    -- 町に入ったときは共通メニューを閉じる。
    menu.close()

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

-- 町からワールドマップへ戻る。
local function leaveTown()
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

-- 共通メニューから呼び出す、ワールドマップへの帰還処理。
function M.leaveTown()
    return leaveTown()
end

-- 拠点シーンのキー入力処理。
function M.keypressed(key)
    -- メニューが開いている場合は、メニュー操作を優先する。
    if menu.isOpen() then
        menu.keypressed(key)

        -- メニューで選択された項目を取得する。
        local selectedId = menu.takeSelection()

        -- ワールドマップへ戻る。
        if selectedId == "return_world" then
            return leaveTown()
        end

        -- メニュー表示中は町の通常操作を行わない。
        return true
    end

    -- Mキーまたはタッチ操作のMENUボタンで開く。
    if key == "m" then
        menu.toggle("town")
        return true
    end

    -- 従来どおりEscapeキーでも町から退出できる。
    if key == "escape" then
        return leaveTown()
    end

    return false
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

    -- 共通メニューを描画する。
    menu.draw(state.worldTime.totalSeconds)
end

return M
