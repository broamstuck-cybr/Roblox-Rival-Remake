--!strict

export type Spring3 = {
    Target: Vector3,
    Position: Vector3,
    Velocity: Vector3,
    Mass: number,
    Force: number,
    Damping: number,
    Speed: number,
    Shove: (self: Spring3, impulse: Vector3) -> (),
    Update: (self: Spring3, dt: number) -> Vector3,
    Reset: (self: Spring3) -> (),
}

export type Spring = Spring3

local ITERATIONS = 8
local MAX_DT = 0.05

local SpringModule = {}

local function sanitize(v: number): number
    if v ~= v or math.abs(v) == math.huge then
        return 0
    end
    return v
end

function SpringModule.new(mass: number?, force: number?, damping: number?, speed: number?): Spring3
    local self: Spring3 = {
        Target = Vector3.zero,
        Position = Vector3.zero,
        Velocity = Vector3.zero,
        Mass = math.max(0.01, mass or 5),
        Force = force or 50,
        Damping = damping or 4,
        Speed = speed or 4,
        Shove = function(s: Spring3, impulse: Vector3): ()
            s.Velocity += Vector3.new(sanitize(impulse.X), sanitize(impulse.Y), sanitize(impulse.Z))
        end,
        Update = function(s: Spring3, dt: number): Vector3
            local safeDt = math.clamp(sanitize(dt), 0, MAX_DT)
            local scaledDt = (safeDt * s.Speed) / ITERATIONS
            local safeMass = math.max(0.01, s.Mass)
            for _ = 1, ITERATIONS do
                local disp = s.Target - s.Position
                local accel = (disp * s.Force) / safeMass - s.Velocity * s.Damping
                s.Velocity += accel * scaledDt
                s.Position += s.Velocity * scaledDt
            end
            return s.Position
        end,
        Reset = function(s: Spring3): ()
            s.Target = Vector3.zero
            s.Position = Vector3.zero
            s.Velocity = Vector3.zero
        end,
    }
    return self
end

return table.freeze(SpringModule)
