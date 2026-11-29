
-- main.lua
-- LÖVE2D のエントリーポイント。
-- 現在のシーンへ更新・入力・描画を受け渡す。

local scene = require("core.scene")
local dungeon = require("dungeon.base")

function love.load()
    assert(scene.setCurrent(dungeon))
    scene.load()
end

function love.update(dt)
    scene.update(dt)
end

function love.keypressed(key)
    scene.keypressed(key)
end

function love.draw()
    scene.draw()
end
