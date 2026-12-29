local _, D4 = ...
local VERSION = 1
local registry = _G["D4NavRegistry"]
if type(registry) ~= "table" then
	registry = {
		["version"] = 0,
		["callbacks"] = {},
		["dbs"] = {},
		["knownNodes"] = {},
		["scannedContinents"] = {},
		["nodeNames"] = {},
		["settings"] = {
			["highlightTaxi"] = true,
			["autoFly"] = false,
		},
		["active"] = nil,
	}

	_G["D4NavRegistry"] = registry
end

local DB_KNOWN_KEY = "D4NAV_KNOWN_NODES"
local DB_SCANNED_KEY = "D4NAV_SCANNED_CONTINENTS"
local DB_NAMES_KEY = "D4NAV_NODE_NAMES"
local UPDATE_INTERVAL = 0.25
local GROUND_TERRAIN_FACTOR = 1.18
local CROSS_ZONE_PENALTY = 1.32
local FLIGHT_BOARD_PENALTY = 8
local TAXI_ARRIVAL_DIST = 95
local TRANSPORT_ARRIVAL_DIST = 130
local CROSSING_ARRIVAL_DIST = 50
local WALK_ARRIVAL_DIST = 26
local REROUTE_COOLDOWN = 5.0
local REROUTE_ZONE_COOLDOWN = 2.0
local REROUTE_DEVIATION_DIST = 180
local REROUTE_SHORTCUT_MARGIN = 45

local function IsSecret(value)
	return issecretvalue ~= nil and issecretvalue(value)
end

local function CanAccess(...)
	if D4 ~= nil and D4.CanAccessValues ~= nil then return D4:CanAccessValues(...) end
	for i = 1, select("#", ...) do
		if IsSecret(select(i, ...)) then return false end
	end

	return true
end

local function InCombat()
	return InCombatLockdown ~= nil and InCombatLockdown() == true
end

local function SafeDist(x1, y1, x2, y2)
	local dx = (x2 or 0) - (x1 or 0)
	local dy = (y2 or 0) - (y1 or 0)

	return math.sqrt(dx * dx + dy * dy)
end

local function BuildNavImpl()
	local impl = {}

	function impl.GetFlavor()
		if registry.flavorOverride ~= nil then return registry.flavorOverride end
		local toc = GetBuildInfo ~= nil and select(4, GetBuildInfo()) or 0
		if toc >= 50000 and toc < 60000 then return "mists" end
		if toc >= 40000 and toc < 50000 then return "cata" end
		if toc >= 30000 and toc < 40000 then return "wrath" end
		if toc >= 20000 and toc < 30000 then return "tbc" end
		if toc >= 16000 and toc < 20000 then return "forever" end
		if toc >= 11000 and toc < 16000 then return "era" end

		return "forever"
	end

	function impl.GetData()
		local dataReg = _G["D4NavDataRegistry"]
		if type(dataReg) ~= "table" then return nil end

		return dataReg[impl.GetFlavor()]
	end

	function impl.GetPlayerFactionBit()
		if registry.factionOverride ~= nil then return registry.factionOverride end
		if UnitFactionGroup == nil then return 3 end
		local ok, faction = pcall(UnitFactionGroup, "player")
		if not ok or not CanAccess(faction) then return 3 end
		if faction == "Alliance" then return 1 end
		if faction == "Horde" then return 2 end

		return 3
	end

	function impl.MatchesFaction(entryFaction, playerBit)
		if entryFaction == nil or entryFaction == 3 then return true end
		if playerBit == nil or playerBit == 3 then return true end

		return entryFaction == playerBit
	end

	function impl.GetMapName(mapID)
		if mapID == nil then return "" end
		if C_Map ~= nil and C_Map.GetMapInfo ~= nil then
			local ok, info = pcall(C_Map.GetMapInfo, mapID)
			if ok and type(info) == "table" and type(info.name) == "string" and not IsSecret(info.name) then return info.name end
		end

		return tostring(mapID)
	end

	function impl.ToWorld(mapID, x, y)
		if mapID == nil or x == nil or y == nil then return nil end
		local data = impl.GetData()
		if C_Map ~= nil and C_Map.GetWorldPosFromMapPos ~= nil and CreateVector2D ~= nil then
			local ok, continentID, worldPos = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(x, y))
			if ok and continentID ~= nil and worldPos ~= nil and CanAccess(continentID) then
				local wx, wy = worldPos:GetXY()
				if CanAccess(wx, wy) and type(wx) == "number" and type(wy) == "number" then return continentID, wx, wy end
			end
		end

		if data ~= nil and data.mapBounds ~= nil then
			local b = data.mapBounds[mapID]
			if b ~= nil then
				local wx = b[3] - y * (b[3] - b[2])
				local wy = b[5] - x * (b[5] - b[4])

				return b[1], wx, wy
			end
		end

		return nil
	end

	function impl.ToMap(continentID, wx, wy, mapID)
		if continentID == nil or wx == nil or wy == nil or mapID == nil then return nil end
		if C_Map ~= nil and C_Map.GetMapPosFromWorldPos ~= nil and CreateVector2D ~= nil then
			local ok, _, pos = pcall(C_Map.GetMapPosFromWorldPos, continentID, CreateVector2D(wx, wy), mapID)
			if ok and pos ~= nil then
				local mx, my = pos:GetXY()
				if CanAccess(mx, my) and type(mx) == "number" and type(my) == "number" then return mx, my end
			end
		end

		local data = impl.GetData()
		if data ~= nil and data.mapBounds ~= nil then
			local b = data.mapBounds[mapID]
			if b ~= nil and b[1] == continentID then
				local mx = (b[5] - wy) / (b[5] - b[4])
				local my = (b[3] - wx) / (b[3] - b[2])

				return mx, my
			end
		end

		return nil
	end

	function impl.GetPlayerLocation()
		if registry.playerOverride ~= nil then return registry.playerOverride end
		local mapID = nil
		if C_Map ~= nil and C_Map.GetBestMapForUnit ~= nil then
			local ok, id = pcall(C_Map.GetBestMapForUnit, "player")
			if ok and type(id) == "number" and not IsSecret(id) and id > 0 then mapID = id end
		end

		local x, y = nil, nil
		if mapID ~= nil and C_Map ~= nil and C_Map.GetPlayerMapPosition ~= nil then
			local ok, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
			if ok and pos ~= nil then
				local px, py = pos:GetXY()
				if CanAccess(px, py) and type(px) == "number" and type(py) == "number" then
					x, y = px, py
				end
			end
		end

		local continentID, wx, wy = nil, nil, nil
		if UnitPosition ~= nil then
			local ok, uy, ux, _, instID = pcall(UnitPosition, "player")
			if ok and CanAccess(uy, ux, instID) and type(uy) == "number" and type(ux) == "number" and type(instID) == "number" then
				continentID, wx, wy = instID, uy, ux
			end
		end

		if continentID == nil and mapID ~= nil and x ~= nil and y ~= nil then
			continentID, wx, wy = impl.ToWorld(mapID, x, y)
		end

		if continentID == nil or wx == nil or wy == nil then return nil end

		return {
			["continentID"] = continentID,
			["mapID"] = mapID,
			["x"] = x,
			["y"] = y,
			["wx"] = wx,
			["wy"] = wy,
		}
	end

	function impl.CanPlayerFlyHere(continentID)
		local fl = impl.GetFlavor()
		if fl == "era" or fl == "forever" then return false end
		if IsFlyableArea == nil or IsFlyableArea() ~= true then return false end
		if fl == "tbc" then return continentID == 530 end
		if fl == "wrath" then return continentID == 530 or continentID == 571 end

		return true
	end

	function impl.GetTravelSpeed(continentID)
		if registry.speedOverride ~= nil then return registry.speedOverride end
		local speed = 7.0
		if GetUnitSpeed ~= nil then
			local ok, current, runSpeed, flightSpeed = pcall(GetUnitSpeed, "player")
			if ok and CanAccess(current, runSpeed, flightSpeed) then
				if type(runSpeed) == "number" and runSpeed > speed then speed = runSpeed end
				if impl.CanPlayerFlyHere(continentID) and type(flightSpeed) == "number" and flightSpeed > speed then
					speed = flightSpeed
				end
			end
		end

		if speed < 7.0 then speed = 7.0 end
		if speed > 32.0 then speed = 32.0 end

		return speed
	end

	function impl.Notify(eventName, payload)
		for _, cb in ipairs(registry.callbacks) do
			pcall(cb, eventName, payload)
		end
	end

	local function CopyTrueKeys(src)
		local out = {}
		for k, v in pairs(src) do
			if v == true then out[k] = true end
		end

		return out
	end

	local function CopyStringKeys(src)
		local out = {}
		for k, v in pairs(src) do
			if type(v) == "string" then out[k] = v end
		end

		return out
	end

	function impl.SaveDB()
		for _, getDB in ipairs(registry.dbs) do
			local db = getDB()
			if type(db) == "table" then
				db[DB_KNOWN_KEY] = CopyTrueKeys(registry.knownNodes)
				db[DB_SCANNED_KEY] = CopyTrueKeys(registry.scannedContinents)
				db[DB_NAMES_KEY] = CopyStringKeys(registry.nodeNames)
			end
		end
	end

	local function MergeDBTable(dst, src, expectedType)
		if type(src) ~= "table" then return end
		for k, v in pairs(src) do
			if expectedType == "boolean" and v == true then
				dst[k] = true
			elseif expectedType == "string" and type(v) == "string" then
				dst[k] = v
			end
		end
	end

	function impl.LoadDB()
		for _, getDB in ipairs(registry.dbs) do
			local db = getDB()
			if type(db) == "table" then
				MergeDBTable(registry.knownNodes, db[DB_KNOWN_KEY], "boolean")
				MergeDBTable(registry.scannedContinents, db[DB_SCANNED_KEY], "boolean")
				MergeDBTable(registry.nodeNames, db[DB_NAMES_KEY], "string")
			end
		end
	end

	function impl.GetNodeDisplayName(nodeID)
		local localized = registry.nodeNames[nodeID]
		if type(localized) == "string" and localized ~= "" then return localized end
		local data = impl.GetData()
		local node = data ~= nil and data.nodes ~= nil and data.nodes[nodeID]
		if node ~= nil and type(node[8]) == "string" then return node[8] end

		return tostring(nodeID)
	end

	function impl.ContinentHasFlightNodes(continentID, playerBit)
		local data = impl.GetData()
		if data == nil or data.nodes == nil or continentID == nil then return false end
		for _, node in pairs(data.nodes) do
			if node[1] == continentID and impl.MatchesFaction(node[7], playerBit) then return true end
		end

		return false
	end

	function impl.HasFlightDataForContinent(continentID)
		if continentID == nil then return true end
		local playerBit = impl.GetPlayerFactionBit()
		if not impl.ContinentHasFlightNodes(continentID, playerBit) then return true end

		return registry.scannedContinents[continentID] == true
	end

	local function PopMinQueue(queue, dist)
		local bestIdx = 1
		local bestD = dist[queue[1]] or math.huge
		for i = 2, #queue do
			local d = dist[queue[i]] or math.huge
			if d < bestD then
				bestD = d
				bestIdx = i
			end
		end

		return tremove(queue, bestIdx), bestD
	end

	local function RelaxCrossings(cur, bestD, fromWx, fromWy, toMapID, toWx, toWy, dist, prev, visited, queue)
		local crossings = D4:GetZoneCrossings(cur)
		if type(crossings) ~= "table" then return end
		local pWx = prev[cur] ~= nil and prev[cur].wx or fromWx
		local pWy = prev[cur] ~= nil and prev[cur].wy or fromWy
		for _, row in ipairs(crossings) do
			local nextMap = row[3]
			if nextMap ~= nil and nextMap ~= cur and not visited[nextMap] then
				local _, cwx, cwy = impl.ToWorld(cur, row[1], row[2])
				if cwx ~= nil and cwy ~= nil then
					local stepDist = SafeDist(pWx, pWy, cwx, cwy)
					if nextMap == toMapID then stepDist = stepDist + SafeDist(cwx, cwy, toWx, toWy) end
					local cand = bestD + stepDist
					if dist[nextMap] == nil or cand < dist[nextMap] then
						dist[nextMap] = cand
						prev[nextMap] = {
							["fromMap"] = cur,
							["toMap"] = nextMap,
							["x"] = row[1],
							["y"] = row[2],
							["wx"] = cwx,
							["wy"] = cwy,
							["hint"] = row[4],
						}

						tinsert(queue, nextMap)
					end
				end
			end
		end
	end

	function impl.FindZoneCrossingPath(fromMapID, fromWx, fromWy, toMapID, toWx, toWy)
		if fromMapID == nil or toMapID == nil or fromMapID == toMapID then return nil end
		if D4 == nil or D4.GetZoneCrossings == nil then return nil end
		local directDist = SafeDist(fromWx, fromWy, toWx, toWy)
		if directDist < 500 then return nil end
		local dist, prev, visited, queue = {}, {}, {}, {fromMapID}
		dist[fromMapID] = 0
		local bestGoalCost = nil
		while #queue > 0 do
			local cur, bestD = PopMinQueue(queue, dist)
			if not visited[cur] then
				visited[cur] = true
				if cur == toMapID then
					bestGoalCost = bestD
					break
				end

				RelaxCrossings(cur, bestD, fromWx, fromWy, toMapID, toWx, toWy, dist, prev, visited, queue)
			end
		end

		if bestGoalCost == nil or bestGoalCost > directDist * 1.85 then return nil end
		local chain = {}
		local cursor = toMapID
		local guard = 0
		while cursor ~= nil and cursor ~= fromMapID and guard < 20 do
			guard = guard + 1
			local step = prev[cursor]
			if step == nil then return nil end
			tinsert(chain, 1, step)
			cursor = step.fromMap
		end

		if #chain == 0 then return nil end

		return chain
	end

	function impl.BuildGroundLegs(fromPos, toPos, speed, label)
		local legs = {}
		local crossings = impl.FindZoneCrossingPath(fromPos.mapID, fromPos.wx, fromPos.wy, toPos.mapID, toPos.wx, toPos.wy)
		local curWx, curWy = fromPos.wx, fromPos.wy
		local curMapID = fromPos.mapID
		local curX, curY = fromPos.x, fromPos.y
		if crossings ~= nil then
			for _, step in ipairs(crossings) do
				local d = SafeDist(curWx, curWy, step.wx, step.wy)
				local eta = math.max(2, math.floor(d * GROUND_TERRAIN_FACTOR / speed + 0.5))
				local destName = impl.GetMapName(step.toMap)
				local stepLabel = step.hint ~= nil and (destName .. " (" .. step.hint .. ")") or destName
				tinsert(legs, {
					["kind"] = "crossing",
					["continentID"] = fromPos.continentID,
					["fromMapID"] = curMapID,
					["fromX"] = curX,
					["fromY"] = curY,
					["fromWx"] = curWx,
					["fromWy"] = curWy,
					["mapID"] = step.fromMap,
					["x"] = step.x,
					["y"] = step.y,
					["wx"] = step.wx,
					["wy"] = step.wy,
					["destMapID"] = step.toMap,
					["eta"] = eta,
					["label"] = stepLabel,
				})

				curWx, curWy = step.wx, step.wy
				curMapID = step.toMap
				curX, curY = impl.ToMap(fromPos.continentID, step.wx, step.wy, step.toMap)
			end
		end

		local remDist = SafeDist(curWx, curWy, toPos.wx, toPos.wy)
		local remEta = math.max(1, math.floor(remDist * GROUND_TERRAIN_FACTOR / speed + 0.5))
		tinsert(legs, {
			["kind"] = "walk",
			["continentID"] = toPos.continentID,
			["fromMapID"] = curMapID,
			["fromX"] = curX,
			["fromY"] = curY,
			["fromWx"] = curWx,
			["fromWy"] = curWy,
			["mapID"] = toPos.mapID,
			["x"] = toPos.x,
			["y"] = toPos.y,
			["wx"] = toPos.wx,
			["wy"] = toPos.wy,
			["destMapID"] = toPos.mapID,
			["eta"] = remEta,
			["label"] = label or impl.GetMapName(toPos.mapID),
		})

		return legs
	end

	function impl.NormalizePoint(point)
		if type(point) ~= "table" then return nil end
		local mapID, x, y = point.mapID, point.x, point.y
		local continentID, wx, wy = point.continentID, point.wx, point.wy
		if (continentID == nil or wx == nil or wy == nil) and mapID ~= nil and x ~= nil and y ~= nil then
			continentID, wx, wy = impl.ToWorld(mapID, x, y)
		end

		if continentID == nil or wx == nil or wy == nil then return nil end

		return {
			["continentID"] = continentID,
			["mapID"] = mapID,
			["x"] = x,
			["y"] = y,
			["wx"] = wx,
			["wy"] = wy,
			["label"] = point.label,
		}
	end

	local function AddGraphVertex(graph, info)
		local idx = #graph.vertices + 1
		graph.vertices[idx] = info
		local c = info.continentID
		if graph.byCont[c] == nil then graph.byCont[c] = {} end
		tinsert(graph.byCont[c], idx)

		return idx
	end

	local function PopulateFlightVertices(graph, data, playerBit, ignoreKnown)
		if data == nil or data.nodes == nil then return end
		for nodeID, node in pairs(data.nodes) do
			if impl.MatchesFaction(node[7], playerBit) and (ignoreKnown or registry.knownNodes[nodeID] == true) then
				local idx = AddGraphVertex(graph, {
					["type"] = "flight",
					["nodeID"] = nodeID,
					["continentID"] = node[1],
					["mapID"] = node[2],
					["x"] = node[3],
					["y"] = node[4],
					["wx"] = node[5],
					["wy"] = node[6],
					["name"] = impl.GetNodeDisplayName(nodeID),
				})

				graph.taxiIdxByNode[nodeID] = idx
			end
		end
	end

	local function LinkTransportStops(graph, tr, stopIdxs)
		local waitSec = tr[5] or 60
		local rideSec = tr[6] or 80
		local cost = waitSec + rideSec
		if tr[7] == true then
			for sIdx = 1, #stopIdxs do
				local a = stopIdxs[sIdx]
				local b = stopIdxs[(sIdx % #stopIdxs) + 1]
				graph.transportEdges[a] = graph.transportEdges[a] or {}
				tinsert(graph.transportEdges[a], {b, cost, tr})
			end

			return
		end

		for sIdx = 1, #stopIdxs - 1 do
			local a = stopIdxs[sIdx]
			local b = stopIdxs[sIdx + 1]
			graph.transportEdges[a] = graph.transportEdges[a] or {}
			graph.transportEdges[b] = graph.transportEdges[b] or {}
			tinsert(graph.transportEdges[a], {b, cost, tr})
			tinsert(graph.transportEdges[b], {a, cost, tr})
		end
	end

	local function PopulateTransportVertices(graph, data, playerBit)
		if data == nil or data.transports == nil then return end
		for _, tr in ipairs(data.transports) do
			if impl.MatchesFaction(tr[3], playerBit) then
				local stopIdxs = {}
				for sIdx, stop in ipairs(tr[8]) do
					stopIdxs[sIdx] = AddGraphVertex(graph, {
						["type"] = "transport",
						["transportID"] = tr[1],
						["kind"] = tr[2],
						["vessel"] = tr[4],
						["continentID"] = stop[1],
						["mapID"] = stop[2],
						["x"] = stop[3],
						["y"] = stop[4],
						["wx"] = stop[5],
						["wy"] = stop[6],
						["label"] = stop[7],
					})
				end

				LinkTransportStops(graph, tr, stopIdxs)
			end
		end
	end

	local function RelaxGroundNeighbors(graph, u, best, speed, dist, prevIdx, prevMode, prevMeta, visited)
		local vu = graph.vertices[u]
		local sameCont = graph.byCont[vu.continentID]
		if sameCont == nil then return end
		for _, v in ipairs(sameCont) do
			if not visited[v] and v ~= u then
				local vv = graph.vertices[v]
				local d = SafeDist(vu.wx, vu.wy, vv.wx, vv.wy)
				local factor = (vu.mapID ~= nil and vv.mapID ~= nil and vu.mapID == vv.mapID) and GROUND_TERRAIN_FACTOR or CROSS_ZONE_PENALTY
				local cost = d * factor / speed
				if vv.type == "flight" and vu.type ~= "flight" then cost = cost + FLIGHT_BOARD_PENALTY end
				local cand = best + cost
				if cand < dist[v] then
					dist[v] = cand
					prevIdx[v] = u
					prevMode[v] = "walk"
					prevMeta[v] = cost
				end
			end
		end
	end

	local function RelaxFlightNeighbors(graph, data, u, best, dist, prevIdx, prevMode, prevMeta, visited)
		local vu = graph.vertices[u]
		if vu.type ~= "flight" or data == nil or data.edges == nil then return end
		local fEdges = data.edges[vu.nodeID]
		if fEdges == nil then return end
		for _, e in ipairs(fEdges) do
			local v = graph.taxiIdxByNode[e[1]]
			if v ~= nil and not visited[v] then
				local cand = best + e[2]
				if cand < dist[v] then
					dist[v] = cand
					prevIdx[v] = u
					prevMode[v] = "flight"
					prevMeta[v] = e[2]
				end
			end
		end
	end

	local function RelaxTransportNeighbors(graph, u, best, dist, prevIdx, prevMode, prevMeta, visited)
		local tEdges = graph.transportEdges[u]
		if tEdges == nil then return end
		for _, e in ipairs(tEdges) do
			local v = e[1]
			if not visited[v] then
				local cand = best + e[2]
				if cand < dist[v] then
					dist[v] = cand
					prevIdx[v] = u
					prevMode[v] = e[3][2]
					prevMeta[v] = e
				end
			end
		end
	end

	local function RunMacroDijkstra(graph, data, startIdx, goalIdx, speed)
		local n = #graph.vertices
		local dist, prevIdx, prevMode, prevMeta, visited = {}, {}, {}, {}, {}
		for i = 1, n do
			dist[i] = math.huge
		end

		dist[startIdx] = 0
		for _ = 1, n do
			local u = nil
			local best = math.huge
			for i = 1, n do
				if not visited[i] and dist[i] < best then
					best = dist[i]
					u = i
				end
			end

			if u == nil or u == goalIdx then break end
			visited[u] = true
			RelaxGroundNeighbors(graph, u, best, speed, dist, prevIdx, prevMode, prevMeta, visited)
			RelaxFlightNeighbors(graph, data, u, best, dist, prevIdx, prevMode, prevMeta, visited)
			RelaxTransportNeighbors(graph, u, best, dist, prevIdx, prevMode, prevMeta, visited)
		end

		if dist[goalIdx] == math.huge then return nil end
		local chain = {}
		local cur = goalIdx
		while cur ~= nil and cur ~= startIdx do
			local p = prevIdx[cur]
			if p == nil then return nil end
			tinsert(chain, 1, {
				["from"] = graph.vertices[p],
				["to"] = graph.vertices[cur],
				["mode"] = prevMode[cur],
				["meta"] = prevMeta[cur],
			})

			cur = p
		end

		return chain
	end

	local function AppendWalkStep(legs, step, speed)
		local walkDist = SafeDist(step.from.wx, step.from.wy, step.to.wx, step.to.wy)
		local isGoal = step.to.type == "goal"
		if walkDist <= 20 and not isGoal then return end
		local destLabel = step.to.label or step.to.name or impl.GetMapName(step.to.mapID)
		local subLegs = impl.BuildGroundLegs(step.from, step.to, speed, destLabel)
		for _, sub in ipairs(subLegs) do
			if isGoal and sub.kind == "walk" then sub.isFinal = true end
			tinsert(legs, sub)
		end
	end

	local function CollapseChainToLegs(rawChain, speed)
		local legs = {}
		local i = 1
		while i <= #rawChain do
			local step = rawChain[i]
			if step.mode == "flight" then
				local firstFrom = step.from
				local lastTo = step.to
				local totalFlight = step.meta or 0
				while i < #rawChain and rawChain[i + 1].mode == "flight" do
					i = i + 1
					lastTo = rawChain[i].to
					totalFlight = totalFlight + (rawChain[i].meta or 0)
				end

				tinsert(legs, {
					["kind"] = "flight",
					["continentID"] = firstFrom.continentID,
					["fromMapID"] = firstFrom.mapID,
					["fromX"] = firstFrom.x,
					["fromY"] = firstFrom.y,
					["fromWx"] = firstFrom.wx,
					["fromWy"] = firstFrom.wy,
					["mapID"] = firstFrom.mapID,
					["x"] = firstFrom.x,
					["y"] = firstFrom.y,
					["wx"] = firstFrom.wx,
					["wy"] = firstFrom.wy,
					["destMapID"] = lastTo.mapID,
					["destX"] = lastTo.x,
					["destY"] = lastTo.y,
					["destWx"] = lastTo.wx,
					["destWy"] = lastTo.wy,
					["fromNodeID"] = firstFrom.nodeID,
					["taxiNodeID"] = lastTo.nodeID,
					["fromName"] = firstFrom.name,
					["taxiName"] = lastTo.name,
					["eta"] = math.max(5, math.floor(totalFlight + 0.5)),
					["label"] = firstFrom.name .. " -> " .. lastTo.name,
				})
			elseif step.mode == "walk" then
				AppendWalkStep(legs, step, speed)
			else
				local tr = step.meta[3]
				local eta = step.meta[2] or 90
				tinsert(legs, {
					["kind"] = step.mode,
					["continentID"] = step.from.continentID,
					["fromMapID"] = step.from.mapID,
					["fromX"] = step.from.x,
					["fromY"] = step.from.y,
					["fromWx"] = step.from.wx,
					["fromWy"] = step.from.wy,
					["mapID"] = step.from.mapID,
					["x"] = step.from.x,
					["y"] = step.from.y,
					["wx"] = step.from.wx,
					["wy"] = step.from.wy,
					["destContinentID"] = step.to.continentID,
					["destMapID"] = step.to.mapID,
					["destX"] = step.to.x,
					["destY"] = step.to.y,
					["destWx"] = step.to.wx,
					["destWy"] = step.to.wy,
					["vessel"] = tr[4],
					["fromName"] = step.from.label,
					["toName"] = step.to.label,
					["eta"] = math.max(5, math.floor(eta + 0.5)),
					["label"] = step.from.label .. " -> " .. step.to.label,
				})
			end

			i = i + 1
		end

		return legs
	end

	function impl.ComputeRoute(fromRaw, toRaw, opts)
		local from = impl.NormalizePoint(fromRaw)
		local to = impl.NormalizePoint(toRaw)
		if from == nil or to == nil then return nil, "invalid_coords" end
		local data = impl.GetData()
		local playerBit = impl.GetPlayerFactionBit()
		local speed = (opts ~= nil and opts.speed) or impl.GetTravelSpeed(from.continentID)
		local useFlights = opts == nil or opts.useFlights ~= false
		local ignoreKnown = opts ~= nil and opts.ignoreKnown == true
		local graph = {
			["vertices"] = {},
			["byCont"] = {},
			["taxiIdxByNode"] = {},
			["transportEdges"] = {},
		}

		local startIdx = AddGraphVertex(graph, {
			["type"] = "start",
			["continentID"] = from.continentID,
			["mapID"] = from.mapID,
			["x"] = from.x,
			["y"] = from.y,
			["wx"] = from.wx,
			["wy"] = from.wy,
		})

		local goalIdx = AddGraphVertex(graph, {
			["type"] = "goal",
			["continentID"] = to.continentID,
			["mapID"] = to.mapID,
			["x"] = to.x,
			["y"] = to.y,
			["wx"] = to.wx,
			["wy"] = to.wy,
			["label"] = to.label,
		})

		if useFlights then PopulateFlightVertices(graph, data, playerBit, ignoreKnown) end
		PopulateTransportVertices(graph, data, playerBit)

		local rawChain = RunMacroDijkstra(graph, data, startIdx, goalIdx, speed)
		if rawChain == nil then return nil, "unreachable" end
		local legs = CollapseChainToLegs(rawChain, speed)
		local totalEta = 0
		local unscanned, seenUnscanned = {}, {}
		local function CheckCont(cid)
			if cid == nil or seenUnscanned[cid] or impl.HasFlightDataForContinent(cid) then return end
			seenUnscanned[cid] = true
			tinsert(unscanned, cid)
		end

		CheckCont(from.continentID)
		CheckCont(to.continentID)
		for _, leg in ipairs(legs) do
			totalEta = totalEta + (leg.eta or 0)
			CheckCont(leg.continentID)
			CheckCont(leg.destContinentID)
		end

		return {
			["from"] = from,
			["to"] = to,
			["legs"] = legs,
			["totalEta"] = totalEta,
			["needsFlightScan"] = #unscanned > 0,
			["unscannedContinents"] = unscanned,
		}
	end

	function impl.SyncWaypoint()
		local active = registry.active
		if active == nil or active.legs == nil then return end
		local leg = active.legs[active.legIndex]
		if leg == nil or leg.mapID == nil or leg.x == nil or leg.y == nil then return end
		if D4 ~= nil and D4.SetTrackedWaypoint ~= nil then
			pcall(D4.SetTrackedWaypoint, D4, leg.mapID, leg.x, leg.y)
		elseif D4 ~= nil and D4.SetWaypoint ~= nil then
			pcall(D4.SetWaypoint, D4, leg.mapID, leg.x, leg.y)
		elseif C_Map ~= nil and C_Map.SetUserWaypoint ~= nil and UiMapPoint ~= nil and UiMapPoint.CreateFromCoordinates ~= nil then
			local ok = pcall(C_Map.SetUserWaypoint, UiMapPoint.CreateFromCoordinates(leg.mapID, leg.x, leg.y))
			if ok and C_SuperTrack ~= nil and C_SuperTrack.SetSuperTrackedUserWaypoint ~= nil then
				pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
			end
		end
	end

	function impl.ClearWaypoint()
		if D4 ~= nil and D4.ClearUserWaypoint ~= nil then
			pcall(D4.ClearUserWaypoint, D4)
		elseif D4 ~= nil and D4.ClearWaypoint ~= nil then
			pcall(D4.ClearWaypoint, D4)
		elseif C_Map ~= nil and C_Map.ClearUserWaypoint ~= nil then
			pcall(C_Map.ClearUserWaypoint)
		end
	end

	function impl.Start(target, opts)
		local player = impl.GetPlayerLocation()
		if player == nil then return false, "no_player_pos" end
		local route, err = impl.ComputeRoute(player, target, opts)
		if route == nil then return false, err end
		registry.active = {
			["owner"] = opts ~= nil and opts.owner or "default",
			["title"] = (opts ~= nil and opts.title) or (target ~= nil and target.label) or impl.GetMapName(target and target.mapID),
			["target"] = route.to,
			["legs"] = route.legs,
			["legIndex"] = 1,
			["totalEta"] = route.totalEta,
			["needsFlightScan"] = route.needsFlightScan,
			["unscannedContinents"] = route.unscannedContinents,
			["opts"] = opts or {},
			["updatedAt"] = GetTime ~= nil and GetTime() or 0,
		}

		impl.SyncWaypoint()
		impl.EnsureTicker()
		impl.Notify("started", registry.active)

		return true, registry.active
	end

	function impl.Stop(silent)
		if registry.active == nil then return end
		local prev = registry.active
		registry.active = nil
		impl.StopTicker()
		impl.HideTaxiHighlight()
		if not (prev.opts ~= nil and prev.opts.keepWaypoint == true) then impl.ClearWaypoint() end
		if not silent then impl.Notify("stopped", prev) end
	end

	function impl.AdvanceLeg()
		local active = registry.active
		if active == nil then return false end
		if active.legIndex >= #active.legs then
			local done = active
			registry.active = nil
			impl.StopTicker()
			impl.HideTaxiHighlight()
			if not (done.opts ~= nil and done.opts.keepWaypoint == true) then impl.ClearWaypoint() end
			impl.Notify("arrived", done)

			return true
		end

		active.legIndex = active.legIndex + 1
		active.bestLegDist = nil
		impl.SyncWaypoint()
		impl.Notify("leg", active)

		return true
	end

	function impl.Recalculate()
		local active = registry.active
		if active == nil or active.target == nil then return false end
		local player = impl.GetPlayerLocation()
		if player == nil then return false end
		local route = impl.ComputeRoute(player, active.target, active.opts)
		if route == nil then return false end
		active.legs = route.legs
		active.legIndex = 1
		active.bestLegDist = nil
		active.totalEta = route.totalEta
		active.needsFlightScan = route.needsFlightScan
		active.unscannedContinents = route.unscannedContinents
		active.updatedAt = GetTime ~= nil and GetTime() or 0
		active.lastRerouteAt = active.updatedAt
		impl.SyncWaypoint()
		impl.Notify("updated", active)

		return true
	end

	local function IsLegZoneExpected(leg, mapID)
		if mapID == nil or leg == nil then return true end
		if mapID == leg.fromMapID or mapID == leg.mapID or mapID == leg.destMapID then return true end

		return false
	end

	local function IsCloserToFutureLeg(active, player, curDist)
		if curDist == nil or curDist <= 60 then return false end
		for i = active.legIndex + 1, #active.legs do
			local fLeg = active.legs[i]
			if fLeg ~= nil and fLeg.continentID == player.continentID and fLeg.wx ~= nil and fLeg.wy ~= nil then
				local fd = SafeDist(player.wx, player.wy, fLeg.wx, fLeg.wy)
				if fd + REROUTE_SHORTCUT_MARGIN < curDist then return true end
			end
		end

		local tgt = active.target
		if tgt ~= nil and tgt.continentID == player.continentID and tgt.wx ~= nil and tgt.wy ~= nil then
			local td = SafeDist(player.wx, player.wy, tgt.wx, tgt.wy)
			if td + REROUTE_SHORTCUT_MARGIN < curDist then return true end
		end

		return false
	end

	local function MaybeSmartReroute(active, leg, player)
		local now = GetTime ~= nil and GetTime() or 0
		local since = now - (active.lastRerouteAt or active.updatedAt or 0)
		local wrongCont = leg.continentID ~= nil and player.continentID ~= leg.continentID and player.continentID ~= leg.destContinentID
		local wrongZone = not IsLegZoneExpected(leg, player.mapID)
		if wrongCont or wrongZone then
			if since >= REROUTE_ZONE_COOLDOWN then
				impl.Recalculate()

				return true
			end

			return false
		end

		if leg.wx == nil or leg.wy == nil then return false end
		local curDist = SafeDist(player.wx, player.wy, leg.wx, leg.wy)
		if active.bestLegDist == nil or curDist < active.bestLegDist then active.bestLegDist = curDist end
		if since < REROUTE_COOLDOWN then return false end
		if IsCloserToFutureLeg(active, player, curDist) then
			impl.Recalculate()

			return true
		end

		if curDist > active.bestLegDist + REROUTE_DEVIATION_DIST then
			impl.Recalculate()

			return true
		end

		return false
	end

	function impl.CheckProgress()
		local active = registry.active
		if active == nil or active.legs == nil then
			impl.StopTicker()

			return
		end

		local leg = active.legs[active.legIndex]
		if leg == nil then
			impl.Stop()

			return
		end

		local player = impl.GetPlayerLocation()
		if player == nil then return end
		local onTaxi = UnitOnTaxi ~= nil and UnitOnTaxi("player") == true
		if leg.kind == "flight" then
			if onTaxi then return end
			if player.continentID == leg.continentID and SafeDist(player.wx, player.wy, leg.destWx, leg.destWy) <= TAXI_ARRIVAL_DIST then
				impl.AdvanceLeg()

				return
			end

			MaybeSmartReroute(active, leg, player)

			return
		end

		if leg.kind == "ship" or leg.kind == "zeppelin" or leg.kind == "tram" or leg.kind == "portal" then
			local destCont = leg.destContinentID or leg.continentID
			if player.continentID == destCont then
				local destDist = SafeDist(player.wx, player.wy, leg.destWx, leg.destWy)
				if destDist <= TRANSPORT_ARRIVAL_DIST or (leg.destMapID ~= nil and player.mapID == leg.destMapID and destDist <= 450) then
					impl.AdvanceLeg()

					return
				end
			end

			MaybeSmartReroute(active, leg, player)

			return
		end

		if leg.kind == "crossing" then
			if player.mapID ~= nil and leg.destMapID ~= nil and player.mapID == leg.destMapID then
				impl.AdvanceLeg()

				return
			end

			if player.continentID == leg.continentID and SafeDist(player.wx, player.wy, leg.wx, leg.wy) <= CROSSING_ARRIVAL_DIST then
				impl.AdvanceLeg()

				return
			end

			MaybeSmartReroute(active, leg, player)

			return
		end

		if player.continentID == leg.continentID and SafeDist(player.wx, player.wy, leg.wx, leg.wy) <= WALK_ARRIVAL_DIST then
			impl.AdvanceLeg()

			return
		end

		MaybeSmartReroute(active, leg, player)
	end

	function impl.MatchTaxiSlotToNode(slotIndex, continentID, playerBit)
		local data = impl.GetData()
		if data == nil or data.nodes == nil then return nil end
		local rawName = TaxiNodeName ~= nil and TaxiNodeName(slotIndex) or nil
		if type(rawName) ~= "string" or IsSecret(rawName) then return nil end
		local lower = strlower(rawName)
		for nodeID, node in pairs(data.nodes) do
			if node[1] == continentID and impl.MatchesFaction(node[7], playerBit) then
				local enName = strlower(node[8] or "")
				local locName = registry.nodeNames[nodeID] and strlower(registry.nodeNames[nodeID]) or nil
				if lower == enName or (locName ~= nil and lower == locName) then return nodeID, rawName end
			end
		end

		local shortPart = strmatch(lower, "^([^,]+)")
		if shortPart ~= nil then
			for nodeID, node in pairs(data.nodes) do
				if node[1] == continentID and impl.MatchesFaction(node[7], playerBit) then
					local enShort = strmatch(strlower(node[8] or ""), "^([^,]+)")
					if enShort == shortPart then return nodeID, rawName end
				end
			end
		end

		return nil, rawName
	end

	local function RecordKnownNode(nodeID, name)
		local changed = false
		if type(name) == "string" and name ~= "" and registry.nodeNames[nodeID] ~= name then
			registry.nodeNames[nodeID] = name
			changed = true
		end

		if registry.knownNodes[nodeID] ~= true then
			registry.knownNodes[nodeID] = true
			changed = true
		end

		return changed
	end

	local function ProcessModernTaxiInfo(info, data, curState, reachState, slotByNode)
		if type(info) ~= "table" or not CanAccess(info.nodeID, info.state, info.name) then return false, nil end
		local nodeID = info.nodeID
		local state = info.state
		if type(nodeID) ~= "number" or data.nodes[nodeID] == nil then return false, nil end
		if slotByNode ~= nil and type(info.slotIndex) == "number" and not IsSecret(info.slotIndex) and info.slotIndex > 0 then
			slotByNode[nodeID] = info.slotIndex
		end

		if state == 0 or state == 1 or state == curState or state == reachState then
			local changed = RecordKnownNode(nodeID, info.name)
			local curID = (state == 0 or state == curState) and nodeID or nil

			return changed, curID
		end

		if type(info.name) == "string" and info.name ~= "" and registry.nodeNames[nodeID] ~= info.name then
			registry.nodeNames[nodeID] = info.name

			return true, nil
		end

		return false, nil
	end

	local function CollectTaxiMapIDs(player)
		local ids = {}
		local seen = {}
		local function Push(id)
			if type(id) == "number" and not IsSecret(id) and id > 0 and not seen[id] then
				seen[id] = true
				tinsert(ids, id)
			end
		end

		if GetTaxiMapID ~= nil then
			local ok, tid = pcall(GetTaxiMapID)
			if ok then Push(tid) end
		end

		if player ~= nil and player.mapID ~= nil then
			if C_Map ~= nil and C_Map.GetMapInfo ~= nil then
				local ok, info = pcall(C_Map.GetMapInfo, player.mapID)
				if ok and type(info) == "table" then Push(info.parentMapID) end
			end

			Push(player.mapID)
		end

		return ids
	end

	local function ScanModernTaxiMap(player, data, slotByNode)
		if C_TaxiMap == nil or C_TaxiMap.GetAllTaxiNodes == nil or data == nil or data.nodes == nil then
			return false, nil
		end

		local mapIDs = CollectTaxiMapIDs(player)
		local changed = false
		local currentNodeID = nil
		local curState = Enum ~= nil and Enum.FlightPathState ~= nil and Enum.FlightPathState.Current or 0
		local reachState = Enum ~= nil and Enum.FlightPathState ~= nil and Enum.FlightPathState.Reachable or 1
		for _, mapID in ipairs(mapIDs) do
			local ok, list = pcall(C_TaxiMap.GetAllTaxiNodes, mapID)
			if ok and type(list) == "table" and #list > 0 then
				for _, info in ipairs(list) do
					local didChange, curID = ProcessModernTaxiInfo(info, data, curState, reachState, slotByNode)
					if didChange then changed = true end
					if curID ~= nil then currentNodeID = curID end
				end

				break
			end
		end

		return changed, currentNodeID
	end

	local function FindNearestNodeForPlayer(player, data, continentID, playerBit)
		if player == nil or data == nil or data.nodes == nil then return nil end
		local bestDist = 150
		local bestID = nil
		for cid, node in pairs(data.nodes) do
			if node[1] == continentID and impl.MatchesFaction(node[7], playerBit) then
				local d = SafeDist(player.wx, player.wy, node[5], node[6])
				if d < bestDist then
					bestDist = d
					bestID = cid
				end
			end
		end

		return bestID
	end

	local function MatchTaxiSlotByPosition(slotIndex, continentID, playerBit, data)
		if TaxiNodePosition == nil or data == nil or data.nodes == nil or data.taxiBounds == nil then return nil end
		local b = data.taxiBounds[continentID]
		if b == nil then return nil end
		local ok, tx, ty = pcall(TaxiNodePosition, slotIndex)
		if not ok or type(tx) ~= "number" or type(ty) ~= "number" or not CanAccess(tx, ty) then return nil end
		local wxA = b[1] + ty * (b[2] - b[1])
		local wxB = b[2] - ty * (b[2] - b[1])
		local wy = b[4] - tx * (b[4] - b[3])
		local bestID, bestDist = nil, 450
		for cid, node in pairs(data.nodes) do
			if node[1] == continentID and impl.MatchesFaction(node[7], playerBit) then
				local dA = SafeDist(wxA, wy, node[5], node[6])
				local dB = SafeDist(wxB, wy, node[5], node[6])
				local d = dA < dB and dA or dB
				if d < bestDist then
					bestDist = d
					bestID = cid
				end
			end
		end

		return bestID
	end

	local function ProcessClassicTaxiSlot(i, player, data, continentID, playerBit, slotByNode, currentNodeID)
		local okT, nType = pcall(TaxiNodeGetType, i)
		if not okT or type(nType) ~= "string" or IsSecret(nType) then return false, currentNodeID end
		local nodeID, rawName = impl.MatchTaxiSlotToNode(i, continentID, playerBit)
		if nodeID == nil then
			nodeID = MatchTaxiSlotByPosition(i, continentID, playerBit, data)
		end

		if nodeID == nil and currentNodeID == nil and nType == "CURRENT" then
			nodeID = FindNearestNodeForPlayer(player, data, continentID, playerBit)
		end

		if nodeID == nil then return false, currentNodeID end
		slotByNode[nodeID] = i
		if nType == "CURRENT" or nType == "REACHABLE" then
			local changed = RecordKnownNode(nodeID, rawName)
			if nType == "CURRENT" then currentNodeID = nodeID end

			return changed, currentNodeID
		end

		if type(rawName) == "string" and rawName ~= "" and registry.nodeNames[nodeID] ~= rawName then
			registry.nodeNames[nodeID] = rawName

			return true, currentNodeID
		end

		return false, currentNodeID
	end

	local function ScanClassicTaxiSlots(player, data, continentID, playerBit, slotByNode, currentNodeID)
		if NumTaxiNodes == nil or TaxiNodeGetType == nil then return false, currentNodeID end
		local okN, count = pcall(NumTaxiNodes)
		if not okN or type(count) ~= "number" or IsSecret(count) or count <= 0 then return false, currentNodeID end
		local changed = false
		for i = 1, count do
			local didChange, nextID = ProcessClassicTaxiSlot(i, player, data, continentID, playerBit, slotByNode, currentNodeID)
			if didChange then changed = true end
			currentNodeID = nextID
		end

		return changed, currentNodeID
	end

	function impl.ScanCurrentTaxiMap()
		local player = impl.GetPlayerLocation()
		local continentID = player ~= nil and player.continentID or nil
		local playerBit = impl.GetPlayerFactionBit()
		local data = impl.GetData()
		local slotByNode = {}
		local changedA, currentNodeID = ScanModernTaxiMap(player, data, slotByNode)
		local changedB, nextCurrent = ScanClassicTaxiSlots(player, data, continentID, playerBit, slotByNode, currentNodeID)
		currentNodeID = nextCurrent
		local changed = changedA or changedB
		if continentID ~= nil and registry.scannedContinents[continentID] ~= true then
			registry.scannedContinents[continentID] = true
			changed = true
		end

		if changed then
			impl.SaveDB()
			impl.Notify("flightscan", continentID)
			if registry.active ~= nil then impl.Recalculate() end
		end

		return slotByNode, currentNodeID
	end

	function impl.HideTaxiHighlight()
		if registry.taxiHighlight ~= nil then registry.taxiHighlight:Hide() end
	end

	function impl.ShowTaxiHighlight(slotIndex, targetName)
		if registry.settings.highlightTaxi == false then
			impl.HideTaxiHighlight()

			return
		end

		local btn = slotIndex ~= nil and _G["TaxiButton" .. slotIndex] or nil
		if btn == nil or not btn:IsShown() then
			impl.HideTaxiHighlight()

			return
		end

		if registry.taxiHighlight == nil then
			local f = CreateFrame("Frame", nil, UIParent)
			f:SetFrameStrata("DIALOG")
			f:SetSize(36, 36)
			local ring = f:CreateTexture(nil, "OVERLAY")
			ring:SetAllPoints(f)
			ring:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
			ring:SetVertexColor(1, 0.82, 0, 1)
			ring:SetBlendMode("ADD")
			f.ring = ring
			local label = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
			label:SetPoint("BOTTOM", f, "TOP", 0, 2)
			label:SetTextColor(1, 0.86, 0.2)
			f.label = label
			registry.taxiHighlight = f
		end

		local hl = registry.taxiHighlight
		hl:SetParent(btn:GetParent() or UIParent)
		hl:SetFrameLevel((btn:GetFrameLevel() or 10) + 15)
		hl:ClearAllPoints()
		hl:SetPoint("CENTER", btn, "CENTER", 0, 0)
		hl.label:SetText(targetName or "")
		hl:Show()
	end

	local function FindSlotByTaxiName(wantName)
		if NumTaxiNodes == nil or TaxiNodeName == nil or wantName == nil then return nil end
		local count = NumTaxiNodes() or 0
		local want = strlower(wantName)
		for i = 1, count do
			local nm = TaxiNodeName(i)
			if type(nm) == "string" and not IsSecret(nm) and strlower(nm) == want then return i end
		end

		return nil
	end

	local function TryAutoTakeTaxi(targetSlot)
		if registry.settings.autoFly ~= true or TakeTaxiNode == nil then return end
		if InCombat() or (IsShiftKeyDown ~= nil and IsShiftKeyDown()) then return end
		local okT, nType = pcall(TaxiNodeGetType, targetSlot)
		if not okT or nType ~= "REACHABLE" then return end
		local function ExecuteTakeTaxi()
			if registry.active == nil or InCombat() then return end
			if IsShiftKeyDown ~= nil and IsShiftKeyDown() then return end
			if TaxiFrame ~= nil and not TaxiFrame:IsShown() then return end
			pcall(TakeTaxiNode, targetSlot)
		end

		if C_Timer ~= nil and C_Timer.After ~= nil then
			C_Timer.After(0.15, ExecuteTakeTaxi)

			return
		end

		ExecuteTakeTaxi()
	end

	function impl.OnTaxiOpened()
		local slotByNode, currentNodeID = impl.ScanCurrentTaxiMap()
		local active = registry.active
		if active == nil or active.legs == nil then
			impl.HideTaxiHighlight()

			return
		end

		local leg = active.legs[active.legIndex]
		if leg == nil or leg.kind ~= "flight" then
			impl.HideTaxiHighlight()

			return
		end

		if currentNodeID ~= nil and leg.fromNodeID ~= nil and currentNodeID ~= leg.fromNodeID then
			impl.Recalculate()
			active = registry.active
			leg = active ~= nil and active.legs ~= nil and active.legs[active.legIndex] or nil
			if leg == nil or leg.kind ~= "flight" then
				impl.HideTaxiHighlight()

				return
			end
		end

		local targetSlot = slotByNode[leg.taxiNodeID] or FindSlotByTaxiName(leg.taxiName)
		if targetSlot == nil then
			impl.HideTaxiHighlight()

			return
		end

		impl.ShowTaxiHighlight(targetSlot, leg.taxiName)
		TryAutoTakeTaxi(targetSlot)
	end

	local function PushSegment(segments, kind, x1, y1, x2, y2, isActive)
		if x1 == nil or y1 == nil or x2 == nil or y2 == nil then return end
		if SafeDist(x1, y1, x2, y2) <= 0.002 then return end
		tinsert(segments, {
			["kind"] = kind,
			["x1"] = x1,
			["y1"] = y1,
			["x2"] = x2,
			["y2"] = y2,
			["active"] = isActive,
		})
	end

	local function AppendLegSegments(segments, leg, isAct, player, viewMapID)
		local sx, sy = nil, nil
		if isAct and player ~= nil and player.continentID == leg.continentID then
			sx, sy = impl.ToMap(player.continentID, player.wx, player.wy, viewMapID)
		elseif leg.fromWx ~= nil and leg.fromWy ~= nil then
			sx, sy = impl.ToMap(leg.continentID, leg.fromWx, leg.fromWy, viewMapID)
		end

		if leg.kind == "flight" and leg.destWx ~= nil and leg.destWy ~= nil then
			local fx, fy = impl.ToMap(leg.continentID, leg.wx, leg.wy, viewMapID)
			local ex, ey = impl.ToMap(leg.continentID, leg.destWx, leg.destWy, viewMapID)
			PushSegment(segments, "walk", sx, sy, fx, fy, isAct)
			PushSegment(segments, "flight", fx, fy, ex, ey, isAct)

			return
		end

		if leg.kind == "ship" or leg.kind == "zeppelin" or leg.kind == "tram" or leg.kind == "portal" then
			local fx, fy = impl.ToMap(leg.continentID, leg.wx, leg.wy, viewMapID)
			PushSegment(segments, "walk", sx, sy, fx, fy, isAct)
			if leg.destContinentID ~= leg.continentID or leg.destWx == nil or leg.destWy == nil then return end
			local ex, ey = impl.ToMap(leg.destContinentID, leg.destWx, leg.destWy, viewMapID)
			PushSegment(segments, leg.kind, fx, fy, ex, ey, isAct)

			return
		end

		local ex, ey = impl.ToMap(leg.continentID, leg.wx, leg.wy, viewMapID)
		PushSegment(segments, leg.kind, sx, sy, ex, ey, isAct)
	end

	function impl.GetMapSegments(viewMapID)
		local active = registry.active
		if active == nil or active.legs == nil or viewMapID == nil then return nil end
		local segments = {}
		local player = impl.GetPlayerLocation()
		for idx = active.legIndex, #active.legs do
			AppendLegSegments(segments, active.legs[idx], idx == active.legIndex, player, viewMapID)
		end

		return segments
	end

	function impl.EnsureTicker()
		if registry.eventFrame == nil or registry.tickerRunning then return end
		registry.tickerRunning = true
		local elapsed = 0
		registry.eventFrame:SetScript("OnUpdate", function(_, dt)
			elapsed = elapsed + (dt or 0)
			if elapsed < UPDATE_INTERVAL then return end
			elapsed = 0
			registry.impl.CheckProgress()
		end)
	end

	function impl.StopTicker()
		registry.tickerRunning = false
		if registry.eventFrame ~= nil then registry.eventFrame:SetScript("OnUpdate", nil) end
	end

	function impl.InstallEvents()
		if registry.eventFrame ~= nil or CreateFrame == nil then return end
		local f = CreateFrame("Frame")
		f:RegisterEvent("TAXIMAP_OPENED")
		f:RegisterEvent("TAXIMAP_CLOSED")
		f:RegisterEvent("ZONE_CHANGED_NEW_AREA")
		f:RegisterEvent("PLAYER_ENTERING_WORLD")
		f:RegisterEvent("PLAYER_CONTROL_GAINED")
		f:SetScript("OnEvent", function(_, event)
			if event == "TAXIMAP_OPENED" then
				registry.impl.OnTaxiOpened()
			elseif event == "TAXIMAP_CLOSED" then
				registry.impl.HideTaxiHighlight()
			elseif registry.active ~= nil then
				registry.impl.CheckProgress()
			end
		end)

		registry.eventFrame = f
	end

	return impl
end

if registry.version < VERSION then
	registry.impl = BuildNavImpl()
	registry.version = VERSION
	registry.impl.InstallEvents()
end

function D4:NavRegisterDB(getDB)
	if type(getDB) ~= "function" then return end
	tinsert(registry.dbs, getDB)
	registry.impl.LoadDB()
end

function D4:NavRegisterCallback(callback)
	if type(callback) ~= "function" then return end
	for _, existing in ipairs(registry.callbacks) do
		if existing == callback then return end
	end

	tinsert(registry.callbacks, callback)
end

function D4:NavSetOption(key, value)
	if type(key) ~= "string" then return end
	registry.settings[key] = value
end

function D4:NavGetOption(key)
	return registry.settings[key]
end

function D4:NavComputeRoute(from, to, opts)
	return registry.impl.ComputeRoute(from, to, opts)
end

function D4:NavStart(target, opts)
	return registry.impl.Start(target, opts)
end

function D4:NavStop(silent)
	registry.impl.Stop(silent)
end

function D4:NavSkipLeg()
	return registry.impl.AdvanceLeg()
end

function D4:NavRecalculate()
	return registry.impl.Recalculate()
end

function D4:NavGetState()
	return registry.active
end

function D4:NavHasFlightDataForContinent(continentID)
	return registry.impl.HasFlightDataForContinent(continentID)
end

function D4:NavGetKnownNodes()
	return registry.knownNodes
end

function D4:NavDebug()
	local knownCount = 0
	for _, v in pairs(registry.knownNodes) do
		if v == true then knownCount = knownCount + 1 end
	end

	local scanned = {}
	for cid, v in pairs(registry.scannedContinents) do
		if v == true then tinsert(scanned, tostring(cid)) end
	end

	local p = registry.impl.GetPlayerLocation()
	local spd = registry.impl.GetTravelSpeed(p and p.continentID)
	local act = registry.active
	local legsStr = "none"
	if act ~= nil and act.legs ~= nil then
		local parts = {}
		for i, l in ipairs(act.legs) do
			tinsert(parts, format("%d:%s(%ds)", i, tostring(l.kind), tonumber(l.eta) or 0))
		end

		legsStr = table.concat(parts, " -> ")
	end

	return format("fl=%s known=%d scanned=[%s] spd=%.1f legs=%s", tostring(registry.impl.GetFlavor()), knownCount, table.concat(scanned, ","), spd, legsStr)
end

function D4:NavGetMapSegments(viewMapID)
	return registry.impl.GetMapSegments(viewMapID)
end

function D4:NavWorldToMap(continentID, wx, wy, viewMapID)
	return registry.impl.ToMap(continentID, wx, wy, viewMapID)
end

function D4:NavGetPlayerCoords()
	local p = registry.impl.GetPlayerLocation()
	if p == nil then return nil end

	return p.continentID, p.wx, p.wy
end

function D4:NavFormatEta(seconds)
	local s = math.max(0, math.floor((tonumber(seconds) or 0) + 0.5))
	if s < 60 then return format("%ds", s) end
	local m = math.floor(s / 60)
	local r = s % 60
	if m < 60 then
		if r == 0 then return format("%dm", m) end

		return format("%dm %02ds", m, r)
	end

	local h = math.floor(m / 60)
	local rm = m % 60

	return format("%dh %02dm", h, rm)
end
