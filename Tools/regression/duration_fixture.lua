-- duration_fixture.lua: a stand-in for C_DurationUtil's duration object, for the test envs that make one.
--
--   e.C_DurationUtil = { CreateDuration = function() return dofile("Tools/regression/duration_fixture.lua").Create(e) end }
--
-- SetTimeFromStart(start, duration) keeps start and duration as given, and its finish for the renderer, which reads a
-- duration object's start and finish (Tools/render/scene.lua Scene.CooldownFraction). The engine holds a secret
-- duration opaquely and still knows its value, so a secret start or duration gives a secret finish, worked out on the
-- revealed values, as the renderer reveals a secret it reads; Lua never does arithmetic on the secret itself.
local Duration = {}

function Duration.Create(env)
	local object = {}
	function object.SetTimeFromStart(d, start, duration)
		d.start, d.duration = start, duration
		local secret = env.issecretvalue(start) or env.issecretvalue(duration)
		local plainStart = env.issecretvalue(start) and env.Reveal(start) or start
		local plainDuration = env.issecretvalue(duration) and env.Reveal(duration) or duration
		local finish = plainStart + plainDuration
		d.finish = secret and env.Secret(finish) or finish
	end
	return object
end

return Duration
