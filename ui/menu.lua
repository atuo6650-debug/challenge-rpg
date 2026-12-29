
-- ui/menu.lua
-- 共通メニューの表示と入力を担当する。
-- メニュー項目の定義は data/menu_items.lua、
-- シーンごとの構成は data/scene_menus.lua で管理する。
-- 設定変更は core/menu_actions.lua に委任する。

local timeUi = require("ui.time")
local state = require("core.state")
local menuData = require("data.menu_items")
local sceneMenus = require("data.scene_menus")
local menuActions = require("core.menu_actions")
local inputNotice = require("ui.input_notice")

local M = {}

local menuOpen = false
local currentSceneId = nil
local selectedIndex = 1

-- 現在表示しているメニュー画面。
-- main: 通常メニュー
-- touch_settings: タッチ操作設定
-- battle_settings: バトル設定
local currentPage = "main"

-- 指定シーンで表示する項目を取得する。
function M.getItems(sceneId)
    local itemIds = sceneMenus.scenes[sceneId]

    if not itemIds then
        return {}
    end

    local items = {}

    for _, itemId in ipairs(itemIds) do
        local item = menuData.items[itemId]

        if item then
            table.insert(items, item)
        end
    end

    return items
end

-- 現在の画面に表示する項目を取得する。
local function getCurrentItems()
    if currentPage == "main" then
        return M.getItems(currentSceneId)
    end

    local page = menuData.pages[currentPage]

    if not page then
        return {}
    end

    local items = {}

    for _, itemId in ipairs(page.itemIds) do
        local item = menuData.items[itemId]

        if item then
            table.insert(items, item)
        end
    end

    return items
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

    if not sceneMenus.scenes[sceneId] then
        return false
    end

    currentSceneId = sceneId
    currentPage = "main"
    selectedIndex = 1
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

-- 通常メニューへ戻る。
local function returnToMainMenu()
    currentPage = "main"
    selectedIndex = 1
end

-- メニューアクションを実行する。
-- 設定画面の切り替え指示を受け取って反映する。
local function executeItem(item, direction)
    if not item then
        return false
    end

    local success, result = menuActions.execute(
        item.id,
        {
            sceneId = currentSceneId
        },
        direction
    )

    if not success then
        return false
    end

    if type(result) == "table" then
        if result.type == "open_page" then
            if menuData.pages[result.page] then
                currentPage = result.page
                selectedIndex = 1
            end

        elseif result.type == "back_to_main" then
            returnToMainMenu()

        elseif result.type == "show_notice" then
            inputNotice.showMessage(result.message)
        end
    end

    return true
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
        if currentPage ~= "main" then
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

            if item and item.action == "adjust_battle_setting" then
                executeItem(item, -1)
            end

            return true
        end

        if key == "right" or key == "d" then
            local item = items[selectedIndex]

            if item and item.action == "adjust_battle_setting" then
                executeItem(item, 1)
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

        -- 設定画面では共通アクション処理へ渡す。
        if currentPage ~= "main" then
            local success = executeItem(item)

            -- メイン画面への移動が成功した場合は閉じる。
            if success and item.action == "return_main_menu" then
                M.close()
            end

            return true
        end

        -- 通常メニューの設定画面を開く。
        if item.action == "open_page" then
            executeItem(item)
            return true
        end

        -- シーン固有項目も共通アクション処理で実行する。
        -- 実行に失敗した場合はメニューを開いたままにする。
        local success = executeItem(item)

        if success then
            M.close()
        end

        return true
    end

    return true
end

-- メニュー項目の表示名を取得する。
local function getItemLabel(item)
    if currentPage == "main" then
        return item.label
    end

    if item.action == "back_to_main" then
        return item.label
    end

    if item.action == "toggle_touch_setting" then
        local value = state.getTouchSetting(item.settingKey)
        local settingText = "OFF"

        if value == true then
            settingText = "ON"
        end

        return item.label .. "：" .. settingText
    end

    if item.action == "adjust_battle_setting" then
        local value = state.getBattleSetting(item.settingKey)

        if item.settingKey == "battleSpeedLevel" then
            local settingText =
                menuData.battleSpeedLabels[value] or "不明"

            return item.label .. "：< " .. settingText .. " >"
        end

        if item.settingKey == "hpAutoSlowdownThreshold" then
            return item.label .. "：< "
                .. tostring(value) .. "% >"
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

    -- タイトルと現在のページ情報
    local page = nil

    if currentPage ~= "main" then
        page = menuData.pages[currentPage]
    end

    love.graphics.print(
        page and page.title or "メニュー",
        x + 16,
        y + 14
    )

    -- ページの説明文
    if page and type(page.description) == "string" then
        love.graphics.printf(
            page.description,
            x + 16,
            y + 48,
            width - 32,
            "left"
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
