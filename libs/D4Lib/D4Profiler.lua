local curAddonName, curD4 = ...

local registry = _G["D4ProfilerRegistry"]
if type(registry) ~= "table" then
	registry = {}
	_G["D4ProfilerRegistry"] = registry
	SLASH_D4PROFILE1 = "/d4profile"
	SlashCmdList["D4PROFILE"] = function(msg)
		local name, rest = tostring(msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
		local target = nil
		for key, entry in pairs(registry) do
			if name ~= "" and string.lower(key) == string.lower(name) then target = entry end
		end

		if target == nil then
			local names = {}
			for key in pairs(registry) do
				tinsert(names, key)
			end

			table.sort(names)
			print("|cff55d2ff/d4profile <addon> [start|stop|report|reset]|r - " .. table.concat(names, ", "))

			return
		end

		target.Command(rest)
	end
end

local sharedLibKeys = _G["D4ProfilerLibKeys"]
if type(sharedLibKeys) ~= "table" then
	sharedLibKeys = {}
	for key in pairs(curD4) do
		if type(key) == "string" then sharedLibKeys[key] = true end
	end

	_G["D4ProfilerLibKeys"] = sharedLibKeys
end

local sharedEntryWrappers = _G["D4ProfilerEntryWrappers"]
if type(sharedEntryWrappers) ~= "table" then
	sharedEntryWrappers = setmetatable({}, {__mode = "k"})
	_G["D4ProfilerEntryWrappers"] = sharedEntryWrappers
end

if type(_G["D4ProfilerInit"]) ~= "function" then
	_G["D4ProfilerInit"] = function(addonName, D4, Profiler, stub)
		local defaults = {
			active = false,
			internal = false,
			stats = {},
			child = {},
			childMem = {},
			spikes = {},
			spikeMax = 40,
			spikeLast = nil,
			skipNextSpike = false,
			spikeSelfSkipped = 0,
			caches = {},
			stateSampleCap = 256,
			pctScratch = {},
			depth = 0,
			frameTotal = 0,
			frames = 0,
			frameSum = 0,
			framePeak = 0,
			startedAt = nil,
			elapsed = 0,
			startAddonMem = nil,
			endAddonMem = nil,
			startAddonCpu = nil,
			endAddonCpu = nil,
			originals = {},
			scriptOriginals = {},
			sortKey = "self",
			maxRows = 40,
			rowHeight = 16,
			refreshInterval = 0.5,
			skip = {
				Profile = true,
				ProfileEvent = true,
				ProfileLap = true,
				ProfileTable = true,
				Profiler = true,
				ToggleProfiler = true,
				StartProfiler = true,
				StopProfiler = true,
				ResetProfiler = true,
				ShowProfilerReport = true,
				LoadMark = true,
				TraceEnv = true,
				SetupProfiler = true,
				ProfilerCommand = true,
			},
			skipTables = {
				Profiler = true,
				LoadTrace = true,
			},
			tables = {},
			frameSelf = {},
			history = {},
			historyIndex = 0,
			historyCount = 0,
			historySize = 141,
			historyTop = 4,
			barWidth = 4,
			graphHeight = 80,
			graphTop = 94,
			headerTop = 182,
			rowsTop = 202,
			graphInterval = 0.1,
			graphScales = {1, 2, 5, 10, 20, 50, 100, 200, 500},
			budget = 1000 / 60,
			states = {},
			worstFrames = {},
			worstMax = 10,
			lastKey = nil,
			lastMemory = nil,
			reportMaxMethods = 60,
			reportMaxTotal = 20,
			reportMaxCalls = 20,
		}

		for key, value in pairs(defaults) do
			Profiler[key] = value
		end

		Profiler.options = {}
		Profiler.skipLabels = {}
		Profiler.libKeys = sharedLibKeys

		function D4:SetupProfiler(options)
			if type(options) ~= "table" then return end
			Profiler.options = options
			for _, name in ipairs(options.skipTables or {}) do
				Profiler.skipTables[name] = true
			end

			for _, name in ipairs(options.skipMethods or {}) do
				Profiler.skip[name] = true
			end

			for _, label in ipairs(options.skipLabels or {}) do
				Profiler.skipLabels[label] = true
			end
		end

		function Profiler.DB()
			local options = Profiler.options
			local db = type(options.db) == "function" and options.db() or nil
			if type(db) ~= "table" and D4.GetDbTab then db = D4:GetDbTab() end
			if type(db) ~= "table" then
				Profiler.memoryDB = Profiler.memoryDB or {}
				db = Profiler.memoryDB
			end

			return db
		end

		function Profiler.HasStoredDB()
			local options = Profiler.options
			if type(options.db) == "function" and type(options.db()) == "table" then return true end

			return D4.GetDbTab ~= nil and type(D4:GetDbTab()) == "table"
		end

		function Profiler.GetCommand()
			return Profiler.options.command or ("/d4profile " .. addonName)
		end

		function Profiler.GetTitle()
			return Profiler.options.title or addonName
		end

		function D4:ProfilerCommand(msg)
			local cmd = string.lower(tostring(msg or ""):match("^%s*(%S*)") or "")
			if cmd == "start" then
				D4:StartProfiler()
			elseif cmd == "stop" then
				D4:StopProfiler()
			elseif cmd == "report" then
				D4:ShowProfilerReport()
			elseif cmd == "reset" then
				D4:ResetProfiler()
			else
				D4:ToggleProfiler()
			end
		end

function Profiler.Record(label, kind, total, own, memTotal, memOwn, collected)
	local stat = Profiler.stats[label]
	if stat == nil then
		stat = {label = label, kind = kind, calls = 0, total = 0, self = 0, peak = 0, selfPeak = 0, kb = 0, kbTotal = 0, kbPeak = 0, gcCalls = 0}
		Profiler.stats[label] = stat
	end

	stat.calls = stat.calls + 1
	stat.total = stat.total + total
	stat.self = stat.self + own
	if total > stat.peak then stat.peak = total end
	if own > stat.selfPeak then stat.selfPeak = own end
	if Profiler.focusActive then
		stat.focusCalls = (stat.focusCalls or 0) + 1
		stat.focusSelf = (stat.focusSelf or 0) + own
		stat.focusTotal = (stat.focusTotal or 0) + total
		if total > (stat.focusPeak or 0) then stat.focusPeak = total end
	else
		stat.idleCalls = (stat.idleCalls or 0) + 1
		stat.idleSelf = (stat.idleSelf or 0) + own
		stat.idleTotal = (stat.idleTotal or 0) + total
		if total > (stat.idlePeak or 0) then stat.idlePeak = total end
	end

	if collected then
		stat.gcCalls = stat.gcCalls + 1
	else
		stat.kb = stat.kb + memOwn
		stat.kbTotal = stat.kbTotal + memTotal
		if memOwn > stat.kbPeak then stat.kbPeak = memOwn end
	end
end

function Profiler.Begin()
	local prevDepth = Profiler.depth
	local depth = prevDepth + 1
	Profiler.depth = depth
	Profiler.child[depth] = 0
	Profiler.childMem[depth] = 0

	return prevDepth, collectgarbage("count"), debugprofilestop()
end

function Profiler.Finish(label, kind, prevDepth, startMem, start, ...)
	local elapsed = debugprofilestop() - start
	local memGrown = collectgarbage("count") - startMem
	local collected = memGrown < 0
	if collected then memGrown = 0 end
	local depth = prevDepth + 1
	local child = Profiler.child[depth] or 0
	local childMem = Profiler.childMem[depth] or 0
	Profiler.child[depth] = 0
	Profiler.childMem[depth] = 0
	local own = elapsed - child
	if own < 0 then own = 0 end
	local memOwn = memGrown - childMem
	if memOwn < 0 then memOwn = 0 end
	Profiler.depth = prevDepth
	if prevDepth > 0 then
		Profiler.child[prevDepth] = (Profiler.child[prevDepth] or 0) + elapsed
		Profiler.childMem[prevDepth] = (Profiler.childMem[prevDepth] or 0) + memGrown
	else
		Profiler.frameTotal = Profiler.frameTotal + elapsed
	end

	Profiler.Record(label, kind, elapsed, own, memGrown, memOwn, collected)
	Profiler.frameSelf[label] = (Profiler.frameSelf[label] or 0) + own

	return ...
end

function Profiler.Wrap(label, kind, fn)
	return function(...)
		if not Profiler.active or Profiler.internal then return fn(...) end
		local prevDepth, startMem, start = Profiler.Begin()

		return Profiler.Finish(label, kind, prevDepth, startMem, start, fn(...))
	end
end

Profiler.entryWrappers = sharedEntryWrappers

function D4.Profile(label, fn)
	if type(fn) ~= "function" or Profiler.entryWrappers[fn] then return fn end
	local wrapped = Profiler.Wrap(label, "entry", fn)
	Profiler.entryWrappers[wrapped] = true

	return wrapped
end

function D4.ProfileLap(label)
	local lap = Profiler.lap
	if lap ~= nil then
		Profiler.lap = nil
		Profiler.Finish(lap[1], "method", lap[2], lap[3], lap[4])
	end

	if label == nil or not Profiler.active or Profiler.internal then return end
	local prevDepth, startMem, start = Profiler.Begin()
	Profiler.lap = {label, prevDepth, startMem, start}
end

function D4.ProfileEvent(prefix, fn)
	if type(fn) ~= "function" or Profiler.entryWrappers[fn] then return fn end
	local wrapped = function(sel, event, ...)
		if not Profiler.active or Profiler.internal then return fn(sel, event, ...) end
		local label = prefix .. ":" .. tostring(event or "?")
		local prevDepth, startMem, start = Profiler.Begin()

		return Profiler.Finish(label, "entry", prevDepth, startMem, start, fn(sel, event, ...))
	end
	Profiler.entryWrappers[wrapped] = true

	return wrapped
end

Profiler.trace = {enabled = false, frames = setmetatable({}, {__mode = "k"}), scripts = setmetatable({}, {__mode = "k"}), cache = setmetatable({}, {__mode = "k"}), labels = setmetatable({}, {__mode = "k"}), variants = {}, realCreateFrame = CreateFrame, realHook = hooksecurefunc, realTimer = C_Timer}
Profiler.TRACE_MAX_VARIANTS = 8
Profiler.TRACE_MAX_TEXT = 24

function Profiler.FrameName(frame)
	if type(frame) ~= "table" or frame.GetName == nil then return nil end
	local ok, value = pcall(frame.GetName, frame)
	if ok and type(value) == "string" and value ~= "" and not (issecretvalue and issecretvalue(value)) then return value end

	return nil
end

function Profiler.FrameKey(frame, parent)
	if frame.GetParentKey then
		local ok, key = pcall(frame.GetParentKey, frame)
		if ok and type(key) == "string" and key ~= "" then return key end
	end

	if type(parent) ~= "table" then return nil end
	for key, value in pairs(parent) do
		if value == frame and type(key) == "string" then return key end
	end

	for key, value in pairs(parent) do
		if type(key) == "string" and type(value) == "table" and rawget(value, 0) == nil then
			local count = #value
			if count > 0 and count <= 200 then
				for i = 1, count do
					if rawget(value, i) == frame then return key .. "[" .. i .. "]" end
				end
			end
		end
	end

	return nil
end

function Profiler.FrameText(frame)
	if frame.GetText == nil then return nil end
	local ok, text = pcall(frame.GetText, frame)
	if not ok or (issecretvalue and issecretvalue(text)) or type(text) ~= "string" then return nil end
	text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("%s+", " ")
	text = strtrim and strtrim(text) or text
	if text == "" then return nil end
	if #text > Profiler.TRACE_MAX_TEXT then text = text:sub(1, Profiler.TRACE_MAX_TEXT):gsub("[\192-\255][\128-\191]*$", "") .. "~" end

	return text
end

function Profiler.FramePath(frame)
	local parts = {}
	local current = frame
	for _ = 1, 5 do
		local name = Profiler.FrameName(current)
		if name ~= nil then
			tinsert(parts, 1, name)
			break
		end

		local parent = nil
		if current.GetParent then
			local ok, value = pcall(current.GetParent, current)
			if ok and type(value) == "table" then parent = value end
		end

		local key = Profiler.FrameKey(current, parent)
		if key ~= nil or parts[1] ~= "?" then tinsert(parts, 1, key or "?") end
		if parent == nil then break end
		current = parent
	end

	return table.concat(parts, ".")
end

function Profiler.FrameLabel(tag, frame, script)
	local labels = Profiler.trace.labels[frame]
	if labels == nil then
		labels = {}
		Profiler.trace.labels[frame] = labels
	end

	local label = labels[script]
	if label ~= nil then return label end
	local objectType = "?"
	if frame.GetObjectType then
		local ok, value = pcall(frame.GetObjectType, frame)
		if ok and type(value) == "string" then objectType = value end
	end

	local path = Profiler.FramePath(frame)
	local base = tag .. " " .. objectType .. " " .. path .. " " .. tostring(script)
	label = base
	local last = path:match("[^%.]*$")
	if last == "?" or last:sub(-1) == "]" then
		local text = Profiler.FrameText(frame)
		if text ~= nil then
			local variants = Profiler.trace.variants[base]
			if variants == nil then
				variants = {count = 0}
				Profiler.trace.variants[base] = variants
			end

			if variants[text] or variants.count < Profiler.TRACE_MAX_VARIANTS then
				if not variants[text] then
					variants[text] = true
					variants.count = variants.count + 1
				end

				label = tag .. " " .. objectType .. " " .. path .. " \"" .. text .. "\" " .. tostring(script)
			end
		end
	end

	labels[script] = label

	return label
end

function Profiler.TraceWrap(tag, script, fn)
	local wrapped = function(sel, ...)
		if not Profiler.active or Profiler.internal or type(sel) ~= "table" then return fn(sel, ...) end
		local label = Profiler.FrameLabel(tag, sel, script)
		local prevDepth, startMem, start = Profiler.Begin()

		return Profiler.Finish(label, "entry", prevDepth, startMem, start, fn(sel, ...))
	end

	Profiler.entryWrappers[wrapped] = true

	return wrapped
end

function Profiler.TraceLabel(tag, frame, script)
	local name = nil
	if frame.GetName then
		local ok, value = pcall(frame.GetName, frame)
		if ok and type(value) == "string" then name = value end
	end

	if name == nil and frame.GetObjectType then
		local ok, value = pcall(frame.GetObjectType, frame)
		name = ok and type(value) == "string" and value or "?"
	end

	return tag .. " " .. tostring(name) .. " " .. tostring(script)
end

function Profiler.TraceHandler(tag, frame, script, fn)
	if type(fn) ~= "function" or Profiler.entryWrappers[fn] then return fn end
	if script ~= "OnEvent" and Profiler.FrameName(frame) == nil then
		local key = "\1" .. tag .. " " .. tostring(script)
		local cached = Profiler.trace.cache[fn]
		if cached and cached[1] == key then return cached[2] end
		local wrapped = Profiler.TraceWrap(tag, script, fn)
		Profiler.trace.cache[fn] = {key, wrapped}

		return wrapped
	end

	local label = Profiler.TraceLabel(tag, frame, script)
	local cached = Profiler.trace.cache[fn]
	if cached and cached[1] == label then return cached[2] end
	local wrapped = script == "OnEvent" and D4.ProfileEvent(label, fn) or D4.Profile(label, fn)
	Profiler.trace.cache[fn] = {label, wrapped}

	return wrapped
end

function Profiler.TraceSetScript(frame, script, fn, ...)
	local tag = Profiler.trace.frames[frame]
	if tag == nil or not Profiler.trace.enabled then return getmetatable(frame).__index.SetScript(frame, script, fn, ...) end
	local wrapped = Profiler.TraceHandler(tag, frame, script, fn)
	if wrapped ~= fn then
		local scripts = Profiler.trace.scripts[frame]
		if scripts == nil then
			scripts = {}
			Profiler.trace.scripts[frame] = scripts
		end

		scripts[script] = {fn, wrapped}
	end

	return getmetatable(frame).__index.SetScript(frame, script, wrapped, ...)
end

function Profiler.TraceHookScript(frame, script, fn, ...)
	local tag = Profiler.trace.frames[frame]
	if tag == nil or not Profiler.trace.enabled then return getmetatable(frame).__index.HookScript(frame, script, fn, ...) end

	return getmetatable(frame).__index.HookScript(frame, script, Profiler.TraceHandler(tag, frame, script, fn), ...)
end

function Profiler.TraceFrame(tag, frame, template)
	if type(frame) ~= "table" or not Profiler.trace.enabled then return frame end
	if type(template) == "string" and (template:find("Secure", 1, true) or template:find("Tooltip", 1, true)) then return frame end
	local meta = getmetatable(frame)
	if type(meta) ~= "table" or type(meta.__index) ~= "table" or type(meta.__index.SetScript) ~= "function" then return frame end
	Profiler.trace.frames[frame] = tag
	rawset(frame, "SetScript", Profiler.TraceSetScript)
	if type(meta.__index.HookScript) == "function" then rawset(frame, "HookScript", Profiler.TraceHookScript) end

	return frame
end

function Profiler.UntraceFrames()
	Profiler.trace.enabled = false
	for frame in pairs(Profiler.trace.frames) do
		if rawget(frame, "SetScript") == Profiler.TraceSetScript then rawset(frame, "SetScript", nil) end
		if rawget(frame, "HookScript") == Profiler.TraceHookScript then rawset(frame, "HookScript", nil) end
	end

	for frame, scripts in pairs(Profiler.trace.scripts) do
		for script, entry in pairs(scripts) do
			if not (InCombatLockdown and InCombatLockdown() and frame.IsProtected and frame:IsProtected()) and frame:GetScript(script) == entry[2] then frame:SetScript(script, entry[1]) end
		end
	end

	wipe(Profiler.trace.scripts)
	wipe(Profiler.trace.frames)
end

function D4.TraceEnv(tag)
	local trace = Profiler.trace
	local function TracedCreateFrame(frameType, name, parent, template, ...)
		local frame = trace.realCreateFrame(frameType, name, parent, template, ...)

		return Profiler.TraceFrame(tag, frame, template)
	end

	local function TracedHook(target, method, fn)
		if not trace.enabled then
			if fn == nil then return trace.realHook(target, method) end

			return trace.realHook(target, method, fn)
		end

		if fn == nil then return trace.realHook(target, D4.Profile(tag .. " hook " .. tostring(target), method)) end

		return trace.realHook(target, method, D4.Profile(tag .. " hook " .. tostring(method), fn))
	end

	local timer = setmetatable({
		After = function(delay, fn)
			if trace.enabled then fn = D4.Profile(format("%s timer After %.2gs", tag, tonumber(delay) or 0), fn) end

			return trace.realTimer.After(delay, fn)
		end,
		NewTicker = function(interval, fn, ...)
			if trace.enabled then fn = D4.Profile(format("%s timer Ticker %.2gs", tag, tonumber(interval) or 0), fn) end

			return trace.realTimer.NewTicker(interval, fn, ...)
		end,
		NewTimer = function(delay, fn)
			if trace.enabled then fn = D4.Profile(format("%s timer Timer %.2gs", tag, tonumber(delay) or 0), fn) end

			return trace.realTimer.NewTimer(delay, fn)
		end,
	}, {__index = trace.realTimer})

	return TracedHook, trace.realTimer and timer or nil, TracedCreateFrame
end

function D4.ProfileTable(name, tab)
	if type(name) ~= "string" or type(tab) ~= "table" then return end
	Profiler.tables[name] = tab
	if Profiler.active then Profiler.WrapTable(tab, name .. ".", {}, 1) end
end

function Profiler.IsPlainTable(value)
	if type(value) ~= "table" or value == Profiler or value == D4 then return false end
	if getmetatable(value) ~= nil then return false end
	if type(rawget(value, 0)) == "userdata" then return false end

	return true
end

function Profiler.HasFunctions(tab)
	local checked = 0
	for key, value in pairs(tab) do
		if type(key) == "string" and type(value) == "function" then return true end
		checked = checked + 1
		if checked >= 64 then return false end
	end

	return false
end

function Profiler.WrapAfter(label, origAfter)
	return function(self, delay, callback, from, ...)
		if Profiler.active and not Profiler.internal and type(callback) == "function" then
			callback = Profiler.Wrap("After:" .. tostring(from or "?"), "entry", callback)
		end

		if not Profiler.active or Profiler.internal then return origAfter(self, delay, callback, from, ...) end
		local prevDepth, startMem, start = Profiler.Begin()

		return Profiler.Finish(label, "method", prevDepth, startMem, start, origAfter(self, delay, callback, from, ...))
	end
end

function Profiler.WrapTable(tab, prefix, seen, depth)
	if seen[tab] then return end
	seen[tab] = true
	for key, value in pairs(tab) do
		if type(key) == "string" and not Profiler.skip[key] and not Profiler.skipLabels[prefix .. key] then
			if type(value) == "function" then
				local label = (tab == D4 and Profiler.libKeys[key]) and ("D4:" .. key) or (prefix .. key)
				local wrapped = (tab == D4 and key == "After") and Profiler.WrapAfter(label, value) or Profiler.Wrap(label, "method", value)
				tab[key] = wrapped
				tinsert(Profiler.originals, {tab, key, value, wrapped})
			elseif depth > 0 and not (tab == D4 and Profiler.skipTables[key]) and Profiler.IsPlainTable(value) and Profiler.HasFunctions(value) then
				Profiler.WrapTable(value, (tab == D4 and "" or prefix) .. key .. ".", seen, depth - 1)
			end
		end
	end
end

function Profiler.WrapFrameScript(frame, scriptName, label, isEvent)
	if type(frame) ~= "table" or type(frame.GetScript) ~= "function" or type(frame.SetScript) ~= "function" then return end
	local orig = frame:GetScript(scriptName)
	if type(orig) ~= "function" then return end
	local wrapped = isEvent and D4.ProfileEvent(label, orig) or Profiler.Wrap(label, "entry", orig)
	frame:SetScript(scriptName, wrapped)
	tinsert(Profiler.scriptOriginals, {frame, scriptName, orig, wrapped})
end

function Profiler.WrapMethods()
	if #Profiler.originals > 0 or #Profiler.scriptOriginals > 0 then return end
	local seen = {}
	Profiler.WrapTable(D4, (Profiler.options.prefix or addonName) .. ":", seen, 2)
	for name, tab in pairs(Profiler.tables) do
		if type(tab) == "table" and not seen[tab] then
			Profiler.WrapTable(tab, name .. ".", seen, 1)
		end
	end

	local reg = _G["D4_InstancePos"]
	if type(reg) == "table" then
		Profiler.WrapFrameScript(reg.driver, "OnUpdate", "instpos Driver OnUpdate", false)
		Profiler.WrapFrameScript(reg.groupTicker, "OnUpdate", "instpos GroupTicker OnUpdate", false)
		Profiler.WrapFrameScript(reg.groupFrame, "OnEvent", "instpos Group OnEvent", true)
		Profiler.WrapFrameScript(reg.motionFrame, "OnEvent", "instpos Motion OnEvent", true)
	end
end

function Profiler.UnwrapMethods()
	for i = #Profiler.scriptOriginals, 1, -1 do
		local entry = Profiler.scriptOriginals[i]
		if entry[1]:GetScript(entry[2]) == entry[4] then entry[1]:SetScript(entry[2], entry[3]) end
	end

	wipe(Profiler.scriptOriginals)

	for i = #Profiler.originals, 1, -1 do
		local entry = Profiler.originals[i]
		if entry[1][entry[2]] == entry[4] then entry[1][entry[2]] = entry[3] end
	end

	wipe(Profiler.originals)
end

function Profiler.GetAddonMemoryKB()
	if UpdateAddOnMemoryUsage == nil or GetAddOnMemoryUsage == nil then return nil end
	local ok = pcall(UpdateAddOnMemoryUsage)
	if not ok then return nil end
	local ok2, mem = pcall(GetAddOnMemoryUsage, addonName)
	if ok2 and type(mem) == "number" then return mem end

	return nil
end

function Profiler.GetAddonCpuMs()
	if GetCVar == nil or GetCVar("scriptProfile") ~= "1" then return nil end
	if UpdateAddOnCPUUsage == nil or GetAddOnCPUUsage == nil then return nil end
	local ok = pcall(UpdateAddOnCPUUsage)
	if not ok then return nil end
	local ok2, cpu = pcall(GetAddOnCPUUsage, addonName)
	if ok2 and type(cpu) == "number" then return cpu end

	return nil
end

Profiler.BLIZZARD_COUNTS = {"CountTimeOver1Ms", "CountTimeOver5Ms", "CountTimeOver10Ms", "CountTimeOver50Ms"}

function Profiler.CaptureBlizzardBase()
	local base = {}
	for _, name in ipairs(Profiler.BLIZZARD_COUNTS) do
		base[name] = Profiler.GetBlizzardMetric(name) or 0
	end

	Profiler.blizzardBase = base
end

function Profiler.GetBlizzardDelta(name)
	local value = Profiler.GetBlizzardMetric(name) or 0
	local base = Profiler.blizzardBase and Profiler.blizzardBase[name] or 0
	if value < base then return value end

	return value - base
end

function Profiler.MarkSelfCostFrame()
	Profiler.skipNextSpike = true
end

function Profiler.CountCache(name, hit)
	if not Profiler.active or name == nil then return end
	local entry = Profiler.caches[name]
	if entry == nil then
		entry = {hits = 0, misses = 0}
		Profiler.caches[name] = entry
	end

	if hit then
		entry.hits = entry.hits + 1
	else
		entry.misses = entry.misses + 1
	end
end

function Profiler.Percentile(samples, pct)
	if samples == nil or #samples == 0 then return 0 end
	local scratch = wipe(Profiler.pctScratch)
	for i = 1, #samples do
		scratch[i] = samples[i]
	end

	table.sort(scratch)
	local idx = math.max(1, math.min(#scratch, math.ceil(#scratch * pct)))

	return scratch[idx] or 0
end

function Profiler.GetBlizzardMetricFor(targetAddon, name)
	if C_AddOnProfiler == nil or C_AddOnProfiler.GetAddOnMetric == nil or Enum == nil or Enum.AddOnProfilerMetric == nil then return nil end
	local metric = Enum.AddOnProfilerMetric[name]
	if metric == nil then return nil end
	local ok, value = pcall(C_AddOnProfiler.GetAddOnMetric, targetAddon, metric)
	if ok and type(value) == "number" then return value end

	return nil
end

function Profiler.GetOverallBlizzardMetric(name)
	if C_AddOnProfiler == nil or C_AddOnProfiler.GetOverallMetric == nil or Enum == nil or Enum.AddOnProfilerMetric == nil then return nil end
	local metric = Enum.AddOnProfilerMetric[name]
	if metric == nil then return nil end
	local ok, value = pcall(C_AddOnProfiler.GetOverallMetric, metric)
	if ok and type(value) == "number" then return value end

	return nil
end

function Profiler.GetBlizzardMetric(name)
	return Profiler.GetBlizzardMetricFor(addonName, name)
end

function Profiler.GetStateKey()
	if type(Profiler.options.stateKey) == "function" then return tostring(Profiler.options.stateKey()) end
	local combat = InCombatLockdown ~= nil and InCombatLockdown() and "combat" or "idle"
	local inInst = IsInInstance ~= nil and select(1, IsInInstance())
	local place = inInst and "inst" or "world"
	local flags = {}
	if WorldMapFrame ~= nil and WorldMapFrame:IsShown() then tinsert(flags, "Map") end
	if type(Profiler.options.stateFlags) == "function" then Profiler.options.stateFlags(flags) end
	local open = #flags > 0 and table.concat(flags, "+") or "none"

	return format("%-6s %-5s ui:%s", combat, place, open)
end

function Profiler.SortTop(a, b)
	return a[2] > b[2]
end

function Profiler.SortWorst(a, b)
	return a.lua > b.lua
end

function Profiler.AddWorstFrame(entry)
	local list = Profiler.worstFrames
	if #list >= Profiler.worstMax and entry.lua <= list[#list].lua then return end
	tinsert(list, entry)
	table.sort(list, Profiler.SortWorst)
	if #list > Profiler.worstMax then list[#list] = nil end
end

function Profiler.PushHistory(total)
	local top = {}
	local limit = Profiler.historyTop
	for label, value in pairs(Profiler.frameSelf) do
		if #top < limit or value > top[#top][2] then
			tinsert(top, {label, value})
			table.sort(top, Profiler.SortTop)
			if #top > limit then top[#top] = nil end
		end
	end

	wipe(Profiler.frameSelf)
	Profiler.historyIndex = Profiler.historyIndex % Profiler.historySize + 1
	Profiler.history[Profiler.historyIndex] = {total = total, top = top}
	Profiler.historyCount = math.min(Profiler.historyCount + 1, Profiler.historySize)

	return top
end

function Profiler.GetHistory(age)
	if age < 0 or age >= Profiler.historyCount then return nil end
	local index = (Profiler.historyIndex - 1 - age) % Profiler.historySize + 1

	return Profiler.history[index]
end

function Profiler.FormatTop(top)
	if top == nil or #top == 0 then return "-" end
	local parts = {}
	for i = 1, math.min(4, #top) do
		tinsert(parts, format("%s %.2f", top[i][1], top[i][2]))
	end

	return table.concat(parts, ", ")
end

function Profiler.ReadSpikeCounters()
	return Profiler.GetBlizzardMetric("CountTimeOver1Ms"), Profiler.GetBlizzardMetric("CountTimeOver5Ms") or 0, Profiler.GetBlizzardMetric("CountTimeOver50Ms") or 0, Profiler.GetBlizzardMetric("PeakTime") or 0
end

function Profiler.CheckSpikes(key, dt, lua, top, prevHistory, gc)
	local over1 = Profiler.GetBlizzardMetric("CountTimeOver1Ms")
	if over1 == nil then return end
	local last = Profiler.spikeLast
	if last == nil then
		local _, over5, over50, peak = Profiler.ReadSpikeCounters()
		Profiler.spikeLast = {over1 = over1, over5 = over5, over50 = over50, peak = peak}

		return
	end

	if over1 == last.over1 then
		Profiler.skipNextSpike = false

		return
	end

	local _, over5, over50, peak = Profiler.ReadSpikeCounters()
	if Profiler.skipNextSpike then
		Profiler.skipNextSpike = false
		Profiler.spikeSelfSkipped = (Profiler.spikeSelfSkipped or 0) + 1
		last.over1, last.over5, last.over50, last.peak = over1, over5, over50, peak

		return
	end
	local level = ">1ms"
	if over50 > last.over50 then
		level = ">50ms"
	elseif over5 > last.over5 then
		level = ">5ms"
	end

	local prevLua = prevHistory and prevHistory.total or 0
	local measured = math.max(lua, prevLua)
	local now = GetTime()
	local spikes = Profiler.spikes
	if #spikes >= Profiler.spikeMax then table.remove(spikes, 1) end
	tinsert(spikes, {
		at = now - (Profiler.startedAt or now) + Profiler.elapsed,
		key = key,
		level = level,
		ms = dt * 1000,
		lua = lua,
		prevLua = prevLua,
		newPeak = peak > last.peak and peak or nil,
		unmeasured = measured < 0.5,
		gc = gc,
		top = Profiler.FormatTop(top),
		prevTop = Profiler.FormatTop(prevHistory and prevHistory.top),
	})
	Profiler.spikeTotal = (Profiler.spikeTotal or 0) + 1
	if measured < 0.5 then Profiler.spikeUnmeasured = (Profiler.spikeUnmeasured or 0) + 1 end
	last.over1, last.over5, last.over50, last.peak = over1, over5, over50, peak
end

function Profiler.OnUpdate(_, delta)
	if not Profiler.active then return end
	Profiler.internal = true
	Profiler.depth = 0
	local lua = Profiler.frameTotal
	Profiler.frameTotal = 0
	Profiler.frames = Profiler.frames + 1
	Profiler.frameSum = Profiler.frameSum + lua
	if lua > Profiler.framePeak then Profiler.framePeak = lua end
	local focusKey = Profiler.focusActive and "focus" or "idle"
	Profiler.focusFrames = Profiler.focusFrames or {}
	Profiler.focusSeconds = Profiler.focusSeconds or {}
	Profiler.focusFrames[focusKey] = (Profiler.focusFrames[focusKey] or 0) + 1
	Profiler.focusSeconds[focusKey] = (Profiler.focusSeconds[focusKey] or 0) + (delta or 0)

	local key = Profiler.GetStateKey()
	local state = Profiler.states[key]
	if state == nil then
		state = {key = key, frames = 0, time = 0, lua = 0, worst = 0, luaWorst = 0, alloc = 0, gc = 0, dtSamples = {}, luaSamples = {}, sampleIdx = 0}
		Profiler.states[key] = state
	end

	local memory = collectgarbage("count")
	local grown = Profiler.lastMemory and (memory - Profiler.lastMemory) or 0
	local collected = grown < 0
	Profiler.lastMemory = memory
	if grown > 0 then state.alloc = state.alloc + grown end
	if collected then state.gc = state.gc + 1 end
	local dt = delta or 0
	state.frames = state.frames + 1
	state.time = state.time + dt
	state.lua = state.lua + lua
	if dt > state.worst then state.worst = dt end
	if lua > state.luaWorst then state.luaWorst = lua end
	local sidx = state.sampleIdx % Profiler.stateSampleCap + 1
	state.sampleIdx = sidx
	state.dtSamples[sidx] = dt * 1000
	state.luaSamples[sidx] = lua

	local prevHistory = Profiler.GetHistory(0)
	local top = Profiler.PushHistory(lua)
	if lua >= 0.5 or #Profiler.worstFrames < Profiler.worstMax then
		local now = GetTime()
		Profiler.AddWorstFrame({
			at = now - (Profiler.startedAt or now) + Profiler.elapsed,
			key = key,
			ms = dt * 1000,
			lua = lua,
			gc = collected and format("gc %.0fKB", -grown) or format("+%.0fKB", grown),
			top = Profiler.FormatTop(top),
			prevLua = prevHistory and prevHistory.total or 0,
		})
	end

	local gcText = collected and format("gc -%.0fKB", -grown) or format("+%.0fKB", grown)
	Profiler.CheckSpikes(key, dt, lua, top, prevHistory, gcText)
	local options = Profiler.options
	if type(options.onFrame) == "function" then options.onFrame(state, dt, lua, key, Profiler.lastKey, gcText, top, prevHistory) end
	if type(options.focus) == "function" then Profiler.focusActive = options.focus() and true or false end
	Profiler.lastKey = key
	Profiler.internal = false
end

function Profiler.GetDuration()
	local duration = Profiler.elapsed
	if Profiler.startedAt ~= nil then duration = duration + GetTime() - Profiler.startedAt end

	return duration
end

function Profiler.Reset()
	Profiler.internal = true
	wipe(Profiler.stats)
	wipe(Profiler.frameSelf)
	wipe(Profiler.history)
	Profiler.focusFrames = {}
	Profiler.focusSeconds = {}
	Profiler.historyIndex = 0
	Profiler.historyCount = 0
	Profiler.frames = 0
	Profiler.frameSum = 0
	Profiler.framePeak = 0
	Profiler.frameTotal = 0
	Profiler.elapsed = 0
	wipe(Profiler.states)
	wipe(Profiler.worstFrames)
	wipe(Profiler.spikes)
	wipe(Profiler.caches)
	Profiler.spikeLast = nil
	Profiler.skipNextSpike = false
	Profiler.spikeSelfSkipped = 0
	Profiler.spikeTotal = 0
	Profiler.spikeUnmeasured = 0
	Profiler.lastKey = nil
	Profiler.lastMemory = collectgarbage("count")
	Profiler.startAddonMem = Profiler.GetAddonMemoryKB()
	Profiler.endAddonMem = Profiler.startAddonMem
	Profiler.startAddonCpu = Profiler.GetAddonCpuMs()
	Profiler.endAddonCpu = Profiler.startAddonCpu
	Profiler.CaptureBlizzardBase()
	if type(Profiler.options.onReset) == "function" then Profiler.options.onReset() end
	if Profiler.active then Profiler.startedAt = GetTime() end
	Profiler.internal = false
	Profiler.Refresh()
end

function Profiler.Start()
	Profiler.DB()["PROFILERACTIVE"] = true
	if Profiler.active then return end
	Profiler.internal = true
	Profiler.trace.enabled = true
	Profiler.WrapMethods()
	wipe(Profiler.frameSelf)
	Profiler.depth = 0
	Profiler.frameTotal = 0
	Profiler.spikeLast = nil
	Profiler.lastMemory = collectgarbage("count")
	if Profiler.startAddonMem == nil then Profiler.startAddonMem = Profiler.GetAddonMemoryKB() end
	if Profiler.startAddonCpu == nil then Profiler.startAddonCpu = Profiler.GetAddonCpuMs() end
	if Profiler.blizzardBase == nil then Profiler.CaptureBlizzardBase() end
	Profiler.startedAt = GetTime()
	Profiler.active = true
	Profiler.internal = false
	Profiler.Calibrate()
	Profiler.internal = true
	if Profiler.ticker == nil then
		Profiler.ticker = CreateFrame("Frame")
		Profiler.ticker:SetScript("OnUpdate", Profiler.OnUpdate)
	end

	Profiler.ticker:Show()
	Profiler.internal = false
	Profiler.Refresh()
end

function Profiler.Stop()
	Profiler.DB()["PROFILERACTIVE"] = nil
	if not Profiler.active then return end
	Profiler.internal = true
	Profiler.active = false
	Profiler.elapsed = Profiler.elapsed + GetTime() - (Profiler.startedAt or GetTime())
	Profiler.startedAt = nil
	Profiler.depth = 0
	Profiler.endAddonMem = Profiler.GetAddonMemoryKB()
	Profiler.endAddonCpu = Profiler.GetAddonCpuMs()
	if Profiler.ticker ~= nil then Profiler.ticker:Hide() end
	Profiler.UnwrapMethods()
	Profiler.UntraceFrames()
	Profiler.internal = false
	Profiler.Refresh()
end

function Profiler.GetSorted(sortKey)
	local list = {}
	local sum = 0
	for _, stat in pairs(Profiler.stats) do
		tinsert(list, stat)
		sum = sum + stat.self
	end

	local key = sortKey or Profiler.sortKey
	table.sort(
		list,
		function(a, b)
			local va, vb
			if key == "avg" then
				va, vb = a.total / a.calls, b.total / b.calls
			elseif key == "label" then
				return a.label < b.label
			else
				va, vb = a[key], b[key]
			end

			if va == vb then return a.label < b.label end

			return va > vb
		end
	)

	return list, sum
end

function Profiler.GetMetadata(name, field)
	if C_AddOns and C_AddOns.GetAddOnMetadata then return C_AddOns.GetAddOnMetadata(name, field) end
	if GetAddOnMetadata then return GetAddOnMetadata(name, field) end
end

function Profiler.FormatMs(value)
	if value >= 100 then return format("%.0f", value) end
	if value >= 10 then return format("%.1f", value) end

	return format("%.3f", value)
end

function Profiler.SettingsLines(lines)
	local db = Profiler.DB()
	local keys = {}
	for key, value in pairs(db) do
		local kind = type(value)
		if type(key) == "string" and key ~= "PROFILEREPORT" and (kind == "boolean" or kind == "number" or (kind == "string" and #value <= 32)) then tinsert(keys, key) end
	end

	table.sort(keys)
	local line = {}
	for _, key in ipairs(keys) do
		tinsert(line, key .. "=" .. tostring(db[key]))
		if #line == 6 then
			tinsert(lines, "  " .. table.concat(line, ", "))
			line = {}
		end
	end

	if #line > 0 then tinsert(lines, "  " .. table.concat(line, ", ")) end
	if type(Profiler.options.settingsLines) == "function" then Profiler.options.settingsLines(lines) end
end

function Profiler.AddonSummary()
	local count = C_AddOns and C_AddOns.GetNumAddOns and C_AddOns.GetNumAddOns() or GetNumAddOns and GetNumAddOns() or 0
	local isLoaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
	local getInfo = C_AddOns and C_AddOns.GetAddOnInfo or GetAddOnInfo
	local notableSet = {
		MapUtils = true,
		Baganator = true,
		TrainerSpells = true,
		OpenMap = true,
		MoveAny = true,
		Plater = true,
		ElvUI = true,
		Details = true,
		WeakAuras = true,
		Questie = true,
		DaylightUI = true,
	}
	local notable = {}
	local loaded = 0
	for index = 1, count do
		local name = getInfo and getInfo(index)
		if name ~= nil and isLoaded and isLoaded(index) then
			loaded = loaded + 1
			if notableSet[name] then
				local ver = Profiler.GetMetadata(name, "Version")
				tinsert(notable, ver and ver ~= "" and (name .. " " .. ver) or name)
			end
		end
	end

	table.sort(notable)

	return loaded, #notable > 0 and table.concat(notable, ", ") or "none"
end

function Profiler.FormatStatRow(stat, duration, selfSum)
	local cps = duration > 0 and (stat.calls / duration) or 0
	local mps = duration > 0 and (stat.self / duration) or 0
	local pct = selfSum > 0 and (stat.self / selfSum * 100) or 0
	local tag = stat.kind == "entry" and "*" or " "

	local kbs = duration > 0 and ((stat.kb or 0) / duration) or 0

	return format("%s %-38s %7d %6.1f/s %9.2f %9.2f %6.2fms/s %7.3f %7.2f %5.1f%% %9.1f %7.2f", tag, stat.label, stat.calls, cps, stat.total, stat.self, mps, stat.total / stat.calls, stat.peak, pct, stat.kb or 0, kbs)
end

function Profiler.LoadTraceLines(lines)
	local trace = D4.LoadTrace
	if type(trace) ~= "table" or #trace.marks == 0 then return end
	tinsert(lines, "")
	tinsert(lines, "Load phase (since this reload/login; ms since previous mark | KB since previous mark | Blizzard peak / >1ms / >5ms / >50ms at mark):")
	local prev = nil
	for _, mark in ipairs(trace.marks) do
		local b = mark.blizzard or {}
		local delta = prev and (mark.time - prev.time) or 0
		local kb = prev and (mark.mem - prev.mem) or 0
		tinsert(lines, format("  %-24s %9.1f ms %+9.0f KB   peak %6.2f  >1:%d >5:%d >50:%d", mark.name, delta, kb, b.PeakTime or 0, b.CountTimeOver1Ms or 0, b.CountTimeOver5Ms or 0, b.CountTimeOver50Ms or 0))
		prev = mark
	end

	local first, last = trace.marks[1], nil
	for _, mark in ipairs(trace.marks) do
		if mark.name == "ADDON_LOADED" then last = mark end
	end

	if last then tinsert(lines, format("  File execution total (boot -> ADDON_LOADED): %.1f ms, %+.0f KB", last.time - first.time, last.mem - first.mem)) end
	if trace.segments and #trace.segments > 0 then
		tinsert(lines, format("Slowest load segments (between new addon-table keys, %d keys, top %d; covers the files that ran until the key was set):", trace.keyCount or 0, #trace.segments))
		for _, seg in ipairs(trace.segments) do
			tinsert(lines, format("  %8.2f ms %+8.0f KB   %s -> %s", seg.ms, seg.kb, seg.from, seg.to))
		end
	end
end

function Profiler.LibLines(lines, list, duration, selfSum)
	local calls, total, selfMs, kb, count = 0, 0, 0, 0, 0
	local top = {}
	for _, stat in ipairs(list) do
		if stat.label:sub(1, 3) == "D4:" then
			count = count + 1
			calls = calls + stat.calls
			selfMs = selfMs + stat.self
			total = total + stat.total
			kb = kb + (stat.kb or 0)
			if #top < 10 then tinsert(top, stat) end
		end
	end

	if count == 0 then return end
	tinsert(lines, "")
	tinsert(lines, format("D4Lib share (labels D4:*): %d functions, %d calls, self %.2f ms (%.1f%% of measured, %.3f ms/s), %.1f KB allocated", count, calls, selfMs, selfSum > 0 and selfMs / selfSum * 100 or 0, duration > 0 and selfMs / duration or 0, kb))
	for _, stat in ipairs(top) do
		tinsert(lines, Profiler.FormatStatRow(stat, duration, selfSum))
	end
end

function Profiler.FocusSection(lines, label, prefix)
	local selfKey, callsKey, totalKey, peakKey = prefix .. "Self", prefix .. "Calls", prefix .. "Total", prefix .. "Peak"
	local list = {}
	for _, stat in pairs(Profiler.stats) do
		if (stat[selfKey] or 0) > 0 then tinsert(list, stat) end
	end

	if #list == 0 then return end
	table.sort(list, function(a, b) return a[selfKey] > b[selfKey] end)
	local duration = Profiler.GetDuration()
	local frames = Profiler.focusFrames and Profiler.focusFrames[prefix] or 0
	local seconds = Profiler.focusSeconds and Profiler.focusSeconds[prefix] or 0
	local selfSum = 0
	for _, stat in ipairs(list) do
		selfSum = selfSum + stat[selfKey]
	end

	tinsert(lines, "")
	tinsert(lines, format("Top functions while %s by self ms (%d frames, %.1f s, %.3f ms/frame, %.2f ms/s; calls / total / self / avg / peak / self ms/s):", tostring(label), frames, seconds, frames > 0 and selfSum / frames or 0, seconds > 0 and selfSum / seconds or 0))
	for i = 1, math.min(15, #list) do
		local stat = list[i]
		local calls = stat[callsKey] or 0
		tinsert(lines, format("  %-38s %7d %9.2f %9.2f %7.3f %7.2f %7.3f", stat.label, calls, stat[totalKey] or 0, stat[selfKey], calls > 0 and (stat[totalKey] or 0) / calls or 0, stat[peakKey] or 0, seconds > 0 and stat[selfKey] / seconds or (duration > 0 and stat[selfKey] / duration or 0)))
	end
end

function Profiler.EventAuditLines(lines, entries, duration)
	local events = {}
	for _, stat in ipairs(entries) do
		if stat.label:find(":", 1, true) ~= nil then
			local cps = duration > 0 and (stat.calls / duration) or 0
			local idleCalls = stat.idleCalls or 0
			if stat.calls >= 50 or cps >= 2 or idleCalls >= 20 then tinsert(events, stat) end
		end
	end

	if #events == 0 then return end
	table.sort(events, function(a, b)
		if a.calls ~= b.calls then return a.calls > b.calls end

		return a.self > b.self
	end)
	tinsert(lines, "")
	tinsert(lines, format("Hot events (ProfileEvent, %d flagged >=50 calls or >=2/s or >=20 idle; calls / calls/s / idle / self ms / peak ms / KB):", #events))
	for i = 1, math.min(25, #events) do
		local stat = events[i]
		local cps = duration > 0 and (stat.calls / duration) or 0
		local idleCalls = stat.idleCalls or 0
		local flag = (idleCalls >= 20 and idleCalls >= stat.calls * 0.5) and " IDLE!" or ""
		tinsert(lines, format("  %-42s %7d %6.1f/s %7d %8.2f %7.2f %8.1f%s", stat.label:sub(1, 42), stat.calls, cps, idleCalls, stat.self, stat.peak, stat.kb or 0, flag))
	end
end

function Profiler.FocusLines(lines)
	if type(Profiler.options.focus) ~= "function" then return end
	Profiler.FocusSection(lines, Profiler.options.focusLabel or "focused", "focus")
	Profiler.FocusSection(lines, Profiler.options.idleLabel or "not focused", "idle")
end

function Profiler.Calibrate()
	if Profiler.callOverhead ~= nil then return end
	local label = "__D4ProfilerCalibrate"
	local noop = function() end
	local wrapped = Profiler.Wrap(label, "method", noop)
	local frameTotal, frameSelf = Profiler.frameTotal, Profiler.frameSelf[label]
	local count = 2000
	local start = debugprofilestop()
	for _ = 1, count do
		noop()
	end

	local plain = debugprofilestop() - start
	start = debugprofilestop()
	for _ = 1, count do
		wrapped()
	end

	local timed = debugprofilestop() - start
	Profiler.stats[label] = nil
	Profiler.frameSelf[label] = frameSelf
	Profiler.frameTotal = frameTotal
	Profiler.callOverhead = math.max(0, (timed - plain) / count)
end

function Profiler.OverheadLine(lines, duration, selfSum)
	if Profiler.callOverhead == nil then return end
	local calls = 0
	for _, stat in pairs(Profiler.stats) do
		calls = calls + stat.calls
	end

	local overhead = calls * Profiler.callOverhead
	local real = math.max(0, selfSum - overhead)
	tinsert(lines, format("Profiler overhead (estimate): %.2f us per wrapped call x %d calls = %.2f ms (%.2f ms/s) | Addon Lua without profiler ~%.2f ms (%.2f ms/s, %.3f ms/frame)", Profiler.callOverhead * 1000, calls, overhead, duration > 0 and overhead / duration or 0, real, duration > 0 and real / duration or 0, Profiler.frames > 0 and real / Profiler.frames or 0))
end

function Profiler.CacheLines(lines)
	if next(Profiler.caches) == nil then return end
	local list = {}
	for name, entry in pairs(Profiler.caches) do
		tinsert(list, {name = name, hits = entry.hits, misses = entry.misses})
	end

	table.sort(list, function(a, b) return a.name < b.name end)
	tinsert(lines, "")
	tinsert(lines, "Cache stats (hits / misses / hit%):")
	for _, entry in ipairs(list) do
		local total = entry.hits + entry.misses
		local pct = total > 0 and (entry.hits * 100 / total) or 0
		tinsert(lines, format("  %-36s %6d / %6d (%5.1f%%)", entry.name, entry.hits, entry.misses, pct))
	end
end

function Profiler.TopAddonsLines(lines)
	if C_AddOnProfiler == nil or C_AddOnProfiler.GetAddOnMetric == nil or Enum == nil or Enum.AddOnProfilerMetric == nil then return end
	local count = C_AddOns and C_AddOns.GetNumAddOns and C_AddOns.GetNumAddOns() or GetNumAddOns and GetNumAddOns() or 0
	local isLoaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
	local getInfo = C_AddOns and C_AddOns.GetAddOnInfo or GetAddOnInfo
	if count == 0 or isLoaded == nil or getInfo == nil then return end
	local list = {}
	local ownRow = nil
	for index = 1, count do
		local name = getInfo(index)
		if name ~= nil and isLoaded(index) then
			local recent = Profiler.GetBlizzardMetricFor(name, "RecentAverageTime") or 0
			local session = Profiler.GetBlizzardMetricFor(name, "SessionAverageTime") or 0
			local peak = Profiler.GetBlizzardMetricFor(name, "PeakTime") or 0
			local over1 = Profiler.GetBlizzardMetricFor(name, "CountTimeOver1Ms") or 0
			local over5 = Profiler.GetBlizzardMetricFor(name, "CountTimeOver5Ms") or 0
			local over50 = Profiler.GetBlizzardMetricFor(name, "CountTimeOver50Ms") or 0
			if recent > 0 or session > 0 or peak > 0 or name == addonName then
				local row = {name = name, recent = recent, session = session, peak = peak, over1 = over1, over5 = over5, over50 = over50}
				tinsert(list, row)
				if name == addonName then ownRow = row end
			end
		end
	end

	if #list == 0 then return end
	table.sort(list, function(a, b)
		if a.recent ~= b.recent then return a.recent > b.recent end
		if a.session ~= b.session then return a.session > b.session end

		return a.peak > b.peak
	end)

	local oSession = Profiler.GetOverallBlizzardMetric("SessionAverageTime")
	local oRecent = Profiler.GetOverallBlizzardMetric("RecentAverageTime")
	local oPeak = Profiler.GetOverallBlizzardMetric("PeakTime")
	tinsert(lines, "")
	if oSession ~= nil or oRecent ~= nil then
		tinsert(lines, format("Top addons via C_AddOnProfiler (overall: session %.3f ms, recent %.3f ms, peak %.2f ms):", oSession or 0, oRecent or 0, oPeak or 0))
	else
		tinsert(lines, "Top addons via C_AddOnProfiler:")
	end

	tinsert(lines, "  Addon                         Recent ms  Session ms   Peak ms   >1ms   >5ms  >50ms")
	local ownShown = false
	for i = 1, math.min(10, #list) do
		local r = list[i]
		if r.name == addonName then ownShown = true end
		tinsert(lines, format("  %-28s %10.3f %11.3f %9.2f %6d %6d %6d", r.name:sub(1, 28), r.recent, r.session, r.peak, r.over1, r.over5, r.over50))
	end

	if ownRow ~= nil and not ownShown then
		tinsert(lines, format("  %-28s %10.3f %11.3f %9.2f %6d %6d %6d", ownRow.name:sub(1, 28), ownRow.recent, ownRow.session, ownRow.peak, ownRow.over1, ownRow.over5, ownRow.over50))
	end
end

function Profiler.SpikeLines(lines)
	if (Profiler.spikeTotal == nil or Profiler.spikeTotal == 0) and (Profiler.spikeSelfSkipped or 0) == 0 then return end
	tinsert(lines, "")
	local skippedNote = (Profiler.spikeSelfSkipped or 0) > 0 and format(", %d profiler-sampled frames skipped", Profiler.spikeSelfSkipped) or ""
	tinsert(lines, format("Blizzard spike frames during this run (%d total, %d with < 0.5 ms measured addon Lua = unwrapped code/libs/XML/C side%s; last %d):", Profiler.spikeTotal or 0, Profiler.spikeUnmeasured or 0, skippedNote, #Profiler.spikes))
	if #Profiler.spikes == 0 then return end
	tinsert(lines, "  time | level | frame ms | addon lua this/prev frame | Lua heap change (gc = collection ran) | top this frame || top prev frame")
	for _, spike in ipairs(Profiler.spikes) do
		local peak = spike.newPeak and format(" NEW PEAK %.2f", spike.newPeak) or ""
		local flag = spike.unmeasured and " UNMEASURED" or ""
		tinsert(lines, format("  %6.1fs %-5s %-24s %6.1fms  lua %5.2f/%5.2f %s%s%s  %s || %s", spike.at, spike.level, spike.key, spike.ms, spike.lua, spike.prevLua, spike.gc or "", flag, peak, spike.top, spike.prevTop))
	end
end

function Profiler.BuildReport()
	Profiler.internal = true
	local duration = Profiler.GetDuration()
	local list, selfSum = Profiler.GetSorted("self")
	local width, height = 0, 0
	if GetPhysicalScreenSize then width, height = GetPhysicalScreenSize() end
	local uiScale = UIParent and UIParent:GetEffectiveScale() or 1
	local info = type(Profiler.options.headerInfo) == "function" and Profiler.options.headerInfo() or ("Client: " .. tostring(D4.GetWoWBuild and D4:GetWoWBuild() or "?"))
	local build, buildNum = "?", "?"
	if GetBuildInfo then build, buildNum = GetBuildInfo() end
	local taintLog = GetCVar and GetCVar("taintLog") or "?"
	local scriptProf = GetCVar and GetCVar("scriptProfile") or "?"
	local loadedCount, notableAddons = Profiler.AddonSummary()
	local curAddonMem = Profiler.active and Profiler.GetAddonMemoryKB() or Profiler.endAddonMem
	local curAddonCpu = Profiler.active and Profiler.GetAddonCpuMs() or Profiler.endAddonCpu
	local lines = {
		Profiler.GetTitle() .. " Profiler Report " .. (date and date("%Y-%m-%d %H:%M:%S") or ""),
		format("Version: %s | %s | Build: %s (%s) | Screen: %dx%d (scale %.2f)", tostring(Profiler.GetMetadata(addonName, "Version") or "?"), tostring(info), tostring(build), tostring(buildNum), width or 0, height or 0, uiScale),
		format("CVars: taintLog=%s, scriptProfile=%s | Loaded addons: %d (notable: %s)", tostring(taintLog), tostring(scriptProf), loadedCount, notableAddons),
	}

	local msPerSec = duration > 0 and (selfSum / duration) or 0
	local cpuPct = msPerSec / 10
	local avgFrame = Profiler.frames > 0 and (Profiler.frameSum / Profiler.frames) or 0
	local avgFps = duration > 0 and (Profiler.frames / duration) or 0
	tinsert(lines, format("Duration: %.1f s | Frames: %d (%.1f fps) | Measured Lua: %.2f ms (%.2f ms/s = ~%.2f%% CPU) | Per frame: avg %.3f ms, peak %.2f ms", duration, Profiler.frames, avgFps, selfSum, msPerSec, cpuPct, avgFrame, Profiler.framePeak))
	Profiler.OverheadLine(lines, duration, selfSum)

	local memLine = format("Lua total mem: %.1f MB", collectgarbage("count") / 1024)
	if curAddonMem ~= nil then
		local delta = Profiler.startAddonMem ~= nil and (curAddonMem - Profiler.startAddonMem) or 0
		local rate = duration > 0 and (delta / duration) or 0
		memLine = memLine .. format(" | %s mem: %.0f KB (delta %+.0f KB, %+.1f KB/s)", Profiler.GetTitle(), curAddonMem, delta, rate)
	end

	local unaccountedLine = nil
	if curAddonCpu ~= nil and Profiler.startAddonCpu ~= nil then
		local cpuDelta = curAddonCpu - Profiler.startAddonCpu
		local cpuRate = duration > 0 and (cpuDelta / duration) or 0
		memLine = memLine .. format(" | GetAddOnCPUUsage: %.1f ms (%.2f ms/s = %.2f%%)", cpuDelta, cpuRate, cpuRate / 10)
		if cpuDelta >= 1 then
			local gap = math.max(0, cpuDelta - selfSum)
			local gapPct = gap / cpuDelta * 100
			unaccountedLine = format("Unaccounted CPU (unwrapped scripts / C-dispatch): %.1f ms (%.1f%% of GetAddOnCPUUsage)", gap, gapPct)
		end
	end

	tinsert(lines, memLine)
	if unaccountedLine ~= nil then tinsert(lines, unaccountedLine) end

	local bRecent = Profiler.GetBlizzardMetric("RecentAverageTime")
	local bSession = Profiler.GetBlizzardMetric("SessionAverageTime")
	local bEnc = Profiler.GetBlizzardMetric("EncounterAverageTime")
	local bPeak = Profiler.GetBlizzardMetric("PeakTime")
	if bRecent ~= nil or bSession ~= nil then
		local over1 = Profiler.GetBlizzardMetric("CountTimeOver1Ms") or 0
		local over5 = Profiler.GetBlizzardMetric("CountTimeOver5Ms") or 0
		local over10 = Profiler.GetBlizzardMetric("CountTimeOver10Ms") or 0
		local over50 = Profiler.GetBlizzardMetric("CountTimeOver50Ms") or 0
		tinsert(lines, format("Blizzard C_AddOnProfiler: session %.3f ms, recent %.3f ms, encounter %.3f ms, peak %.2f ms | session totals >1ms:%d >5ms:%d >10ms:%d >50ms:%d", bSession or 0, bRecent or 0, bEnc or 0, bPeak or 0, over1, over5, over10, over50))
		tinsert(lines, format("Blizzard frames over threshold during this run: >1ms:%d >5ms:%d >10ms:%d >50ms:%d", Profiler.GetBlizzardDelta("CountTimeOver1Ms"), Profiler.GetBlizzardDelta("CountTimeOver5Ms"), Profiler.GetBlizzardDelta("CountTimeOver10Ms"), Profiler.GetBlizzardDelta("CountTimeOver50Ms")))
	end

	tinsert(lines, "")
	tinsert(lines, "States (frames / fps / frame ms / frame p95 / lua avg / lua p95 / lua peak / CPU% / KB/frame / gc" .. (Profiler.options.stateHeader and (" / " .. Profiler.options.stateHeader) or "") .. "):")
	local stateList = {}
	for _, state in pairs(Profiler.states) do
		tinsert(stateList, state)
	end

	table.sort(stateList, function(a, b) return a.time > b.time end)
	for _, state in ipairs(stateList) do
		local avgMs = state.frames > 0 and (state.time / state.frames * 1000) or 0
		local fps = avgMs > 0 and (1000 / avgMs) or 0
		local frameP95 = Profiler.Percentile(state.dtSamples, 0.95)
		local luaAvg = state.frames > 0 and (state.lua / state.frames) or 0
		local luaP95 = Profiler.Percentile(state.luaSamples, 0.95)
		local stateCpu = state.time > 0 and (state.lua / (state.time * 10)) or 0
		local kbFrame = state.frames > 0 and (state.alloc / state.frames) or 0
		local extra = type(Profiler.options.stateColumns) == "function" and Profiler.options.stateColumns(state) or ""
		tinsert(lines, format("  %-30s %6d %5.0f %6.2f %6.2f %7.3f %6.2f %7.2f %5.2f%% %7.1f %4d %s", state.key, state.frames, fps, avgMs, frameP95, luaAvg, luaP95, state.luaWorst, stateCpu, kbFrame, state.gc, extra))
	end

	local entries = {}
	local methods = {}
	for _, stat in ipairs(list) do
		if stat.kind == "entry" then
			tinsert(entries, stat)
		else
			tinsert(methods, stat)
		end
	end

	local colHeader = "  Label                                    Calls   Calls/s   Total ms   Self ms    Self/s   Avg ms Peak ms  Self%   Self KB    KB/s"
	tinsert(lines, "")
	tinsert(lines, format("Entry points (* = OnUpdate/OnEvent/Ticker/Hook/After, %d total, sorted by Self ms):", #entries))
	tinsert(lines, colHeader)
	for i = 1, math.min(Profiler.reportMaxMethods, #entries) do
		tinsert(lines, Profiler.FormatStatRow(entries[i], duration, selfSum))
	end

	tinsert(lines, "")
	tinsert(lines, format("Methods (%d measured, top %d by Self ms):", #methods, math.min(Profiler.reportMaxMethods, #methods)))
	tinsert(lines, colHeader)
	for i = 1, math.min(Profiler.reportMaxMethods, #methods) do
		tinsert(lines, Profiler.FormatStatRow(methods[i], duration, selfSum))
	end

	local byTotal = Profiler.GetSorted("total")
	tinsert(lines, "")
	tinsert(lines, format("Top %d by Total (inclusive) ms:", math.min(Profiler.reportMaxTotal, #byTotal)))
	tinsert(lines, colHeader)
	for i = 1, math.min(Profiler.reportMaxTotal, #byTotal) do
		tinsert(lines, Profiler.FormatStatRow(byTotal[i], duration, selfSum))
	end

	local byCalls = Profiler.GetSorted("calls")
	tinsert(lines, "")
	tinsert(lines, format("Top %d by Call count:", math.min(Profiler.reportMaxCalls, #byCalls)))
	tinsert(lines, colHeader)
	for i = 1, math.min(Profiler.reportMaxCalls, #byCalls) do
		tinsert(lines, Profiler.FormatStatRow(byCalls[i], duration, selfSum))
	end

	local byKb = Profiler.GetSorted("kb")
	tinsert(lines, "")
	tinsert(lines, format("Top %d by allocated memory (Self KB, excludes calls during which a GC step ran):", math.min(Profiler.reportMaxTotal, #byKb)))
	tinsert(lines, colHeader)
	for i = 1, math.min(Profiler.reportMaxTotal, #byKb) do
		if (byKb[i].kb or 0) <= 0 then break end
		tinsert(lines, Profiler.FormatStatRow(byKb[i], duration, selfSum))
	end

	Profiler.LibLines(lines, list, duration, selfSum)
	Profiler.EventAuditLines(lines, entries, duration)
	Profiler.FocusLines(lines)
	if type(Profiler.options.reportLines) == "function" then Profiler.options.reportLines(lines, Profiler, duration) end
	Profiler.CacheLines(lines)
	Profiler.TopAddonsLines(lines)
	Profiler.SpikeLines(lines)
	if #Profiler.worstFrames > 0 then
		tinsert(lines, "")
		tinsert(lines, format("Worst addon Lua frames (top %d): time | state | frame ms | addon lua ms | mem | top self ms", #Profiler.worstFrames))
		for _, entry in ipairs(Profiler.worstFrames) do
			tinsert(lines, format("  %6.1fs %-26s %6.1fms  lua %6.2fms  %-9s  %s", entry.at, entry.key, entry.ms, entry.lua, entry.gc or "", entry.top ~= "" and entry.top or "-"))
		end
	end

	Profiler.LoadTraceLines(lines)
	tinsert(lines, "")
	tinsert(lines, Profiler.GetTitle() .. " settings:")
	local settingsStart = #lines
	Profiler.SettingsLines(lines)
	if #lines == settingsStart then tinsert(lines, "  (no simple settings stored)") end
	tinsert(lines, "")
	tinsert(lines, format("--- END OF %s PROFILER REPORT (%d lines) ---", Profiler.GetTitle(), #lines + 1))
	Profiler.internal = false

	return table.concat(lines, "\n"), lines
end

function Profiler.RestorePosition(window, key)
	window.positionKey = key
	local db = Profiler.DB()
	local saved = type(db["PROFILERPOS"]) == "table" and db["PROFILERPOS"][key]
	if type(saved) ~= "table" or saved[1] == nil then return end
	window:ClearAllPoints()
	window:SetPoint(saved[1], UIParent, saved[2], saved[3], saved[4])
end

function Profiler.SavePosition(window)
	if window.positionKey == nil then return end
	local db = Profiler.DB()
	local point, _, relativePoint, x, y = window:GetPoint(1)
	if point == nil then return end
	db["PROFILERPOS"] = type(db["PROFILERPOS"]) == "table" and db["PROFILERPOS"] or {}
	local saved = db["PROFILERPOS"][window.positionKey]
	if saved and saved[1] == point and saved[2] == relativePoint and saved[3] == x and saved[4] == y then return end
	db["PROFILERPOS"][window.positionKey] = {point, relativePoint, x, y}
end

Profiler.columns = {
	{key = "label", title = "Function", width = 230, justify = "LEFT"},
	{key = "calls", title = "Calls", width = 54},
	{key = "total", title = "Total ms", width = 64},
	{key = "self", title = "Self ms", width = 64},
	{key = "avg", title = "Avg ms", width = 56},
	{key = "peak", title = "Peak ms", width = 56},
	{key = "pct", title = "Self %", width = 50},
}

function Profiler.CreateButton(parent, label, width, onClick)
	local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	button:SetSize(width, 22)
	button:SetText(label)
	button:SetScript("OnClick", onClick)

	return button
end

function Profiler.CreateRow(parent, index)
	local row = CreateFrame("Frame", nil, parent)
	row:SetHeight(Profiler.rowHeight)
	row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -Profiler.rowsTop - (index - 1) * Profiler.rowHeight)
	row:SetPoint("RIGHT", parent, "RIGHT", 0, 0)
	if index % 2 == 0 then
		row.bg = row:CreateTexture(nil, "BACKGROUND")
		row.bg:SetAllPoints()
		row.bg:SetColorTexture(1, 1, 1, 0.05)
	end

	row.bar = row:CreateTexture(nil, "BORDER")
	row.bar:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -1)
	row.bar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 1)
	row.bar:SetWidth(1)

	row.cells = {}
	local x = 0
	for i, column in ipairs(Profiler.columns) do
		local cell = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		cell:SetPoint("LEFT", row, "LEFT", x + 2, 0)
		cell:SetWidth(column.width - 4)
		cell:SetJustifyH(column.justify or "RIGHT")
		cell:SetWordWrap(false)
		row.cells[i] = cell
		x = x + column.width
	end

	return row
end

function Profiler.GetFrameColor(total)
	if total < 1 then return 0.25, 0.8, 0.25 end
	if total < 5 then return 1, 0.82, 0 end
	if total < Profiler.budget then return 1, 0.5, 0 end

	return 1, 0.15, 0.15
end

function Profiler.GetGraphScale()
	local highest = 0
	for age = 0, Profiler.historyCount - 1 do
		local entry = Profiler.GetHistory(age)
		if entry ~= nil and entry.total > highest then highest = entry.total end
	end

	for _, scale in ipairs(Profiler.graphScales) do
		if highest <= scale then return scale end
	end

	return Profiler.graphScales[#Profiler.graphScales]
end

function Profiler.GetHoverIndex(graph)
	local left = graph:GetLeft()
	if left == nil then return nil end
	local x = GetCursorPosition() / graph:GetEffectiveScale() - left
	local index = math.floor(x / Profiler.barWidth) + 1
	if index < 1 or index > Profiler.historySize then return nil end

	return index
end

function Profiler.UpdateGraphHover(graph)
	if not graph.hovering then return end
	local index = Profiler.GetHoverIndex(graph)
	graph.hoverIndex = index
	if index == nil then return end
	local age = Profiler.historySize - index
	local entry = Profiler.GetHistory(age)
	graph.highlight:ClearAllPoints()
	graph.highlight:SetPoint("TOPLEFT", graph, "TOPLEFT", (index - 1) * Profiler.barWidth, 0)
	graph.highlight:SetPoint("BOTTOMLEFT", graph, "BOTTOMLEFT", (index - 1) * Profiler.barWidth, 0)
	graph.highlight:Show()
	GameTooltip:SetOwner(graph, "ANCHOR_CURSOR")
	GameTooltip:ClearLines()
	if entry == nil then
		GameTooltip:AddLine("No data")
	else
		local r, g, b = Profiler.GetFrameColor(entry.total)
		GameTooltip:AddLine(format("%s ms in this frame", Profiler.FormatMs(entry.total)), r, g, b)
		GameTooltip:AddLine(age == 0 and "newest frame" or format("%d frames ago", age), 0.6, 0.6, 0.6)
		for _, item in ipairs(entry.top) do
			GameTooltip:AddDoubleLine(item[1], Profiler.FormatMs(item[2]) .. " ms self", 1, 1, 1, 1, 0.82, 0)
		end
	end

	GameTooltip:Show()
end

function Profiler.OnGraphUpdate(graph)
	if graph.hovering and Profiler.GetHoverIndex(graph) ~= graph.hoverIndex then Profiler.UpdateGraphHover(graph) end
end

function Profiler.CreateGraph(parent)
	local graph = CreateFrame("Frame", nil, parent)
	graph:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -Profiler.graphTop)
	graph:SetSize(Profiler.historySize * Profiler.barWidth, Profiler.graphHeight)
	graph.bg = graph:CreateTexture(nil, "BACKGROUND")
	graph.bg:SetAllPoints()
	graph.bg:SetColorTexture(0, 0, 0, 0.45)
	graph.bars = {}
	for i = 1, Profiler.historySize do
		local bar = graph:CreateTexture(nil, "ARTWORK")
		bar:SetWidth(Profiler.barWidth - 1)
		bar:SetPoint("BOTTOMLEFT", graph, "BOTTOMLEFT", (i - 1) * Profiler.barWidth, 0)
		bar:Hide()
		graph.bars[i] = bar
	end

	graph.budget = graph:CreateTexture(nil, "OVERLAY")
	graph.budget:SetHeight(1)
	graph.budget:SetColorTexture(1, 0.15, 0.15, 0.7)
	graph.budget:SetPoint("LEFT", graph, "LEFT", 0, 0)
	graph.budget:SetPoint("RIGHT", graph, "RIGHT", 0, 0)
	graph.budgetText = graph:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	graph.budgetText:SetPoint("BOTTOMLEFT", graph.budget, "TOPLEFT", 2, 1)
	graph.budgetText:SetText("60 FPS budget")
	graph.scaleText = graph:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	graph.scaleText:SetPoint("TOPRIGHT", graph, "TOPRIGHT", -3, -3)
	graph.hint = graph:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	graph.hint:SetPoint("TOPLEFT", graph, "TOPLEFT", 3, -3)
	graph.hint:SetText("ms per frame (newest right), hover a bar for details")
	graph.highlight = graph:CreateTexture(nil, "OVERLAY")
	graph.highlight:SetWidth(Profiler.barWidth)
	graph.highlight:SetPoint("TOP", graph, "TOP", 0, 0)
	graph.highlight:SetPoint("BOTTOM", graph, "BOTTOM", 0, 0)
	graph.highlight:SetColorTexture(1, 1, 1, 0.25)
	graph.highlight:Hide()
	graph:EnableMouse(true)
	graph:SetScript("OnEnter", function(self) self.hovering = true end)
	graph:SetScript("OnUpdate", Profiler.OnGraphUpdate)
	graph:SetScript("OnLeave", function(self)
		self.hovering = false
		self.hoverIndex = nil
		self.highlight:Hide()
		if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
	end)

	return graph
end

function Profiler.RefreshGraph()
	local window = Profiler.window
	if window == nil or not window:IsShown() then return end
	local graph = window.graph
	local scale = Profiler.GetGraphScale()
	graph.scaleText:SetText(format("scale %s ms", scale))
	local size = Profiler.historySize
	for i, bar in ipairs(graph.bars) do
		local entry = Profiler.GetHistory(size - i)
		if entry == nil then
			bar:Hide()
		else
			bar:SetHeight(math.max(1, math.min(entry.total / scale, 1) * Profiler.graphHeight))
			bar:SetColorTexture(Profiler.GetFrameColor(entry.total))
			bar:Show()
		end
	end

	if Profiler.budget <= scale then
		graph.budget:SetPoint("LEFT", graph, "BOTTOMLEFT", 0, Profiler.budget / scale * Profiler.graphHeight)
		graph.budget:SetPoint("RIGHT", graph, "BOTTOMRIGHT", 0, Profiler.budget / scale * Profiler.graphHeight)
		graph.budget:Show()
		graph.budgetText:Show()
	else
		graph.budget:Hide()
		graph.budgetText:Hide()
	end

	Profiler.UpdateGraphHover(graph)
end

function Profiler.ShowReportText(text)
	Profiler.internal = true
	local window = Profiler.reportWindow
	if window == nil then
		window = D4:CreateUIWindow({
			name = addonName .. "ProfilerReport",
			width = 740,
			height = 500,
			title = Profiler.GetTitle() .. " Profiler Report",
			resizable = false,
		})
		window:ClearAllPoints()
		window:SetPoint("CENTER")
		window:SetFrameStrata("DIALOG")
		local content = window.content
		content:SetWidth(math.max(window.contentWidth or 0, 680))
		local selectBtn = Profiler.CreateButton(content, "Select All", 90, function()
			window.edit:SetFocus()
			window.edit:HighlightText()
		end)
		selectBtn:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -4)
		local hint = content:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		hint:SetPoint("LEFT", selectBtn, "RIGHT", 8, 0)
		hint:SetText("Press Ctrl+C to copy (also saved as PROFILEREPORT in the SavedVariables after /reload)")
		window.edit = CreateFrame("EditBox", nil, content)
		window.edit:SetMultiLine(true)
		window.edit:SetAutoFocus(false)
		window.edit:SetFontObject(ChatFontNormal)
		window.edit:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -32)
		window.edit:SetWidth(680)
		window.edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
		window.edit:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
		window:HookScript("OnHide", Profiler.SavePosition)
		Profiler.RestorePosition(window, "report")
		Profiler.reportWindow = window
	end

	window.edit:SetText(text)
	window.edit:SetCursorPosition(0)
	local _, lineCount = text:gsub("\n", "")
	window.content:SetHeight(50 + (lineCount + 2) * 15)
	window.edit:SetHeight((lineCount + 2) * 15)
	window:Show()
	if window.UpdateScroll ~= nil then window:UpdateScroll() end
	window.edit:SetFocus()
	window.edit:HighlightText()
	Profiler.internal = false
end

function Profiler.CreateUI()
	if Profiler.window ~= nil then return Profiler.window end
	Profiler.internal = true
	local window = D4:CreateUIWindow({
		name = addonName .. "Profiler",
		width = 660,
		height = 610,
		title = Profiler.GetTitle() .. " Profiler",
		resizable = false,
	})
	window:ClearAllPoints()
	window:SetPoint("CENTER")
	window:SetFrameStrata("DIALOG")
	local content = window.content
	content:SetWidth(math.max(window.contentWidth or 0, 576))
	window.toggle = Profiler.CreateButton(content, "Start", 90, function()
		if Profiler.active then
			Profiler.Stop()
			D4:INFO("Profiler stopped. Use " .. Profiler.GetCommand() .. " report to copy the report.")
		else
			Profiler.Start()
			D4:INFO("Profiler started. Use " .. Profiler.GetCommand() .. " stop to finish and copy the report.")
		end
	end)
	window.toggle:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -4)
	window.reset = Profiler.CreateButton(content, "Reset", 90, Profiler.Reset)
	window.reset:SetPoint("LEFT", window.toggle, "RIGHT", 6, 0)
	window.report = Profiler.CreateButton(content, "Copy Report", 110, function() D4:ShowProfilerReport() end)
	window.report:SetPoint("LEFT", window.reset, "RIGHT", 6, 0)
	local anchor = window.report
	for _, entry in ipairs(Profiler.options.buttons or {}) do
		local button = Profiler.CreateButton(content, entry.label, entry.width or 90, entry.onClick)
		button:SetPoint("LEFT", anchor, "RIGHT", 6, 0)
		anchor = button
	end

	window.summary = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	window.summary:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -32)
	window.summary:SetPoint("RIGHT", content, "RIGHT", 0, 0)
	window.summary:SetJustifyH("LEFT")
	window.summary:SetSpacing(2)
	window.graph = Profiler.CreateGraph(content)
	window.headers = {}
	local x = 0
	for _, column in ipairs(Profiler.columns) do
		local header = CreateFrame("Button", nil, content)
		header:SetSize(column.width, 18)
		header:SetPoint("TOPLEFT", content, "TOPLEFT", x, -Profiler.headerTop)
		header.text = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		header.text:SetPoint("LEFT", 2, 0)
		header.text:SetPoint("RIGHT", -2, 0)
		header.text:SetJustifyH(column.justify or "RIGHT")
		header.column = column
		header:SetScript("OnClick", function()
			Profiler.sortKey = column.key == "pct" and "self" or column.key
			Profiler.Refresh()
		end)
		tinsert(window.headers, header)
		x = x + column.width
	end

	window.rows = {}
	for i = 1, Profiler.maxRows do
		window.rows[i] = Profiler.CreateRow(content, i)
	end

	content:SetHeight(Profiler.rowsTop + Profiler.maxRows * Profiler.rowHeight + 8)
	local elapsed = 0
	local graphElapsed = 0
	window:HookScript("OnUpdate", function(_, delta)
		graphElapsed = graphElapsed + delta
		if graphElapsed >= Profiler.graphInterval then
			graphElapsed = 0
			if Profiler.active then Profiler.RefreshGraph() end
		end

		elapsed = elapsed + delta
		if elapsed < Profiler.refreshInterval then return end
		elapsed = 0
		Profiler.SavePosition(window)
		Profiler.Refresh()
	end)
	window:HookScript("OnShow", function()
		if window.UpdateScroll ~= nil then window:UpdateScroll() end
		Profiler.Refresh()
	end)
	window:HookScript("OnHide", Profiler.SavePosition)
	Profiler.RestorePosition(window, "main")
	Profiler.window = window
	Profiler.internal = false

	return window
end

function Profiler.Refresh()
	local window = Profiler.window
	if window == nil or not window:IsShown() then return end
	Profiler.internal = true
	window.toggle:SetText(Profiler.active and "Stop" or "Start")
	local duration = Profiler.GetDuration()
	local list, sum = Profiler.GetSorted()
	local frames = Profiler.frames
	local msPerSec = duration > 0 and (sum / duration) or 0
	local lines = {}
	tinsert(lines, format("%s  |  %.1f s  |  %d frames  |  %s ms (%s ms/s = ~%.2f%% CPU)", Profiler.active and "|cff40ff40Running|r" or "|cffff6060Stopped|r", duration, frames, Profiler.FormatMs(sum), Profiler.FormatMs(msPerSec), msPerSec / 10))
	tinsert(lines, format("Per frame: avg %s ms, peak %s ms  |  |cffffd100yellow|r = entry (OnUpdate/event/hook), white = method", Profiler.FormatMs(frames > 0 and Profiler.frameSum / frames or 0), Profiler.FormatMs(Profiler.framePeak)))
	local recent = Profiler.GetBlizzardMetric("RecentAverageTime")
	local peak = Profiler.GetBlizzardMetric("PeakTime")
	if recent ~= nil then
		tinsert(lines, format("Blizzard C_AddOnProfiler: recent avg %s ms/frame, peak %s ms (includes libs/unwrapped)", Profiler.FormatMs(recent), Profiler.FormatMs(peak or 0)))
	else
		tinsert(lines, "Total ms includes nested calls, Self ms excludes them. Click a column to sort.")
	end

	window.summary:SetText(table.concat(lines, "\n"))
	for _, header in ipairs(window.headers) do
		local key = header.column.key
		local active = Profiler.sortKey == key or (key == "pct" and Profiler.sortKey == "self")
		header.text:SetText(active and ("|cffffffff" .. header.column.title .. "|r") or header.column.title)
	end

	local maxSelf = 0
	for _, stat in ipairs(list) do
		if stat.self > maxSelf then maxSelf = stat.self end
	end

	local rowWidth = window.rows[1]:GetWidth()
	if rowWidth == nil or rowWidth <= 0 then rowWidth = 576 end
	for i, row in ipairs(window.rows) do
		local stat = list[i]
		if stat == nil then
			row:Hide()
		else
			row:Show()
			local cells = row.cells
			cells[1]:SetText(stat.label)
			local share = maxSelf > 0 and stat.self / maxSelf or 0
			row.bar:SetWidth(math.max(1, rowWidth * share))
			if stat.kind == "entry" then
				cells[1]:SetTextColor(1, 0.82, 0)
				row.bar:SetColorTexture(1, 0.82, 0, 0.22)
			else
				cells[1]:SetTextColor(1, 1, 1)
				row.bar:SetColorTexture(0.4, 0.7, 1, 0.22)
			end

			cells[2]:SetText(stat.calls)
			cells[3]:SetText(Profiler.FormatMs(stat.total))
			cells[4]:SetText(Profiler.FormatMs(stat.self))
			cells[5]:SetText(Profiler.FormatMs(stat.total / stat.calls))
			cells[6]:SetText(Profiler.FormatMs(stat.peak))
			cells[7]:SetText(format("%.1f", sum > 0 and stat.self / sum * 100 or 0))
		end
	end

	Profiler.RefreshGraph()
	Profiler.internal = false
end

function D4:ShowProfilerReport()
	local text, lines = Profiler.BuildReport()
	Profiler.DB()["PROFILEREPORT"] = lines
	Profiler.ShowReportText(text)
end

function D4:StartProfiler()
	Profiler.Reset()
	Profiler.Start()
	D4:INFO("Profiler started. Use " .. Profiler.GetCommand() .. " stop to finish and copy the report.")
end

function D4:StopProfiler()
	Profiler.Stop()
	D4:INFO("Profiler stopped. Report window opened.")
	D4:ShowProfilerReport()
end

function D4:ResetProfiler()
	Profiler.Reset()
	D4:INFO("Profiler reset.")
end

function D4:ToggleProfiler()
	local window = Profiler.CreateUI()
	if window:IsShown() then
		window:Hide()
	else
		window:Show()
	end
end

		if stub.options ~= nil then
			D4:SetupProfiler(stub.options)
			stub.options = nil
		end

		if stub.pendingTables ~= nil then
			for name, tab in pairs(stub.pendingTables) do
				Profiler.tables[name] = tab
			end

			stub.pendingTables = nil
		end
	end
end

local Profiler = {
	active = false,
	internal = false,
}

curD4.Profiler = Profiler

local stub = {
	addonName = curAddonName,
	d4 = curD4,
	profiler = Profiler,
	initialized = false,
	options = nil,
	pendingTables = nil,
	deferAuto = false,
	autoStarted = false,
}

local function EnsureProfiler()
	if stub.initialized then return Profiler end
	stub.initialized = true
	setmetatable(Profiler, nil)
	_G["D4ProfilerInit"](curAddonName, curD4, Profiler, stub)

	return Profiler
end

Profiler.CountCache = function(name, hit)
	if not Profiler.active then return end
	EnsureProfiler()
	if Profiler.CountCache then Profiler.CountCache(name, hit) end
end

setmetatable(Profiler, {
	__index = function(self, key)
		EnsureProfiler()

		return rawget(self, key)
	end,
})

function curD4:SetupProfiler(options)
	if type(options) ~= "table" then return end
	if stub.initialized then
		curD4:SetupProfiler(options)

		return
	end

	stub.options = options
end

function curD4.ProfileTable(name, tab)
	if type(name) ~= "string" or type(tab) ~= "table" then return end
	if stub.initialized then
		curD4.ProfileTable(name, tab)

		return
	end

	stub.pendingTables = stub.pendingTables or {}
	stub.pendingTables[name] = tab
end

function curD4.Profile(label, fn)
	if type(fn) ~= "function" or sharedEntryWrappers[fn] then return fn end
	local wrapped = function(...)
		if not Profiler.active or Profiler.internal then return fn(...) end
		local prevDepth, startMem, start = Profiler.Begin()

		return Profiler.Finish(label, "entry", prevDepth, startMem, start, fn(...))
	end

	sharedEntryWrappers[wrapped] = true

	return wrapped
end

function curD4.ProfileEvent(prefix, fn)
	if type(fn) ~= "function" or sharedEntryWrappers[fn] then return fn end
	local wrapped = function(sel, event, ...)
		if not Profiler.active or Profiler.internal then return fn(sel, event, ...) end
		local label = prefix .. ":" .. tostring(event or "?")
		local prevDepth, startMem, start = Profiler.Begin()

		return Profiler.Finish(label, "entry", prevDepth, startMem, start, fn(sel, event, ...))
	end

	sharedEntryWrappers[wrapped] = true

	return wrapped
end

function curD4.ProfileLap(label)
	if not Profiler.active then return end
	EnsureProfiler()
	if curD4.ProfileLap then curD4.ProfileLap(label) end
end

function curD4.TraceEnv(tag)
	local realCreateFrame = CreateFrame
	local realHook = hooksecurefunc
	local realTimer = C_Timer
	local function TracedCreateFrame(frameType, name, parent, template, ...)
		local frame = realCreateFrame(frameType, name, parent, template, ...)
		if Profiler.active and Profiler.TraceFrame then return Profiler.TraceFrame(tag, frame, template) end

		return frame
	end

	local function TracedHook(target, method, fn)
		if not Profiler.active then
			if fn == nil then return realHook(target, method) end

			return realHook(target, method, fn)
		end

		if fn == nil then return realHook(target, curD4.Profile(tag .. " hook " .. tostring(target), method)) end

		return realHook(target, method, curD4.Profile(tag .. " hook " .. tostring(method), fn))
	end

	local timer = realTimer and setmetatable({
		After = function(delay, fn)
			if Profiler.active then fn = curD4.Profile(format("%s timer After %.2gs", tag, tonumber(delay) or 0), fn) end

			return realTimer.After(delay, fn)
		end,
		NewTicker = function(interval, fn, ...)
			if Profiler.active then fn = curD4.Profile(format("%s timer Ticker %.2gs", tag, tonumber(interval) or 0), fn) end

			return realTimer.NewTicker(interval, fn, ...)
		end,
		NewTimer = function(delay, fn)
			if Profiler.active then fn = curD4.Profile(format("%s timer Timer %.2gs", tag, tonumber(delay) or 0), fn) end

			return realTimer.NewTimer(delay, fn)
		end,
	}, {__index = realTimer}) or nil

	return TracedHook, timer, TracedCreateFrame
end

function curD4:ProfilerCommand(msg)
	EnsureProfiler()
	curD4:ProfilerCommand(msg)
end

function curD4:StartProfiler()
	EnsureProfiler()
	curD4:StartProfiler()
end

function curD4:StopProfiler()
	if not stub.initialized then return end
	curD4:StopProfiler()
end

function curD4:ResetProfiler()
	if not stub.initialized then return end
	curD4:ResetProfiler()
end

function curD4:ToggleProfiler()
	EnsureProfiler()
	curD4:ToggleProfiler()
end

function curD4:ShowProfilerReport()
	EnsureProfiler()
	curD4:ShowProfilerReport()
end

local function GetStubDB()
	local options = stub.initialized and Profiler.options or stub.options
	local db = type(options) == "table" and type(options.db) == "function" and options.db() or nil
	if type(db) ~= "table" and curD4.GetDbTab then db = curD4:GetDbTab() end

	return type(db) == "table" and db or nil
end

local function CheckAutoStart()
	local db = GetStubDB()
	if db == nil then return false end
	if db["PROFILERACTIVE"] == true then
		EnsureProfiler()
		stub.autoStarted = true
		Profiler.Start()
	end

	return true
end

registry[curAddonName] = {
	Command = function(rest) curD4:ProfilerCommand(rest) end,
	IsActive = function() return Profiler.active == true end,
	CanAutoStart = function() return GetStubDB() ~= nil end,
	GetCommand = function()
		local options = stub.initialized and Profiler.options or stub.options

		return (type(options) == "table" and options.command) or ("/d4profile " .. curAddonName)
	end,
	CheckAutoStart = CheckAutoStart,
	stub = stub,
}

local function OnAutoLogin()
	for _, entry in pairs(registry) do
		local st = type(entry) == "table" and entry.stub or nil
		if type(st) == "table" then
			if st.deferAuto then
				st.deferAuto = false
				if type(entry.CheckAutoStart) == "function" then entry.CheckAutoStart() end
			end

			if st.autoStarted then
				st.autoStarted = false
				if st.d4 and st.d4.INFO then
					local cmd = type(entry.GetCommand) == "function" and entry.GetCommand() or "/d4profile"
					st.d4:INFO("Profiler auto-started after reload. Use " .. cmd .. " stop to finish and copy the report.")
				end
			end
		end
	end
end

if _G["D4ProfilerAutoFrame"] == nil then
	local autoFrame = CreateFrame("Frame")
	_G["D4ProfilerAutoFrame"] = autoFrame
	autoFrame:RegisterEvent("ADDON_LOADED")
	autoFrame:RegisterEvent("PLAYER_LOGIN")
	autoFrame:SetScript("OnEvent", function(sel, event, loadedName)
		if event == "ADDON_LOADED" then
			if loadedName == nil then return end
			local entry = registry[loadedName]
			if type(entry) ~= "table" or type(entry.CheckAutoStart) ~= "function" then return end
			if not entry.CheckAutoStart() and type(entry.stub) == "table" then entry.stub.deferAuto = true end
		elseif event == "PLAYER_LOGIN" then
			sel:UnregisterEvent("PLAYER_LOGIN")
			OnAutoLogin()
		end
	end)
end
