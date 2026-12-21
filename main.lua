
-- main.lua
-- LÖVE2D のエントリーポイント。
-- 入力イベントは core.input に集約する。
-- 更新・描画は現在のシーンへ受け渡す。

local scene = require("core.scene")
local input = require("core.input")
local touchControls = require("ui.touch_controls")

local world = require("field.world")
local dungeon = require("dungeon.base")
local finalDungeon = require("dungeon.dungeon_final")
local town = require("town.town")

function love.load()
    assert(scene.register("world", world))
    assert(scene.register("dungeon", dungeon))
    assert(scene.register("final_dungeon", finalDungeon))
    assert(scene.register("town", town))

    assert(scene.change("world"))
end

function love.update(dt)
    scene.update(dt)
end

-- キーボード入力開始
function love.keypressed(key, scancode, isrepeat)
    input.keypressed(key, isrepeat)
end

-- キーボード入力終了
function love.keyreleased(key, scancode)
    input.keyreleased(key)
end

-- タッチ入力開始
function love.touchpressed(id, x, y, dx, dy, pressure)
    -- 既存の7ボタンを判定する。
    local key = touchControls.getKeyAt(x, y)

    -- 共通入力管理へタッチ開始を渡す。
    local accepted = input.touchpressed(id, key)

    -- 優先方式などの理由で受け付けられなかった入力は処理しない。
    if not accepted then
        return
    end

    if key then
        -- ボタン操作とダブルタップ判定を混同しない。
        touchControls.resetDoubleTap()
        return
    end

    -- ボタン範囲外のタッチをダブルタップ判定する。
    if touchControls.isDoubleTapAt(x, y) then
        -- 通常ダンジョンでのみメニューを開閉する。
        if scene.getCurrentId() == "dungeon" then
            input.touchKeypressed(id, "m")
        end
    end
end

-- タッチ入力終了
function love.touchreleased(id, x, y, dx, dy, pressure)
    input.touchreleased(id)
end

function love.draw()
    -- 現在のシーンを描画
    scene.draw()

    -- タッチボタンを重ねて描画
    touchControls.draw()
end
