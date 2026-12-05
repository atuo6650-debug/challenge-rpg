
-- main.lua
-- LÖVE2D のエントリーポイント。
-- 現在のシーンへ更新・入力・描画を受け渡す。

local scene = require("core.scene")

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

function love.keypressed(key)
    scene.keypressed(key)
end

function love.draw()
    scene.draw()
end
