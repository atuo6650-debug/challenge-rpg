-- ui/input_notice.lua
-- 入力方式の切り替えや操作設定の通知を表示する。
-- 入力判定やシーン管理は行わない。

local M = {}

-- 通知の表示時間（秒）
local NOTICE_DURATION = 2

-- 現在の通知
local currentMessage = nil
local remainingTime = 0

-- 任意のメッセージを表示する。
function M.showMessage(message)
    if type(message) ~= "string" or message == "" then
        return false
    end

    currentMessage = message
    remainingTime = NOTICE_DURATION
    return true
end

-- 入力方式が切り替わったときに通知を表示する。
function M.show(mode)
    if mode == "keyboard" then
        return M.showMessage("キー操作が優先されます")
    elseif mode == "touch" then
        return M.showMessage("タッチ操作が優先されます")
    end

    return false
end

-- 通知の表示時間を更新する。
-- dt はUI用の経過時間であり、ゲーム内時間には影響しない。
function M.update(dt)
    if not currentMessage then
        return
    end

    if type(dt) ~= "number" or dt < 0 then
        return
    end

    remainingTime = remainingTime - dt

    if remainingTime <= 0 then
        M.clear()
    end
end

-- 通知を消去する。
-- シーン切り替え時にも呼び出す。
function M.clear()
    currentMessage = nil
    remainingTime = 0
end

-- 通知を描画する。
function M.draw()
    if not currentMessage then
        return
    end

    local font = love.graphics.getFont()
    local screenWidth = love.graphics.getWidth()

    local paddingX = 16
    local paddingY = 10
    local marginX = 12

    -- 画面の左右に余白を残す。
    local maxBoxWidth = screenWidth - marginX * 2
    local maxTextWidth = maxBoxWidth - paddingX * 2

    if maxTextWidth <= 0 then
        return
    end

    -- 短い通知は従来どおり文字幅に合わせる。
    local textWidth = math.min(
        font:getWidth(currentMessage),
        maxTextWidth
    )

    -- 長い通知は折り返した行数を取得する。
    local _, lines = font:getWrap(
        currentMessage,
        textWidth
    )

    local textHeight = font:getHeight()
        * font:getLineHeight()
        * #lines

    local boxWidth = textWidth + paddingX * 2
    local boxHeight = textHeight + paddingY * 2

    local x = (screenWidth - boxWidth) / 2
    local y = 12

    -- 背景
    love.graphics.setColor(0, 0, 0, 0.78)
    love.graphics.rectangle(
        "fill",
        x,
        y,
        boxWidth,
        boxHeight
    )

    -- 枠
    love.graphics.setColor(1, 1, 1, 0.9)
    love.graphics.rectangle(
        "line",
        x,
        y,
        boxWidth,
        boxHeight
    )

    -- 通知文字
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.printf(
        currentMessage,
        x + paddingX,
        y + paddingY,
        textWidth,
        "center"
    )

    -- 描画色を初期状態に戻す。
    love.graphics.setColor(1, 1, 1, 1)
end

return M