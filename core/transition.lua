
-- 
-- core/transition.lua
-- フィールドと施設間の共通進入・退出情報を管理する。
--
-- 責務:
-- ・進行方向にある隣接対象の検索
-- ・進入先の管理
-- ・進入時に記録した退出先座標の保持
-- ・退出先が複数ある場合の選択
--
-- 注意:
-- ・地形情報は参照しない。
-- ・世界時間は進めない。
-- ・画面表示やシーン切り替えは行わない。

local M = {}

-- 現在の進入情報
local currentTransition = nil

-- 座標が有効か確認する
local function isValidPosition(position)
    return type(position) == "table"
        and type(position.x) == "number"
        and type(position.y) == "number"
        and position.x == math.floor(position.x)
        and position.y == math.floor(position.y)
end

-- 座標をコピーする
local function copyPosition(position)
    return {
        x = position.x,
        y = position.y
    }
end

-- プレイヤーが向かっている隣接タイルにある対象を探す。
--
-- playerX, playerY: プレイヤーの現在座標
-- dx, dy: 移動方向
-- targets: 対象一覧
--   {
--       {id = "base_1", x = 15, y = 8},
--       {id = "final", x = 42, y = 28, width = 2, height = 2}
--   }
--
-- 戻り値:
--   対象が見つかった場合、その対象
--   見つからない場合 nil
--
-- 対象タイルの地形情報は参照しない。
function M.findAdjacentTarget(playerX, playerY, dx, dy, targets)
    if type(playerX) ~= "number"
        or type(playerY) ~= "number"
        or type(dx) ~= "number"
        or type(dy) ~= "number"
        or type(targets) ~= "table" then
        return nil
    end

    -- 上下左右の1タイル移動だけを許可する。
    if math.abs(dx) + math.abs(dy) ~= 1 then
        return nil
    end

    local targetX = playerX + dx
    local targetY = playerY + dy

    for _, target in ipairs(targets) do
        if type(target) == "table"
            and type(target.x) == "number"
            and type(target.y) == "number" then

            local width = target.width or 1
            local height = target.height or 1

            if type(width) == "number"
                and type(height) == "number"
                and width > 0
                and height > 0 then

                local right = target.x + width - 1
                local bottom = target.y + height - 1

                if targetX >= target.x
                    and targetX <= right
                    and targetY >= target.y
                    and targetY <= bottom then
                    return target
                end
            end
        end
    end

    return nil
end

-- 施設などへの進入情報を登録する。
--
-- targetId: 進入対象のID
-- destinationId: 進入先を識別するID
-- returnPositions: フィールド上の退出先座標一覧
--
-- 成功: true
-- 失敗: false, 理由
function M.begin(targetId, destinationId, returnPositions)
    if currentTransition then
        return false, "transition_already_active"
    end

    if type(targetId) ~= "string" or targetId == ""
        or type(destinationId) ~= "string" or destinationId == "" then
        return false, "invalid_destination"
    end

    if type(returnPositions) ~= "table"
        or #returnPositions == 0 then
        return false, "invalid_return_positions"
    end

    local copiedPositions = {}

    for _, position in ipairs(returnPositions) do
        if not isValidPosition(position) then
            return false, "invalid_return_position"
        end

        table.insert(copiedPositions, copyPosition(position))
    end

    currentTransition = {
        targetId = targetId,
        destinationId = destinationId,
        returnPositions = copiedPositions
    }

    return true
end

-- 進入中か確認する。
function M.isActive()
    return currentTransition ~= nil
end

-- 現在の進入先IDを取得する。
function M.getDestinationId()
    if not currentTransition then
        return nil
    end

    return currentTransition.destinationId
end

-- 進入対象IDを取得する。
function M.getTargetId()
    if not currentTransition then
        return nil
    end

    return currentTransition.targetId
end

-- 退出先の候補一覧を取得する。
-- 元の座標データを変更されないよう、コピーを返す。
function M.getExitOptions()
    if not currentTransition then
        return {}
    end

    local result = {}

    for _, position in ipairs(currentTransition.returnPositions) do
        table.insert(result, copyPosition(position))
    end

    return result
end

-- 退出先を確定し、進入情報を解除する。
--
-- index:
--   退出先が1か所の場合、省略可能（自動選択）。
--   複数ある場合、選択した番号を指定する。
--
-- 成功:
--   true, 退出先座標, 進入先ID, 対象ID
--
-- 失敗:
--   false, 理由
--
-- 世界時間は進めない。
function M.takeExit(index)
    if not currentTransition then
        return false, "no_active_transition"
    end

    local positions = currentTransition.returnPositions
    local selectedIndex = index

    -- 退出先が1か所なら自動選択する。
    if #positions == 1 and selectedIndex == nil then
        selectedIndex = 1
    end

    -- 複数ある場合は選択番号が必要。
    if type(selectedIndex) ~= "number"
        or selectedIndex ~= math.floor(selectedIndex)
        or selectedIndex < 1
        or selectedIndex > #positions then
        return false, "invalid_exit_selection"
    end

    local position = copyPosition(positions[selectedIndex])
    local destinationId = currentTransition.destinationId
    local targetId = currentTransition.targetId

    -- 退出情報を解除する。
    currentTransition = nil

    return true, position, destinationId, targetId
end

-- 進入情報を破棄する。
-- 退出せずに進入状態を解除する必要がある場合に使用する。
function M.clear()
    currentTransition = nil
end

return M

-- フィールドと施設間の共通進入・退出情報を管理する。
--
-- 責務:
-- ・進行方向にある隣接対象の検索
-- ・進入先の管理
-- ・進入時に記録した退出先座標の保持
-- ・退出先が複数ある場合の選択
--
-- 注意:
-- ・地形情報は参照しない。
-- ・世界時間は進めない。
-- ・画面表示やシーン切り替えは行わない。

local M = {}

-- 現在の進入情報
local currentTransition = nil

-- 座標が有効か確認する
local function isValidPosition(position)
    return type(position) == "table"
        and type(position.x) == "number"
        and type(position.y) == "number"
        and position.x == math.floor(position.x)
        and position.y == math.floor(position.y)
end

-- 座標をコピーする
local function copyPosition(position)
    return {
        x = position.x,
        y = position.y
    }
end

-- プレイヤーが向かっている隣接タイルにある対象を探す。
--
-- playerX, playerY: プレイヤーの現在座標
-- dx, dy: 移動方向
-- targets: 対象一覧
--   {
--       {id = "base_1", x = 15, y = 8},
--       {id = "final", x = 42, y = 28, width = 2, height = 2}
--   }
--
-- 戻り値:
--   対象が見つかった場合、その対象
--   見つからない場合 nil
--
-- 対象タイルの地形情報は参照しない。
function M.findAdjacentTarget(playerX, playerY, dx, dy, targets)
    if type(playerX) ~= "number"
        or type(playerY) ~= "number"
        or type(dx) ~= "number"
        or type(dy) ~= "number"
        or type(targets) ~= "table" then
        return nil
    end


    -- 上下左右の1タイル移動だけを許可する。
    if (dx ~= -1 and dx ~= 0 and dx ~= 1)
        or (dy ~= -1 and dy ~= 0 and dy ~= 1) then
        return nil
    end

    if math.abs(dx) + math.abs(dy) ~= 1 then
        return nil
    end


    local targetX = playerX + dx
    local targetY = playerY + dy

    for _, target in ipairs(targets) do
        if type(target) == "table"
            and type(target.x) == "number"
            and type(target.y) == "number" then

            local width = target.width or 1
            local height = target.height or 1

            if type(width) == "number"
                and type(height) == "number"
                and width > 0
                and height > 0 then

                local right = target.x + width - 1
                local bottom = target.y + height - 1

                if targetX >= target.x
                    and targetX <= right
                    and targetY >= target.y
                    and targetY <= bottom then
                    return target
                end
            end
        end
    end

    return nil
end

-- 施設などへの進入情報を登録する。
--
-- targetId: 進入対象のID
-- destinationId: 進入先を識別するID
-- returnPositions: フィールド上の退出先座標一覧
--
-- 成功: true
-- 失敗: false, 理由
function M.begin(targetId, destinationId, returnPositions)
    if currentTransition then
        return false, "transition_already_active"
    end

    if type(targetId) ~= "string" or targetId == ""
        or type(destinationId) ~= "string" or destinationId == "" then
        return false, "invalid_destination"
    end

    if type(returnPositions) ~= "table"
        or #returnPositions == 0 then
        return false, "invalid_return_positions"
    end

    local copiedPositions = {}

    for _, position in ipairs(returnPositions) do
        if not isValidPosition(position) then
            return false, "invalid_return_position"
        end

        table.insert(copiedPositions, copyPosition(position))
    end

    currentTransition = {
        targetId = targetId,
        destinationId = destinationId,
        returnPositions = copiedPositions
    }

    return true
end

-- 進入中か確認する。
function M.isActive()
    return currentTransition ~= nil
end

-- 現在の進入先IDを取得する。
function M.getDestinationId()
    if not currentTransition then
        return nil
    end

    return currentTransition.destinationId
end

-- 進入対象IDを取得する。
function M.getTargetId()
    if not currentTransition then
        return nil
    end

    return currentTransition.targetId
end

-- 退出先の候補一覧を取得する。
-- 元の座標データを変更されないよう、コピーを返す。
function M.getExitOptions()
    if not currentTransition then
        return {}
    end

    local result = {}

    for _, position in ipairs(currentTransition.returnPositions) do
        table.insert(result, copyPosition(position))
    end

    return result
end

-- 退出先を確定し、進入情報を解除する。
--
-- index:
--   退出先が1か所の場合、省略可能（自動選択）。
--   複数ある場合、選択した番号を指定する。
--
-- 成功:
--   true, 退出先座標, 進入先ID, 対象ID
--
-- 失敗:
--   false, 理由
--
-- 世界時間は進めない。
function M.takeExit(index)
    if not currentTransition then
        return false, "no_active_transition"
    end

    local positions = currentTransition.returnPositions
    local selectedIndex = index

    -- 退出先が1か所なら自動選択する。
    if #positions == 1 and selectedIndex == nil then
        selectedIndex = 1
    end

    -- 複数ある場合は選択番号が必要。
    if type(selectedIndex) ~= "number"
        or selectedIndex ~= math.floor(selectedIndex)
        or selectedIndex < 1
        or selectedIndex > #positions then
        return false, "invalid_exit_selection"
    end

    local position = copyPosition(positions[selectedIndex])
    local destinationId = currentTransition.destinationId
    local targetId = currentTransition.targetId

    -- 退出情報を解除する。
    currentTransition = nil

    return true, position, destinationId, targetId
end

-- 進入情報を破棄する。
-- 退出せずに進入状態を解除する必要がある場合に使用する。
function M.clear()
    currentTransition = nil
end

return M
