--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local BallisticsConfig = require("../ReplicatedStorage/Shared/BallisticsConfig")

export type CharacterPoseSnapshot = {
    timeSec: number,
    headPos: Vector3,
    torsoPos: Vector3,
    headRadius: number,
    torsoHalfExtents: Vector3,
}

export type RewoundTarget = {
    player: Player,
    headPos: Vector3,
    torsoPos: Vector3,
    headRadius: number,
    torsoHalfExtents: Vector3,
}

local MAX_HISTORY_SEC = 0.35
local HEAD_BASE_RADIUS = 0.85
local TORSO_HALF_EXTENTS = Vector3.new(1.25, 1.5, 0.85)

local LagCompService = {}

local historyByPlayer: { [Player]: { CharacterPoseSnapshot }? } = {}
local heartbeatConn: RBXScriptConnection? = nil

local function samplePlayerPose(player: Player, nowSec: number): CharacterPoseSnapshot?
    local char = player.Character
    if char == nil or char.Parent == nil then
        return nil
    end
    local head = char:FindFirstChild("Head")
    local root = char:FindFirstChild("HumanoidRootPart")
    if root == nil or not root:IsA("BasePart") then
        return nil
    end
    local headPos = if head ~= nil and head:IsA("BasePart")
        then head.Position
        else root.Position + Vector3.new(0, 1.5, 0)
    return {
        timeSec = nowSec,
        headPos = headPos,
        torsoPos = root.Position,
        headRadius = HEAD_BASE_RADIUS,
        torsoHalfExtents = TORSO_HALF_EXTENTS,
    }
end

function LagCompService.Start(): ()
    if heartbeatConn ~= nil then
        return
    end
    heartbeatConn = RunService.Heartbeat:Connect(function()
        local nowSec = os.clock()
        for _, player in Players:GetPlayers() do
            local snap = samplePlayerPose(player, nowSec)
            if snap ~= nil then
                local ring = historyByPlayer[player]
                if ring == nil then
                    ring = {}
                    historyByPlayer[player] = ring
                end
                table.insert(ring :: { CharacterPoseSnapshot }, snap)
                local typedRing = ring :: { CharacterPoseSnapshot }
                while #typedRing > 1 and (nowSec - typedRing[1].timeSec) > MAX_HISTORY_SEC do
                    table.remove(typedRing, 1)
                end
            end
        end
    end)
end

function LagCompService.ClearPlayer(player: Player): ()
    historyByPlayer[player] = nil
end

function LagCompService.GetRewoundPose(player: Player, rewindSec: number, headScale: number?): RewoundTarget?
    local clampedRewind = math.clamp(rewindSec, 0, BallisticsConfig.LAG_COMP_MAX_SEC)
    local targetTime = os.clock() - clampedRewind
    local ring = historyByPlayer[player]

    if ring == nil or #ring == 0 then
        local current = samplePlayerPose(player, os.clock())
        if current == nil then
            return nil
        end
        return {
            player = player,
            headPos = current.headPos,
            torsoPos = current.torsoPos,
            headRadius = current.headRadius * (headScale or 1),
            torsoHalfExtents = current.torsoHalfExtents,
        }
    end

    local bestBefore = ring[1]
    local bestAfter = ring[#ring]
    for i = 1, #ring do
        local s = ring[i]
        if s.timeSec <= targetTime then
            bestBefore = s
        else
            bestAfter = s
            break
        end
    end

    local span = math.max(bestAfter.timeSec - bestBefore.timeSec, 1e-4)
    local alpha = math.clamp((targetTime - bestBefore.timeSec) / span, 0, 1)
    local scale = headScale or 1

    return {
        player = player,
        headPos = bestBefore.headPos:Lerp(bestAfter.headPos, alpha),
        torsoPos = bestBefore.torsoPos:Lerp(bestAfter.torsoPos, alpha),
        headRadius = HEAD_BASE_RADIUS * scale,
        torsoHalfExtents = TORSO_HALF_EXTENTS,
    }
end

function LagCompService.RayIntersectsSphere(
    origin: Vector3,
    unitDir: Vector3,
    maxDist: number,
    center: Vector3,
    radius: number
): number?
    local oc = origin - center
    local b = oc:Dot(unitDir)
    local c = oc:Dot(oc) - radius * radius
    local disc = b * b - c
    if disc < 0 then
        return nil
    end
    local sqrtDisc = math.sqrt(disc)
    local t1 = -b - sqrtDisc
    local t2 = -b + sqrtDisc
    if t1 >= 0 and t1 <= maxDist then
        return t1
    end
    if t2 >= 0 and t2 <= maxDist then
        return t2
    end
    return nil
end

function LagCompService.RayIntersectsBox(
    origin: Vector3,
    unitDir: Vector3,
    maxDist: number,
    center: Vector3,
    halfExtents: Vector3
): number?
    local minB = center - halfExtents
    local maxB = center + halfExtents
    local tMin = 0
    local tMax = maxDist

    local function checkAxis(o: number, d: number, bMin: number, bMax: number): boolean
        if math.abs(d) < 1e-6 then
            return o >= bMin and o <= bMax
        end
        local inv = 1 / d
        local t1 = (bMin - o) * inv
        local t2 = (bMax - o) * inv
        if t1 > t2 then
            t1, t2 = t2, t1
        end
        tMin = math.max(tMin, t1)
        tMax = math.min(tMax, t2)
        return tMin <= tMax
    end

    if not checkAxis(origin.X, unitDir.X, minB.X, maxB.X) then
        return nil
    end
    if not checkAxis(origin.Y, unitDir.Y, minB.Y, maxB.Y) then
        return nil
    end
    if not checkAxis(origin.Z, unitDir.Z, minB.Z, maxB.Z) then
        return nil
    end
    return tMin
end

return table.freeze(LagCompService)
