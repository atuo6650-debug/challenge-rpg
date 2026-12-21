
-- core/scene.lua
-- シーンの登録・切り替え・更新・入力・描画を管理する。

local M = {}

-- 登録されたシーン
local scenes = {}

-- 現在のシーン
local currentScene = nil
local currentSceneId = nil

-- シーン切り替え時の通知先
local transitionCallbacks = {}

-- シーン切り替えを通知する。
-- 同じシーンへの設定では通知しない。
local function notifyTransitionIfChanged(scene, sceneId)
    if currentScene == scene then
        return
    end

    for _, callback in ipairs(transitionCallbacks) do
        callback(currentScene, scene, sceneId)
    end
end

-- シーン切り替え時の通知先を登録する。
function M.registerTransitionCallback(callback)
    if type(callback) ~= "function" then
        return false, "invalid_callback"
    end

    -- 同じ通知先の重複登録を防ぐ。
    for _, registeredCallback in ipairs(transitionCallbacks) do
        if registeredCallback == callback then
            return true
        end
    end

    table.insert(transitionCallbacks, callback)
    return true
end

-- シーンをIDで登録する。
function M.register(id, scene)
    if type(id) ~= "string" or id == "" then
        return false, "invalid_scene_id"
    end

    if type(scene) ~= "table" then
        return false, "invalid_scene"
    end

    scenes[id] = scene
    return true
end

-- 登録されたシーンを取得する。
function M.get(id)
    return scenes[id]
end

-- 現在のシーンをIDで切り替える。
function M.change(id, ...)
    local scene = scenes[id]

    if not scene then
        return false, "scene_not_found"
    end

    -- 切り替え先の初期化を先に実行する。
    if type(scene.load) == "function" then
        scene.load(...)
    end

    -- 実際に切り替わる場合だけ通知する。
    notifyTransitionIfChanged(scene, id)

    -- 初期化と通知が正常に終了してから現在のシーンを変更する。
    currentScene = scene
    currentSceneId = id

    return true
end

-- 現在のシーンを直接設定する。
-- 既存コードとの互換性を維持する。
function M.setCurrent(scene)
    if type(scene) ~= "table" then
        return false, "invalid_scene"
    end

    -- 実際に切り替わる場合だけ通知する。
    notifyTransitionIfChanged(scene, nil)

    currentScene = scene
    currentSceneId = nil

    return true
end

-- 現在のシーンを取得する。
function M.getCurrent()
    return currentScene
end

-- 現在のシーンIDを取得する。
function M.getCurrentId()
    return currentSceneId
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

-- 現在のシーンにキー押下を渡す。
function M.keypressed(key)
    if currentScene and type(currentScene.keypressed) == "function" then
        return currentScene.keypressed(key)
    end
end

-- 現在のシーンにキー解放を渡す。
function M.keyreleased(key)
    if currentScene and type(currentScene.keyreleased) == "function" then
        return currentScene.keyreleased(key)
    end
end

-- 現在のシーンを描画する。
function M.draw()
    if currentScene and type(currentScene.draw) == "function" then
        return currentScene.draw()
    end
end

return M
