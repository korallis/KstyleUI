-- test-minimap-battleground-hooks.lua: KstyleUI hooks Blizzard's battleground frames only when Birg's look may start: Birg picked for the first time in combat, or with Layout Mode open, leaves Blizzard's widget row and ManageFramePositions as they are until combat ends or Layout Mode closes, and then the column moves and takes Birg's look.
local Battleground = dofile("Tools/regression/battleground_env.lua")
local Checks = dofile("Tools/regression/battleground_lib.lua")

local function FirstPick(wait)
	local env, K = Checks.Boot("DPS")
	local blizzard = Checks.Guard(env)
	Battleground.Enter(env)
	Checks.Prime(env, K)
	local row = env.UIWidgetBelowMinimapContainerFrame
	local process, manage = row.ProcessWidget, env.ManageFramePositions
	if wait == "combat" then env.SetCombat(true) else assert(K.Layout.Enter(), "Layout Mode opens") end
	K.Options.Write("Layout", "preset", "Birg")
	env.RunTimers()
	assert(K.Layout.Setting("preset") == "Birg", "Birg is picked")
	assert(row.ProcessWidget == process, "Birg picked in " .. wait .. ": KstyleUI hooked Blizzard's widget row before the wait ended")
	assert(env.ManageFramePositions == manage, "Birg picked in " .. wait .. ": KstyleUI hooked ManageFramePositions before the wait ended")
	if wait == "combat" then env.SetCombat(false) else K.Layout.Exit(true) end
	env.RunTimers()
	assert(row.ProcessWidget ~= process and env.ManageFramePositions ~= manage, "after the " .. wait .. ": KstyleUI did not hook Blizzard's battleground frames")
	Checks.BesideMap(env, K, "Birg after the " .. wait)
	Checks.Styled(env, K, blizzard, "Birg after the " .. wait)
	Checks.NoErrors(env, K, "Birg picked in " .. wait)
end

FirstPick("combat")
collectgarbage("collect")
FirstPick("Layout Mode")
print("minimap battleground hooks ok: Blizzard's battleground frames are hooked only once a wait ends")
