-- ui/menu.lua
-- 共通メニューの表示、選択、シーン別項目管理を担当する。
-- ゲーム処理やシーン切り替え処理は行わない。

local timeUi = require("ui.time")

local M = {}

-- シーンごとのメニュー項目
-- 項目はIDと表示名だけを持ち、実行処理は持たない。
local itemsByScene = {
    world = {
        -- ワールドマップ用の項目は、必要な機能が決まった段階で追加する。
    },

    dungeon = {
        {
            id = "return_town",
            label = "拠点へ戻る"
        },
        {
            id = "return_world",
            label = "ワールドマップへ戻る"
        }
    },

    town = {
        {
            id = "return_world",
            label = "ワールドマップへ戻る"
        }
    }
}

local menuOpen = false
local currentSceneId = nil
local selectedIndex = 1

-- シーン別の項目一覧を取得する。
function M.getItems(sceneId)
    return itemsByScene[sceneId] or {}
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

    currentSceneId = sceneId
    selectedIndex = 1
    menuOpen = true

    return true
end

-- メニューを閉じる。
function M.close()
    menuOpen = false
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
    local selectedId = M.selectedId
    M.selectedId = nil

    return selectedId
end

-- メニューのキー入力を処理する。
-- メニューが開いている場合は true を返す。
function M.keypressed(key)
    if not menuOpen then
        return false
    end

    local items = M.getItems(currentSceneId)
    local itemCount = #items

    -- メニューを閉じる。
    if key == "escape" or key == "m" then
        M.close()
        return true
    end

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

    -- 選択を決定する。
    if key == "return"
        or key == "kpenter"
        or key == "space" then

        local item = items[selectedIndex]

        if item then
            M.selectedId = item.id
            M.close()
        end

        return true
    end

    return true
end

-- メニューを描画する。
-- totalSecondsには共通時間の秒数を渡す。
function M.draw(totalSeconds)
    if not menuOpen then
        return
    end

    local items = M.getItems(currentSceneId)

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
    love.graphics.print("メニュー", x + 16, y + 14)

    -- フル時間表示
    if type(totalSeconds) == "number" then
        local dateTime =
            timeUi.formatDateTimeWithYear(totalSeconds)

        love.graphics.print(dateTime, x + 16, y + 42)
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
                prefix .. item.label,
                x + 16,
                itemY
            )

            itemY = itemY + 24
        end
    end

    love.graphics.setColor(1, 1, 1, 1)
end

return M