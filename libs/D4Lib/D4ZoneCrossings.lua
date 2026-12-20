local _, D4 = ...
local REGISTRY_KEY = "D4ZoneCrossingsRegistry"
local shared = _G[REGISTRY_KEY]
if type(shared) ~= "table" then
	local zoneCrossings = {}
	shared = {
		zoneCrossings = zoneCrossings,
		resolvedCrossings = {},
	}

	_G[REGISTRY_KEY] = shared
	zoneCrossings[1411] = {
	{0.352, 0.425, 1413},
	{0.456, 0.124, 1454},
}

zoneCrossings[1412] = {
	{0.691, 0.606, 1413, forever = {0.671, 0.626}},
	{0.378, 0.33, 1456, "South", up = true, forever = {0.376, 0.39}},
	{0.406, 0.202, 1456, "North", up = true, forever = {0.4, 0.312}},
	{0.28, 0.227, 1443, foreverOnly = true},
	{0.44, 0.13, 1442, foreverOnly = true},
}

zoneCrossings[1413] = {
	{0.413, 0.587, 1412},
	{0.499, 0.785, 1445},
	{0.442, 0.916, 1441, "The Great Lift"},
	{0.364, 0.276, 1442},
	{0.489, 0.072, 1440},
	{0.627, 0.193, 1411},
}

zoneCrossings[1416] = {
	{0.808, 0.343, 1422},
	{0.519, 0.689, 1424},
	{0.818, 0.776, 1424, "Ravenholdt Manor"},
}

zoneCrossings[1417] = {
	{0.455, 0.89, 1437, "Thandol Span"},
	{0.21, 0.307, 1424},
	{0.297, 0.676, 1417, "Faldir's Cove", "Just follow the path west"},
}

zoneCrossings[1418] = {
	{0.512, 0.149, 1432},
	{0.054, 0.612, 1427},
}

zoneCrossings[1419] = {
	{0.523, 0.108, 1435},
}

zoneCrossings[1420] = {
	{0.835, 0.707, 1422, "The Bulwark"},
	{0.62, 0.651, 1458},
	{0.55, 0.728, 1421},
}

zoneCrossings[1421] = {
	{0.664, 0.799, 1424},
	{0.678, 0.051, 1420},
}

zoneCrossings[1422] = {
	{0.442, 0.872, 1416},
	{0.287, 0.576, 1420, "The Bulwark"},
	{0.698, 0.504, 1423},
	{0.654, 0.865, 1425},
}

zoneCrossings[1423] = {
	{0.119, 0.728, 1422, forever = {0.091, 0.618}},
}

zoneCrossings[1424] = {
	{0.847, 0.319, 1425},
	{0.549, 0.114, 1416},
	{0.138, 0.463, 1421},
	{0.811, 0.562, 1417},
	{0.756, 0.247, 1416, "Ravenholdt Manor"},
}

zoneCrossings[1425] = {
	{0.242, 0.305, 1422},
	{0.065, 0.616, 1424},
	{0.707, 0.638, 1425, "The Overlook Cliffs", "Follow the westward path"},
	{0.77, 0.611, 1425, "Follow the eastward path"},
}

zoneCrossings[1426] = {
	{0.844, 0.312, 1432, "North Gate Pass"},
	{0.823, 0.536, 1432, "South Gate Pass"},
	{0.306, 0.346, 1437, "You will die!"},
	{0.534, 0.352, 1455},
}

zoneCrossings[1427] = {
	{0.786, 0.175, 1432, "Requires Key to Searing Gorge"},
	{0.337, 0.791, 1428, "Blackrock Mountain"},
	{0.689, 0.54, 1418},
}

zoneCrossings[1428] = {
	{0.784, 0.779, 1433},
	{0.297, 0.405, 1427, "Blackrock Mountain"},
}

zoneCrossings[1429] = {
	{0.211, 0.797, 1436},
	{0.933, 0.724, 1433},
	{0.326, 0.498, 1453},
}

zoneCrossings[1430] = {
	{0.321, 0.354, 1431},
	{0.589, 0.423, 1435},
}

zoneCrossings[1431] = {
	{0.08, 0.639, 1436},
	{0.447, 0.88, 1434},
	{0.943, 0.104, 1433},
	{0.885, 0.41, 1430},
}

zoneCrossings[1432] = {
	{0.185, 0.831, 1427, "Requires Key to Searing Gorge"},
	{0.205, 0.175, 1426, "North Gate Pass"},
	{0.469, 0.77, 1418},
	{0.216, 0.663, 1426, "South Gate Pass"},
	{0.255, 0.11, 1437, "Dun Algaz"},
}

zoneCrossings[1433] = {
	{0.086, 0.882, 1431, forever = {0.046, 0.852}},
	{0.034, 0.732, 1429, forever = {0.034, 0.712}},
	{0.474, 0.144, 1428, forever = {0.416, 0.099}},
	{0.44, 0.11, 2548, foreverOnly = true},
}

zoneCrossings[1434] = {
	{0.393, 0.066, 1431},
}

zoneCrossings[1435] = {
	{0.038, 0.612, 1430},
	{0.335, 0.749, 1419},
	{0.675, 0.085, 2548, up = true, foreverOnly = true},
}

zoneCrossings[1436] = {
	{0.621, 0.18, 1429},
	{0.68, 0.629, 1431},
}

zoneCrossings[1437] = {
	{0.514, 0.104, 1417, "Thandol Span"},
	{0.561, 0.704, 1432, "Dun Algaz"},
}

zoneCrossings[1438] = {
	{0.56, 0.898, 1457},
	{0.363, 0.545, 1457},
}

zoneCrossings[1439] = {
	{0.434, 0.941, 1440},
	{0.376, 0.949, 1440},
	{0.278, 0.93, 1440, "The Zoram Strand"},
}

zoneCrossings[1440] = {
	{0.292, 0.149, 1439},
	{0.424, 0.712, 1442, "The Talondeep Path"},
	{0.559, 0.303, 1448},
	{0.943, 0.474, 1447},
	{0.687, 0.869, 1413},
	{0.207, 0.162, 1439},
	{0.096, 0.108, 1439, "Twilight Shore"},
}

zoneCrossings[1441] = {
	{0.75, 0.934, 1446},
	{0.084, 0.12, 1444},
	{0.323, 0.24, 1413, "The Great Lift", up = true},
}

zoneCrossings[1442] = {
	{0.803, 0.925, 1413},
	{0.305, 0.755, 1443},
	{0.783, 0.429, 1440, "The Talondeep Path"},
	{0.38, 0.679, 1442, "Sun Rock Retreat", "Mountain Pass (Horde Only)"},
}

zoneCrossings[1443] = {
	{0.535, 0.06, 1442},
	{0.417, 0.945, 1444},
}

zoneCrossings[1444] = {
	{0.45, 0.078, 1443},
	{0.888, 0.412, 1441},
}

zoneCrossings[1445] = {
	{0.301, 0.472, 1413},
}

zoneCrossings[1446] = {
	{0.507, 0.225, 1441},
	{0.272, 0.578, 1449},
}

zoneCrossings[1447] = {
	{0.107, 0.754, 1440},
}

zoneCrossings[1448] = {
	{0.651, 0.084, 1452, "Timbermaw Hold"},
	{0.546, 0.893, 1440},
}

zoneCrossings[1449] = {
	{0.706, 0.787, 1446},
	{0.295, 0.224, 1451},
}

zoneCrossings[1450] = {
	{0.358, 0.725, {1448, 1452}, "Timbermaw Hold"},
}

zoneCrossings[1451] = {
	{0.817, 0.161, 1449},
}

zoneCrossings[1452] = {
	{0.28, 0.346, 1448, "Timbermaw Hold"},
}

zoneCrossings[1453] = {
	{0.624, 0.724, 1429, forever = {0.744, 0.924}},
}

zoneCrossings[1454] = {
	{0.525, 0.838, 1411},
	{0.182, 0.607, 1413},
}

zoneCrossings[1455] = {
	{0.22, 0.776, 1426},
}

zoneCrossings[1456] = {
	{0.358, 0.629, 1412, "South"},
	{0.514, 0.314, 1412, "North"},
}

zoneCrossings[1457] = {
	{0.304, 0.415, 1438, "Rut'theran Village"},
	{0.87, 0.359, 1438},
}

zoneCrossings[1458] = {
	{0.663, 0.053, 1420},
}

zoneCrossings[1941] = {
	{0.488, 0.911, 1942},
	{0.568, 0.498, 1954},
}

zoneCrossings[1942] = {
	{0.476, 0.841, 1423},
	{0.485, 0.133, 1941},
}

zoneCrossings[1943] = {
	{0.37, 0.471, 1947, "Seat of the Naaru"},
	{0.248, 0.495, 1947, "The Vault of Lights"},
	{0.426, 0.055, 1950},
}

zoneCrossings[1944] = {
	{0.404, 0.86, 1952, "Razorthorn Trail"},
	{0.068, 0.505, 1946},
}

zoneCrossings[1946] = {
	{0.813, 0.645, 1944},
	{0.821, 0.909, 1952},
	{0.697, 0.354, 1949, "Blades' Run"},
	{0.409, 0.311, 1949, "Blade Tooth Canyon"},
	{0.212, 0.706, 1951},
	{0.68, 0.87, 1951},
}

zoneCrossings[1947] = {
	{0.761, 0.556, 1943, "Seat of the Naaru"},
	{0.351, 0.749, 1943, "The Vault of Lights"},
}

zoneCrossings[1948] = {
	{0.228, 0.287, 1952},
}

zoneCrossings[1949] = {
	{0.374, 0.806, 1946, "Blade Tooth Canyon"},
	{0.518, 0.748, 1946, "Blades' Run"},
	{0.825, 0.288, 1953},
}

zoneCrossings[1950] = {
	{0.655, 0.927, 1943},
}

zoneCrossings[1951] = {
	{0.336, 0.179, 1946},
	{0.776, 0.771, 1952},
	{0.724, 0.367, 1946},
	{0.776, 0.558, 1955, "Aldor"},
}

zoneCrossings[1952] = {
	{0.707, 0.495, 1948},
	{0.584, 0.194, 1944, "Razorthorn Trail"},
	{0.204, 0.564, 1951},
	{0.332, 0.063, 1946},
	{0.349, 0.135, 1955},
	{0.383, 0.267, 1955},
}

zoneCrossings[1953] = {
	{0.228, 0.557, 1949},
}

zoneCrossings[1954] = {
	{0.727, 0.86, 1941},
}

zoneCrossings[1955] = {
	{0.624, 0.08, 1952},
	{0.791, 0.576, 1952},
	{0.231, 0.496, 1951, "Aldor"},
	{0.684, 0.652, 1952},
	{0.712, 0.22, 1952},
	{0.764, 0.433, 1952},
}

	zoneCrossings[2548] = {
		{0.16, 0.69, 1433, foreverOnly = true},
		{0.253, 0.71, 1435, foreverOnly = true},
		{0.32, 0.3, 1418, up = true, foreverOnly = true},
	}
end

local zoneCrossings = shared.zoneCrossings
local resolvedCrossings = shared.resolvedCrossings
function D4:GetZoneCrossings(uiMapID)
	if uiMapID == nil or zoneCrossings[uiMapID] == nil then return nil end
	if resolvedCrossings[uiMapID] == nil then
		local forever = D4:IsForever()
		local list = {}
		for _, row in ipairs(zoneCrossings[uiMapID]) do
			if forever or not row.foreverOnly then
				if forever and row.forever ~= nil then
					local copy = {}
					for key, value in pairs(row) do
						copy[key] = value
					end

					copy[1], copy[2] = row.forever[1], row.forever[2]
					row = copy
				end

				tinsert(list, row)
			end
		end

		resolvedCrossings[uiMapID] = list
	end

	return resolvedCrossings[uiMapID]
end
