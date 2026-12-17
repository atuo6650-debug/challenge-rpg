
-- main.lua
-- LÖVE2D のエントリーポイント。
-- 現在のシーンへ更新・入力・描画を受け渡す。

local scene = require("core.scene")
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

-- キーボード入力
function love.keypressed(key)
    scene.keypressed(key)
end


-- タッチ入力
function love.touchpressed(id, x, y, dx, dy, pressure)
    -- 既存の7ボタンを先に判定する。
    local key = touchControls.getKeyAt(x, y)

    if key then
        -- ボタン操作とダブルタップ判定を混同しない。
        touchControls.resetDoubleTap()

        -- 既存のキー入力経路へ渡す。
        scene.keypressed(key)
        return
    end

    -- ボタン範囲外のタッチをダブルタップ判定する。
    if touchControls.isDoubleTapAt(x, y) then

        -- 通常ダンジョンでのみメニューを開閉する。
        if scene.getCurrentId() == "dungeon" then
            scene.keypressed("m")
        end
    end
end


function love.draw()
    -- 現在のシーンを描画
    scene.draw()

    -- タッチボタンを重ねて描画
    touchControls.draw()
end
