--!strict
local Workspace = game:GetService("Workspace")

local MIN_HORZ_SPEED = 0.01
local ONE_THIRD = 1 / 3
local TWO_THIRDS = 2 / 3
local ROT_OFFSET_0 = CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(math.rad(90), 0, 0)
local ROT_OFFSET_1 = CFrame.Angles(0, math.rad(-90), 0) * CFrame.Angles(math.rad(90), 0, 0)

export type Parabola = {
    ReferenceFrame: CFrame,
    A: number,
    B: number,
    C: number,
    X0: number,
    X1: number,
    Velocity2D: Vector2,
    Gravity: number,
    NumSamples: number,
}

local ParabolaMath = {}

local function safeLookAt(origin: Vector3, target: Vector3): CFrame
    local delta = target - origin
    if delta.Magnitude < 1e-4 then
        return CFrame.new(origin)
    end
    local unit = delta.Unit
    local upAxis = if math.abs(unit.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
    return CFrame.lookAt(origin, target, upAxis)
end

function ParabolaMath.FromLaunch(
    startPoint: Vector3,
    velocity: Vector3,
    gravity: number?,
    numSamples: number?
): Parabola
    local g = gravity or -196.2
    local flat = Vector3.new(velocity.X, 0, velocity.Z)
    local ref = if flat.Magnitude > MIN_HORZ_SPEED
        then safeLookAt(startPoint, startPoint + flat)
        else CFrame.new(startPoint)

    local rel = ref:VectorToObjectSpace(velocity)
    local xVel = math.max(MIN_HORZ_SPEED, -rel.Z)
    local yVel = rel.Y
    local a = (0.5 * g) / (xVel * xVel)
    local b = yVel / xVel
    local x1 = if math.abs(g) > 1e-3
        then math.max(10, math.abs(2 * xVel * yVel) / math.abs(g))
        else 100

    return {
        ReferenceFrame = ref,
        A = a,
        B = b,
        C = 0,
        X0 = 0,
        X1 = x1,
        Velocity2D = Vector2.new(xVel, yVel),
        Gravity = g,
        NumSamples = numSamples or 16,
    }
end

function ParabolaMath.SamplePoint(p: Parabola, t: number): Vector3
    local x = p.X0 + t * (p.X1 - p.X0)
    local y = (p.A * x * x) + (p.B * x) + p.C
    return p.ReferenceFrame:PointToWorldSpace(Vector3.new(0, y, -x))
end

function ParabolaMath.SampleSlope(p: Parabola, t: number): number
    local x = p.X0 + t * (p.X1 - p.X0)
    return (2 * p.A * x) + p.B
end

function ParabolaMath.SampleVelocity(p: Parabola, t: number): Vector3
    local x = p.X0 + t * (p.X1 - p.X0)
    local xVel = p.Velocity2D.X
    local yVel = p.Velocity2D.Y + p.Gravity * (x / xVel)
    return p.ReferenceFrame:VectorToWorldSpace(Vector3.new(0, yVel, -xVel))
end

function ParabolaMath.RaycastDomain(
    p: Parabola,
    xStart: number,
    xEnd: number,
    params: RaycastParams
): (RaycastResult?, number)
    p.X0 = xStart
    p.X1 = xEnd
    local samples = math.max(1, p.NumSamples)
    for i = 1, samples do
        local p0 = ParabolaMath.SamplePoint(p, (i - 1) / samples)
        local p1 = ParabolaMath.SamplePoint(p, i / samples)
        local result = Workspace:Raycast(p0, p1 - p0, params)
        if result ~= nil then
            local hitX = -p.ReferenceFrame:PointToObjectSpace(result.Position).Z
            local denom = math.max(1e-4, p.X1 - p.X0)
            return result, math.clamp((hitX - p.X0) / denom, 0, 1)
        end
    end
    return nil, 1
end

function ParabolaMath.RenderToBeam(p: Parabola, beam: Beam): ()
    local att0 = beam.Attachment0
    local att1 = beam.Attachment1
    if att0 == nil or att1 == nil then
        return
    end
    local parent0 = att0.Parent
    local parent1 = att1.Parent
    if parent0 == nil or not parent0:IsA("BasePart") or parent1 == nil or not parent1:IsA("BasePart") then
        return
    end

    local p0 = ParabolaMath.SamplePoint(p, 0)
    local p1 = ParabolaMath.SamplePoint(p, 1)
    local halfDomain = (p.X1 - p.X0) * 0.5
    local cY = ((p.A * p.X0 * p.X0) + (p.B * p.X0) + p.C) + ParabolaMath.SampleSlope(p, 0) * halfDomain
    local cWorld = p.ReferenceFrame:PointToWorldSpace(Vector3.new(0, cY, -(p.X0 + p.X1) * 0.5))
    local c0 = TWO_THIRDS * cWorld + ONE_THIRD * p0
    local c1 = TWO_THIRDS * cWorld + ONE_THIRD * p1

    att0.WorldCFrame = safeLookAt(p0, c0) * ROT_OFFSET_0
    att1.WorldCFrame = safeLookAt(p1, c1) * ROT_OFFSET_1
    beam.CurveSize0 = (c0 - p0).Magnitude
    beam.CurveSize1 = (c1 - p1).Magnitude
end

return table.freeze(ParabolaMath)
