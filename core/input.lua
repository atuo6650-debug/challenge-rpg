
-- core/input.lua
-- キーボードとタッチ操作の共通入力管理。
-- 入力方式の優先制御と押下・解放状態を管理する。
-- ゲーム内の操作内容は各シーンに任せる。

local M = {}

-- 現在の優先入力方式
-- "keyboard" / "touch" / nil
local inputMode = nil

-- キーボードの押下状態
local pressedKeys = {}

-- シーン切り替え時に解放待ちとなるキー
local blockedKeys = {}

-- タッチIDの押下状態
local pressedTouches = {}

-- シーン切り替え時に解放待ちとなるタッチID
local blockedTouches = {}

-- タッチIDと仮想キーの対応
local touchKeys = {}

-- 同じ仮想キーを押しているタッチ数
local touchKeyCounts = {}

-- 現在の優先方式が入力中か確認する。
local function hasActiveInput()
    if inputMode == "keyboard" then
        return next(pressedKeys) ~= nil
    end

    if inputMode == "touch" then
        return next(pressedTouches) ~= nil
    end

    return false
end

-- 現在のシーンにキー入力を渡す。
local function dispatchKeypressed(key)
    local scene = require("core.scene")
    scene.keypressed(key)
end

-- 現在のシーンにキー解放を渡す。
local function dispatchKeyreleased(key)
    local scene = require("core.scene")

    local current = scene.getCurrent()

    if current and type(current.keyreleased) == "function" then
        current.keyreleased(key)
    end
end


-- 入力方式を切り替える。
-- 戻り値: 切り替わった場合 true
local function selectInputMode(mode)
    if inputMode == mode then
        return false
    end

    -- 別方式の入力が継続中なら切り替えない。
    if hasActiveInput() then
        return false
    end

    -- 入力方式の切り替え時に論理的な押下状態をクリアする。
    pressedKeys = {}
    pressedTouches = {}
    touchKeys = {}
    touchKeyCounts = {}

    -- 入力方式を変更する。
    inputMode = mode

    return true
end


-- キーボード入力
function M.keypressed(key, isrepeat)
    if type(key) ~= "string" then
        return false, false
    end

    -- シーン切り替え前から押されていたキーは無視する。
    if blockedKeys[key] then
        return false, false
    end

    -- 同じキーの重複押下を防ぐ。
    if pressedKeys[key] then
        return false, false
    end

    local switched = selectInputMode("keyboard")

    -- 他方式が優先中なら受け付けない。
    if inputMode ~= "keyboard" then
        return false, false
    end

    pressedKeys[key] = true

    -- LÖVEのキーリピートイベントは重複処理しない。
    if not isrepeat then
        dispatchKeypressed(key)
    end

    return true, switched
end

-- キーボード解放
function M.keyreleased(key)
    if type(key) ~= "string" then
        return false
    end

    -- シーン切り替え前のキー解放を処理する。
    if blockedKeys[key] then
        blockedKeys[key] = nil
        return true
    end

    if not pressedKeys[key] then
        return false
    end

    pressedKeys[key] = nil
    dispatchKeyreleased(key)

    return true
end

-- タッチ入力開始
-- keyは仮想キー名。ボタン外ならnil。
function M.touchpressed(id, key)
    if id == nil then
        return false, false
    end

    -- シーン切り替え前から押されていた指は無視する。
    if blockedTouches[id] then
        return false, false
    end

    if pressedTouches[id] then
        return false, false
    end

    local switched = selectInputMode("touch")

    if inputMode ~= "touch" then
        return false, false
    end

    pressedTouches[id] = true

    if key then
        M.touchKeypressed(id, key)
    end

    return true, switched
end

-- タッチによる仮想キー押下
-- ダブルタップなどの追加操作にも使用できる。
function M.touchKeypressed(id, key)
    if inputMode ~= "touch"
        or not pressedTouches[id]
        or type(key) ~= "string" then
        return false
    end

    if touchKeys[id] then
        return false
    end

    touchKeys[id] = key

    local count = touchKeyCounts[key] or 0
    touchKeyCounts[key] = count + 1

    -- 最初の指が押したときだけキー入力を送る。
    if count == 0 then
        dispatchKeypressed(key)
    end

    return true
end

-- タッチ入力終了
function M.touchreleased(id)
    if id == nil then
        return false
    end

    if blockedTouches[id] then
        blockedTouches[id] = nil
        return true
    end

    if not pressedTouches[id] then
        return false
    end

    pressedTouches[id] = nil

    local key = touchKeys[id]

    if key then
        touchKeys[id] = nil

        local count = (touchKeyCounts[key] or 1) - 1

        if count <= 0 then
            touchKeyCounts[key] = nil
            dispatchKeyreleased(key)
        else
            touchKeyCounts[key] = count
        end
    end

    return true
end

-- シーン切り替え時の状態クリア。
-- 入力方式そのものは変更しない。
function M.clearStates()
    -- 物理的に押されたままの入力を解放待ちにする。
    for key in pairs(pressedKeys) do
        blockedKeys[key] = true
    end

    for id in pairs(pressedTouches) do
        blockedTouches[id] = true
    end

    -- 論理的な押下状態をクリアする。
    pressedKeys = {}
    pressedTouches = {}
    touchKeys = {}
    touchKeyCounts = {}

    -- inputModeは維持する。
end

-- 現在の入力方式を取得する。
function M.getInputMode()
    return inputMode
end

-- キーが押されているか確認する。
function M.isKeyDown(key)
    return pressedKeys[key] == true
end

-- タッチIDが押されているか確認する。
function M.isTouchDown(id)
    return pressedTouches[id] == true
end

return M
