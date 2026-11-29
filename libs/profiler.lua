local _, MoveAny = ...
if MoveAny.LoadMark then MoveAny.LoadMark("code start") end
MoveAny:SetupProfiler({
	title = "MoveAny",
	prefix = "MA",
	command = "/maprofile",
	db = function()
		if type(MATAB) == "table" then return MATAB end

		return nil
	end,
	stateFlags = function(flags)
		if MALock ~= nil and MALock:IsShown() then tinsert(flags, 1, "MALock") end
		if MAProfiles ~= nil and MAProfiles:IsShown() then tinsert(flags, "Profiles") end
		if EditModeManagerFrame ~= nil and EditModeManagerFrame:IsShown() then tinsert(flags, "EditMode") end
		if IsInGroup ~= nil and IsInGroup() then tinsert(flags, IsInRaid() and "raid" or "group") end
	end,
})

MoveAny:AddSlash("maprofile", function(args) MoveAny:ProfilerCommand(args) end)
MoveAny:AddSlash("maprof", function(args) MoveAny:ProfilerCommand(args) end)
