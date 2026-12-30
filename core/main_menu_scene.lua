
-- core/main_menu_scene.lua
-- メイン画面の操作と選択結果を管理する。
-- 描画は ui.main_menu に任せる。

local M = {}

local scene = require("core.scene")
local game = require("core.game")
local mainMenuUi = require("ui.main_menu")

-- 選択中の項目
local selectedIndex = 1

-- 画面下部の通知
local message = nil

-- メニュー項目数
local ITEM_COUNT = 3

-- シーン開始時の処理
function M.load()
    selectedIndex = 1
    message = nil
end

-- メニュー項目を選択する
local function selectItem()
    if selectedIndex == 1 then
        -- ニューゲーム
        local success = game.newGame()

        if not success then
            message = "ニューゲームの開始に失敗しました。"
            return true
        end

        -- ワールドマップへ移動する
        return scene.change("world")

    elseif selectedIndex == 2 then
        -- ロード機能は未実装
        message = "ロード機能はまだ実装されていません。"
        return true

    elseif selectedIndex == 3 then
        -- ゲームを終了する
        love.event.quit()
        return true
    end

    return false
end

-- キー入力
function M.keypressed(key)
    if key == "up" or key == "w" then
        selectedIndex = selectedIndex - 1

        if selectedIndex < 1 then
            selectedIndex = ITEM_COUNT
        end

        message = nil
        return true

    elseif key == "down" or key == "s" then
        selectedIndex = selectedIndex + 1

        if selectedIndex > ITEM_COUNT then
            selectedIndex = 1
        end

        message = nil
        return true

    elseif key == "return"
        or key == "kpenter"
        or key == "space" then

        return selectItem()
    end

    return false
end

-- メイン画面の描画
function M.draw()
    mainMenuUi.draw(selectedIndex, message)
end

return M
