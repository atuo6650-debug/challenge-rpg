-- ui/main_menu.lua
-- メイン画面の表示だけを担当する。
-- 選択処理やシーン切り替えは行わない。

local M = {}

-- メイン画面の項目
local items = {
    "ニューゲーム",
    "ロード",
    "終了"
}

-- メイン画面を描画する。
-- selectedIndex: 選択中の項目番号
-- message: 画面下部に表示する通知
function M.draw(selectedIndex, message)
    local screenWidth, screenHeight =
        love.graphics.getDimensions()

    local centerX = screenWidth / 2
    local centerY = screenHeight / 2

    love.graphics.setColor(1, 1, 1, 1)

    -- タイトル
    local title = "Challenge RPG"
    local titleWidth =
        love.graphics.getFont():getWidth(title)

    love.graphics.print(
        title,
        centerX - titleWidth / 2,
        centerY - 100
    )

    -- メニュー項目
    for i, label in ipairs(items) do
        local prefix = "  "

        if i == selectedIndex then
            prefix = "> "
        end

        local text = prefix .. label
        local textWidth =
            love.graphics.getFont():getWidth(text)

        love.graphics.print(
            text,
            centerX - textWidth / 2,
            centerY - 20 + (i - 1) * 32
        )
    end

    -- 通知メッセージ
    if type(message) == "string" and message ~= "" then
        local messageWidth =
            love.graphics.getFont():getWidth(message)

        love.graphics.print(
            message,
            centerX - messageWidth / 2,
            centerY + 110
        )
    end

    love.graphics.setColor(1, 1, 1, 1)
end

return M