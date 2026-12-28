
-- ui/menu.lua
-- 共通メニューの表示、選択、項目登録を担当する。
-- ゲーム処理やシーン切り替え処理は行わない。

local timeUi = require("ui.time")
local state = require("core.state")

local M = {}

-- 全メニュー項目の登録。
-- 配列の順番が基本表示順になる。
-- 各項目のIDと表示名はここだけで管理する。
local registeredItems = {
    {
        id = "return_town",
        label = "拠点へ戻る"
    },
    {
        id = "return_world",
        label = "ワールドマップへ戻る"
    },
    {
        id = "touch_settings",
        label = "タッチ操作設定"
    },
    {
        id = "battle_settings",
        label = "バトル設定"
    }
}

-- 各シーンで表示する項目のID。
local visibleItemIdsByScene = {
    world = {
        touch_settings = true,
        battle_settings = true
    },

    dungeon = {
        return_town = true,
        return_world = true,
        touch_settings = true,
        battle_settings = true
    },

    final_dungeon = {
        return_world = true,
        touch_settings = true,
        battle_settings = true
    },

    town = {
        return_world = true,
        touch_settings = true,
        battle_settings = true
    }
}

-- タッチ操作設定の項目。
-- 設定値そのものは core/state.lua で管理する。
local touchSettingItems = {
    {
        id = "holdMovement",
        label = "長押し移動"
    },
    {
        id = "showButtons",
        label = "タッチボタン表示"
    },
    {
        id = "back",
        label = "戻る"
    }
}

-- バトル設定の項目。
-- 設定値そのものは core/state.lua で管理する。
local battleSettingItems = {
    {
        id = "battleSpeedLevel",
        label = "戦闘速度"
    },
    {
        id = "hpAutoSlowdownThreshold",
        label = "HP自動減速基準"
    },
    {
        id = "back",
        label = "戻る"
    }
}

-- 戦闘速度ごとの表示名。
local battleSpeedLabels = {
    [1] = "最低（0.5秒）",
    [2] = "速い（0.25秒）",
    [3] = "さらに速い（約0.167秒）",
    [4] = "最高（0.125秒）"
}

local menuOpen = false
local currentSceneId = nil
local selectedIndex = 1
local selectedId = nil

-- 現在表示しているメニュー画面。
-- main: 通常メニュー
-- touch_settings: タッチ操作設定
-- battle_settings: バトル設定
local currentPage = "main"

-- 指定シーンで表示する項目を取得する。
function M.getItems(sceneId)
    local visibleIds = visibleItemIdsByScene[sceneId]

    if not visibleIds then
        return {}
    end

    local items = {}

    for _, item in ipairs(registeredItems) do
        if visibleIds[item.id] then
            table.insert(items, item)
        end
    end

    return items
end

-- 現在の画面に表示する項目を取得する。
local function getCurrentItems()
    if currentPage == "touch_settings" then
        return touchSettingItems
    end

    if currentPage == "battle_settings" then
        return battleSettingItems
    end

    return M.getItems(currentSceneId)
end

-- メニューが開いているか取得する。
function M.isOpen()
    return menuOpen
end

-- メニューを開く。
function M.open(sceneId)
    if type(sceneId) ~= "string" then
        return false
    end

    if not visibleItemIdsByScene[sceneId] then
        return false
    end

    currentSceneId = sceneId
    currentPage = "main"
    selectedIndex = 1
    selectedId = nil
    menuOpen = true

    return true
end

-- メニューを閉じる。
function M.close()
    menuOpen = false
    currentPage = "main"
    selectedIndex = 1
end

-- メニューを開閉する。
function M.toggle(sceneId)
    if menuOpen then
        M.close()
        return false
    end

    return M.open(sceneId)
end

-- 選択結果を取得する。
-- 取得後は結果を消去し、重複処理を防ぐ。
function M.takeSelection()
    local result = selectedId
    selectedId = nil

    return result
end

-- 通常メニューへ戻る。
local function returnToMainMenu()
    currentPage = "main"
    selectedIndex = 1
end

-- タッチ操作設定を決定する。
local function selectTouchSetting(item)
    if item.id == "back" then
        returnToMainMenu()
        return
    end

    local value = state.getTouchSetting(item.id)

    if type(value) == "boolean" then
        local changed = state.setTouchSetting(item.id, not value)

        if changed
            and item.id == "holdMovement"
            and value == true then

            local notice = require("ui.input_notice")
            notice.showMessage("連続移動を無効にしました。")
        end
    end
end

-- バトル設定の値を左右キーで変更する。
local function changeBattleSetting(item, direction)
    if item.id == "battleSpeedLevel" then
        local value = state.getBattleSetting(item.id)

        if type(value) ~= "number" then
            return
        end

        value = value + direction

        if value < 1 then
            value = 4
        elseif value > 4 then
            value = 1
        end

        state.setBattleSetting(item.id, value)

    elseif item.id == "hpAutoSlowdownThreshold" then
        local value = state.getBattleSetting(item.id)

        if type(value) ~= "number" then
            return
        end

        value = value + (direction * 5)

        if value < 5 then
            value = 45
        elseif value > 45 then
            value = 5
        end

        state.setBattleSetting(item.id, value)
    end
end

-- メニューのキー入力を処理する。
-- メニューが開いている場合は true を返す。
function M.keypressed(key)
    if not menuOpen then
        return false
    end

    -- Mキーではメニュー全体を閉じる。
    if key == "m" then
        M.close()
        return true
    end

    -- Escapeでは設定画面から戻る。
    -- 通常メニューの場合は閉じる。
    if key == "escape" then
        if currentPage == "touch_settings"
            or currentPage == "battle_settings" then
            returnToMainMenu()
        else
            M.close()
        end

        return true
    end

    local items = getCurrentItems()
    local itemCount = #items

    -- 項目がない場合も、メニュー操作を優先する。
    if itemCount == 0 then
        return true
    end

    -- 上へ移動する。
    if key == "up" or key == "w" then
        selectedIndex = selectedIndex - 1

        if selectedIndex < 1 then
            selectedIndex = itemCount
        end

        return true
    end

    -- 下へ移動する。
    if key == "down" or key == "s" then
        selectedIndex = selectedIndex + 1

        if selectedIndex > itemCount then
            selectedIndex = 1
        end

        return true
    end

    -- バトル設定画面では左右キーで値を変更する。
    if currentPage == "battle_settings" then
        if key == "left" or key == "a" then
            local item = items[selectedIndex]

            if item and item.id ~= "back" then
                changeBattleSetting(item, -1)
            end

            return true
        end

        if key == "right" or key == "d" then
            local item = items[selectedIndex]

            if item and item.id ~= "back" then
                changeBattleSetting(item, 1)
            end

            return true
        end
    end

    -- 選択を決定する。
    if key == "return"
        or key == "kpenter"
        or key == "space" then

        local item = items[selectedIndex]

        if not item then
            return true
        end

        -- タッチ操作設定画面。
        if currentPage == "touch_settings" then
            selectTouchSetting(item)
            return true
        end

        -- バトル設定画面。
        if currentPage == "battle_settings" then
            if item.id == "back" then
                returnToMainMenu()
            end

            return true
        end

        -- 通常メニューからタッチ操作設定画面へ移動。
        if item.id == "touch_settings" then
            currentPage = "touch_settings"
            selectedIndex = 1
            return true
        end

        -- 通常メニューからバトル設定画面へ移動。
        if item.id == "battle_settings" then
            currentPage = "battle_settings"
            selectedIndex = 1
            return true
        end

        -- 既存のシーン固有項目。
        selectedId = item.id
        M.close()

        return true
    end

    return true
end

-- メニュー項目の表示名を取得する。
local function getItemLabel(item)
    if currentPage == "main" then
        return item.label
    end

    if item.id == "back" then
        return item.label
    end

    if currentPage == "touch_settings" then
        local value = state.getTouchSetting(item.id)
        local settingText = "OFF"

        if value == true then
            settingText = "ON"
        end

        return item.label .. "：" .. settingText
    end

    if currentPage == "battle_settings" then
        if item.id == "battleSpeedLevel" then
            local value = state.getBattleSetting(item.id)
            local settingText = battleSpeedLabels[value] or "不明"

            return item.label .. "：< " .. settingText .. " >"
        end

        if item.id == "hpAutoSlowdownThreshold" then
            local value = state.getBattleSetting(item.id)

            return item.label .. "：< " .. tostring(value) .. "% >"
        end
    end

    return item.label
end

-- メニューを描画する。
-- totalSecondsには共通時間の秒数を渡す。
function M.draw(totalSeconds)
    if not menuOpen then
        return
    end

    local items = getCurrentItems()

    local screenWidth, screenHeight =
        love.graphics.getDimensions()

    local width = 360
    local height = 300

    local x = (screenWidth - width) / 2
    local y = (screenHeight - height) / 2

    -- 背景
    love.graphics.setColor(0, 0, 0, 0.88)
    love.graphics.rectangle("fill", x, y, width, height)

    -- 枠
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.rectangle("line", x, y, width, height)

    -- タイトル
    if currentPage == "touch_settings" then
        love.graphics.print(
            "タッチ操作設定",
            x + 16,
            y + 14
        )
    elseif currentPage == "battle_settings" then
        love.graphics.print(
            "バトル設定",
            x + 16,
            y + 14
        )
    else
        love.graphics.print(
            "メニュー",
            x + 16,
            y + 14
        )
    end

    -- 通常メニューのフル時間表示
    if currentPage == "main"
        and type(totalSeconds) == "number" then

        local dateTime =
            timeUi.formatDateTimeWithYear(totalSeconds)

        love.graphics.print(dateTime, x + 16, y + 42)
    end

    -- 設定画面の操作説明
    if currentPage == "battle_settings" then
        love.graphics.print(
            "左右キー：設定変更",
            x + 16,
            y + 48
        )
    end

    -- メニュー項目
    local itemY = y + 82

    if #items == 0 then
        love.graphics.print(
            "現在利用できる項目はありません",
            x + 16,
            itemY
        )
    else
        for i, item in ipairs(items) do
            local prefix = "  "

            if i == selectedIndex then
                prefix = "> "
            end

            love.graphics.print(
                prefix .. getItemLabel(item),
                x + 16,
                itemY
            )

            itemY = itemY + 24
        end
    end

    love.graphics.setColor(1, 1, 1, 1)
end

return M
