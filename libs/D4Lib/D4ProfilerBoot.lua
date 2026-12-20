local addonName, D4 = ...

local noopMark = _G["D4ProfilerNoopLoadMark"]
if type(noopMark) ~= "function" then
	noopMark = function() end
	_G["D4ProfilerNoopLoadMark"] = noopMark
end

local traceOpt = _G["D4_LOAD_TRACE"]
local traceEnabled = traceOpt == true or (type(traceOpt) == "table" and traceOpt[addonName] == true)
if not traceEnabled then
	D4.LoadMark = noopMark

	return
end

local debugprofilestop = debugprofilestop
local collectgarbage = collectgarbage
local rawset = rawset

local Trace = {
	marks = {},
	keyNames = {},
	keyTimes = {},
	keyMem = {},
	startTime = debugprofilestop(),
}

D4.LoadTrace = Trace

function Trace.ReadBlizzard()
	if C_AddOnProfiler == nil or C_AddOnProfiler.GetAddOnMetric == nil or Enum == nil or Enum.AddOnProfilerMetric == nil then return nil end
	local metrics = Enum.AddOnProfilerMetric
	local snap = {}
	for _, name in ipairs({"PeakTime", "CountTimeOver1Ms", "CountTimeOver5Ms", "CountTimeOver10Ms", "CountTimeOver50Ms", "SessionAverageTime"}) do
		local metric = metrics[name]
		if metric ~= nil then
			local ok, value = pcall(C_AddOnProfiler.GetAddOnMetric, addonName, metric)
			if ok and type(value) == "number" then snap[name] = value end
		end
	end

	return snap
end

function D4.LoadMark(name)
	Trace.marks[#Trace.marks + 1] = {
		name = name,
		time = debugprofilestop(),
		clock = GetTime and GetTime() or 0,
		mem = collectgarbage("count"),
		blizzard = Trace.ReadBlizzard(),
	}
end

function Trace.OnNewKey(tab, key, value)
	rawset(tab, key, value)
	local index = #Trace.keyNames + 1
	Trace.keyNames[index] = key
	Trace.keyTimes[index] = debugprofilestop()
	Trace.keyMem[index] = collectgarbage("count")
end

function Trace.Finish()
	if Trace.finished then return end
	Trace.finished = true
	if getmetatable(D4) == Trace.meta then setmetatable(D4, nil) end
	local segments = {}
	local prevTime, prevMem, prevKey = Trace.startTime, Trace.startMem, "(start)"
	for index = 1, #Trace.keyNames do
		local key = tostring(Trace.keyNames[index])
		local time, mem = Trace.keyTimes[index], Trace.keyMem[index]
		segments[#segments + 1] = {from = prevKey, to = key, ms = time - prevTime, kb = mem - prevMem}
		prevTime, prevMem, prevKey = time, mem, key
	end

	table.sort(segments, function(a, b) return a.ms > b.ms end)
	for index = #segments, 26, -1 do
		segments[index] = nil
	end

	Trace.segments = segments
	Trace.keyCount = #Trace.keyNames
	Trace.keyNames, Trace.keyTimes, Trace.keyMem = nil, nil, nil
end

Trace.startMem = collectgarbage("count")
if getmetatable(D4) == nil then
	Trace.meta = {__newindex = Trace.OnNewKey}
	setmetatable(D4, Trace.meta)
end

D4.LoadMark("boot")
Trace.frame = CreateFrame("Frame")
Trace.frame:RegisterEvent("ADDON_LOADED")
Trace.frame:RegisterEvent("PLAYER_LOGIN")
Trace.frame:RegisterEvent("PLAYER_ENTERING_WORLD")
Trace.frame:SetScript("OnEvent", function(sel, event, name)
	if event == "ADDON_LOADED" then
		if name ~= addonName then return end
		sel:UnregisterEvent("ADDON_LOADED")
		D4.LoadMark("ADDON_LOADED")
		Trace.Finish()
	elseif event == "PLAYER_LOGIN" then
		sel:UnregisterEvent("PLAYER_LOGIN")
		D4.LoadMark("PLAYER_LOGIN")
	else
		sel:UnregisterEvent("PLAYER_ENTERING_WORLD")
		D4.LoadMark("PLAYER_ENTERING_WORLD")
		C_Timer.After(0, function() D4.LoadMark("PEW +1 frame") end)
		C_Timer.After(5, function() D4.LoadMark("PEW +5 s") end)
		C_Timer.After(30, function() D4.LoadMark("PEW +30 s") end)
	end
end)
