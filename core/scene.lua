
-- core/scene.lua
-- 現在のシーンを管理し、更新・入力・描画を受け渡す。

local M = {}

-- 現在のシーン
local currentScene = nil

-- 現在のシーンを設定する。
-- sceneにはload/update/keypressed/drawを持つモジュールを指定する。
function M.setCurrent(scene)
    if type(scene) ~= "table" then
        return false, "invalid_scene"
    end

    currentScene = scene
    return true
end

-- 現在のシーンを取得する。
function M.getCurrent()
    return currentScene
end

-- 現在のシーンを初期化する。
function M.load(...)
    if currentScene and type(currentScene.load) == "function" then
        return currentScene.load(...)
    end
end

-- 現在のシーンを更新する。
function M.update(dt)
    if currentScene and type(currentScene.update) == "function" then
        return currentScene.update(dt)
    end
end

-- 現在のシーンにキー入力を渡す。
function M.keypressed(key)
    if currentScene and type(currentScene.keypressed) == "function" then
        return currentScene.keypressed(key)
    end
end

-- 現在のシーンを描画する。
function M.draw()
    if currentScene and type(currentScene.draw) == "function" then
        return currentScene.draw()
    end
end

return M
