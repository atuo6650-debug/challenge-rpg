-- main.lua
-- LÖVE2D のエントリーポイント。
-- 入力イベントは core.input に集約する。
-- 更新・描画は現在のシーンへ受け渡す。

local scene = require("core.scene")

local input = require("core.input")
local state = require("core.state")
local menu = require("ui.menu")
local menuActions = require("core.menu_actions")
local touchControls = require("ui.touch_controls")
local inputNotice = require("ui.input_notice")

local world = require("field.world")
local dungeon = require("dungeon.base")
local finalDungeon = require("dungeon.dungeon_final")
local town = require("town.town")
local mainMenuScene = require("core.main_menu_scene")

function love.load()
    assert(scene.register("main_menu", mainMenuScene))
    assert(scene.register("world", world))
    assert(scene.register("dungeon", dungeon))
    assert(scene.register("final_dungeon", finalDungeon))
    assert(scene.register("town", town))
    -- 通常ダンジョンから町へ戻る処理を登録する。
    assert(menuActions.register("return_town", function()
        if scene.getCurrentId() ~= "dungeon" then
            return false, "unsupported_scene"
        end

        return dungeon.returnToTown()
    end))

    -- 現在のシーンに応じたワールドマップへの帰還処理を登録する。
    assert(menuActions.register("return_world", function(context)
        local sceneId = scene.getCurrentId()

        if type(context) == "table" and context.sceneId then
            sceneId = context.sceneId
        end

        if sceneId == "dungeon" then
            return dungeon.returnToWorldMap()

        elseif sceneId == "final_dungeon" then
            return finalDungeon.returnToWorldMap()

        elseif sceneId == "town" then
            return town.leaveTown()
        end

        return false, "unsupported_scene"
    end))
    -- ゲーム中メニューからメイン画面へ移動する処理を登録する。
    assert(menuActions.register("return_main_menu", function()
        return scene.change("main_menu")
    end))
    
    -- シーン切り替え時の状態クリアを登録する。
    assert(scene.registerTransitionCallback(function()
        -- キー・タッチの押下状態をクリアする。
        -- 入力方式そのものは維持される。
        input.clearStates()

        -- ダブルタップの記録をクリアする。
        touchControls.clearStates()

        -- 入力方式の通知を消去する。
        inputNotice.clear()
    end))

    -- 起動時はメイン画面を表示する。
    assert(scene.change("main_menu"))
end

function love.update(dt)
    -- 現在のシーンを更新する。
    scene.update(dt)

    -- 長押しによる連続移動が可能か確認する。
    local allowMovement = false

    -- メニューが開いている間は連続移動させない。
    if not menu.isOpen() then
        local currentSceneId = scene.getCurrentId()

        if currentSceneId == "world" then
            -- ワールドマップ
            allowMovement = world.canRepeatMovement()

        elseif currentSceneId == "dungeon" then
            -- 通常ダンジョン
            allowMovement = dungeon.canRepeatMovement()
        end
    end

    -- キーボードとタッチに共通の長押し設定を適用する。
    input.updateRepeat(
        dt,
        allowMovement,
        state.getTouchSetting("holdMovement")
    )

    -- 入力方式通知の表示時間を更新する。
    -- ゲーム内時間には影響しない。
    inputNotice.update(dt)
end

-- キーボード入力開始
function love.keypressed(key, scancode, isrepeat)
    local accepted, switched = input.keypressed(key, isrepeat)

    -- 入力方式が実際に切り替わった場合だけ通知する。
    if accepted and switched then
        inputNotice.show("keyboard")
    end
end

-- キーボード入力終了
function love.keyreleased(key, scancode)
    input.keyreleased(key)
end

-- タッチ入力開始
function love.touchpressed(id, x, y, dx, dy, pressure)
    -- 非表示のボタンも含めて位置を判定する。
    local key = touchControls.getKeyAt(x, y)

    -- 共通入力管理へタッチ開始を渡す。
    local accepted, switched = input.touchpressed(id, key)

    -- 優先方式などの理由で受け付けられなかった入力は処理しない。
    if not accepted then
        return
    end

    -- 入力方式が実際に切り替わった場合だけ通知する。
    if switched then
        inputNotice.show("touch")
    end

    if key then
        -- ボタン操作とダブルタップ判定を混同しない。
        touchControls.resetDoubleTap()
        return
    end

    -- ボタン範囲外のタッチをダブルタップ判定する。
    if touchControls.isDoubleTapAt(x, y) then
        local currentScene = scene.getCurrentId()

        -- 共通メニューに対応するシーンで開閉する。
        if currentScene == "world"
            or currentScene == "dungeon"
            or currentScene == "final_dungeon"
            or currentScene == "town" then

            input.touchKeypressed(id, "m")
        end
    end
end

-- タッチ入力終了
function love.touchreleased(id, x, y, dx, dy, pressure)
    input.touchreleased(id)
end

function love.draw()
    -- 現在のシーンを描画する。
    scene.draw()

    -- キーボード優先時は、設定がONでもMENU以外を隠す。
    -- それ以外では、タッチボタン表示設定に従う。
    local showButtons =
        input.getInputMode() ~= "keyboard"
        and state.getTouchSetting("showButtons") == true

    -- 表示状態だけを渡す。タッチ判定には影響させない。
    touchControls.draw(showButtons)

    -- 入力方式の通知を描画する。
    inputNotice.draw()
end