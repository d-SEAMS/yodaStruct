-- A neighbour list, ring list or value list is a Lua table, or the container
-- userdata that a raw binding returns. Every workflow function takes both and
-- gives one answer. An output list is filled in place, so the caller's
-- variable holds the result.
--
--   lua workflow_containers.lua OUTPUT_DIR/
local dseams = require("dseams")
local core = dseams.core

local out = assert(arg[1], "the output directory, with the slash at the end")
os.execute(string.format("mkdir -p %q", out))

local ice_path = "input/traj/mW_cubic.lammpstrj"
local water_path = "input/traj/exampleTraj.lammpstrj"
local cutoff = 3.5

local function read(path)
  local file = assert(io.open(path, "r"))
  local text = file:read("a")
  file:close()
  return text
end

local function rows_of(container)
  local rows = {}
  for i = 1, #container do
    rows[i] = {}
    for j = 1, #container[i] do rows[i][j] = container[i][j] end
    rows[i] = table.concat(rows[i], " ")
  end
  return table.concat(rows, "\n")
end

-- Runs `case` on the list as a table and as userdata and returns its answer.
local function both(name, as_table, as_userdata, case)
  assert(type(as_table) == "table", name .. ": the first list is a table")
  assert(type(as_userdata) == "userdata", name .. ": the second list is userdata")
  local answer = case(as_table, "table")
  assert(case(as_userdata, "userdata") == answer, name .. " differs between a table and userdata")
  return answer
end

-- The usertypes are on the module table, so a script needs no global.
for _, name in ipairs({"PointCloud", "RingUpdater", "AffiliationUpdater"}) do
  assert(core[name] ~= nil and core[name].new ~= nil, "dseams.core has no " .. name)
end
assert(core.PointCloud.new().nop == 0)

-- CHILL and CHILL+ on confined water, against the helpers that build their
-- own neighbour list.
do
  local function frame() return dseams.read(water_path, {type = 2}) end
  local as_table = core.neighListO(cutoff, frame(), 2)
  local as_userdata = core.neighborList(cutoff, frame(), 2)
  for rule, states in pairs({
    chill = dseams.chill(frame(), {type = 2}),
    chillPlus = dseams.chill_plus(frame(), {type = 2}),
  }) do
    local answer = both(rule, as_table, as_userdata, function(list)
      local cloud = frame()
      core[rule .. "_cij"](cloud, list, false)
      core[rule .. "_iceType"](cloud, list, out, 1, false, rule .. ".txt")
      return table.concat(cloud:iceTypes(), " ")
    end)
    assert(answer == table.concat(states, " "), rule .. " differs from the helper")
  end

  local q6 = core.averageQ6(frame(), as_userdata, false)
  local q6_table = {}
  both("averageQ6", as_table, as_userdata, function(list)
    local values = core.averageQ6(frame(), list, false)
    assert(#values == 250, "one value for each molecule")
    for i = 1, #values do
      q6_table[i] = values[i]
      -- The mean of four normalised correlations.
      assert(math.abs(values[i]) <= 1 + 1e-12, "average q6 of molecule " .. i)
    end
    return table.concat(q6_table, " ")
  end)
  both("modifyChill", q6_table, q6, function(values)
    local cloud = frame()
    core.chillPlus_cij(cloud, as_table, false)
    core.chillPlus_iceType(cloud, as_table, out, 1, false, "chillPlus.txt")
    core.modifyChill(cloud, values)
    return table.concat(cloud:iceTypes(), " ")
  end)
end

-- Every molecule of a perfect cubic crystal is in the largest ice cluster, so
-- its list is the four neighbours of each of the 4096 sites.
local ice = dseams.read(ice_path, {type = 1})
local ice_table = core.neighListO(cutoff, ice, 1)
local ice_userdata = core.neighborList(cutoff, ice, 1)
do
  local cluster = core.PointCloud.new()
  local bonds, bonds_userdata = {}, core.neighborList(cutoff, dseams.read(water_path, {type = 2}), 2)
  both("clusterAnalysis", bonds, bonds_userdata, function(output, shape)
    local list = shape == "table" and ice_table or ice_userdata
    core.clusterAnalysis(out, cluster, ice, list, output, cutoff, 1, "q6")
    assert(cluster.nop == 4096 and #output == 4096,
           string.format("a cluster of %d with %d rows in the %s", cluster.nop, #output, shape))
    return rows_of(output)
  end)
  for i = 1, #bonds do
    assert(bonds[i][1] == i - 1 and #bonds[i] == 5, "four neighbours in row " .. i)
  end

  both("recenterCluster", bonds, bonds_userdata, function(list, shape)
    local centred = core.PointCloud.new()
    core.clusterAnalysis(out, centred, ice, ice_table, {}, cutoff, 1, "q6")
    core.recenterCluster(centred, list)
    os.remove(out .. shape .. ".lammpstrj")
    core.writeDump(centred, out, shape .. ".lammpstrj")
    return read(out .. shape .. ".lammpstrj")
  end)

  -- A shorter result leaves no row of the longer one behind.
  local water = dseams.read(water_path, {type = 2})
  core.clusterAnalysis(out, cluster, water, core.neighListO(cutoff, water, 2), bonds, cutoff, 1, "q6")
  assert(cluster.nop < 250 and #bonds == cluster.nop,
         string.format("a cluster of %d with %d rows", cluster.nop, #bonds))

  for _, wrong in ipairs({1, "list", true}) do
    local ok, message = pcall(core.clusterAnalysis, out, cluster, ice, ice_table, wrong, cutoff, 1, "q6")
    assert(not ok and tostring(message):find("iceNeighbourList", 1, true), tostring(message))
  end
end

-- The bulk criterion on the same crystal.
do
  local network = core.neighbourListByIndex(ice, ice_table)
  both("bulkTopologicalNetworkCriterion", core.ringNetwork(network, 6), core.getPrimitiveRings(network, 6),
       function(rings, shape)
    local dir = out .. "cages-" .. shape .. "/"
    os.remove(dir .. "bulkTopo/cageData.dat")
    core.bulkTopologicalNetworkCriterion(dir, rings, network, ice, 1, true)
    return read(dir .. "bulkTopo/cageData.dat")
  end)
end

-- The two slice selections. CHILL+ limited to the slice classifies the
-- oxygens in it and leaves the others alone, which shows the selection.
do
  local path = "input/traj/tiny-selectionTest.lammpstrj"
  local low, high, none = {0, 0, 0}, {31.728, 0, 0}, {0, 0, 0}
  local function molecules()
    local all = core.readLammpsTrj(path, 1)
    local oxygen = core.getPointCloudAtomsOfOneAtomType(all, core.PointCloud.new(), 1, false, none, none)
    local hydrogen = core.getPointCloudAtomsOfOneAtomType(all, core.PointCloud.new(), 2, false, none, none)
    return all, oxygen, hydrogen
  end
  local _, oxygen, hydrogen = molecules()
  local neighbours = core.neighListO(cutoff, oxygen, 1)
  local network = core.neighbourListByIndex(oxygen, core.getHbondNetworkFromClouds(oxygen, hydrogen, neighbours))
  local rings, rings_userdata = core.ringNetwork(network, 6), core.getPrimitiveRings(network, 6)
  assert(#rings > 0, "no rings to select")

  both("selectAtomsInSliceWithRingEdgeAtoms", rings, rings_userdata, function(list, shape)
    local all, sites = molecules()
    core.selectAtomsInSliceWithRingEdgeAtoms(out .. shape .. "-", list, sites, all, low, high, false)
    return read(out .. shape .. "-selection/IDtextFiles/molID-1.dat")
  end)
  local states = both("selectEdgeAtomsInRingsWithinSlice", rings, rings_userdata, function(list)
    local _, sites = molecules()
    core.selectEdgeAtomsInRingsWithinSlice(list, sites, sites, low, high, true)
    core.getCorrelPlus(sites, neighbours, true)
    return table.concat(core.getIceTypePlusNoPrint(sites, neighbours, true), " ")
  end)
  local _, outside = states:gsub("unclassified", "")
  assert(outside > 0 and outside < oxygen.nop, outside .. " oxygens outside the slice")
end

-- The RDF of several frames is the mean of theirs, summed in the caller's
-- list, which starts empty.
do
  local function rdf(first, last)
    local values = {}
    for frame = first, last do
      core.calcRDF(out, values, dseams.read(ice_path, {frame = frame, type = 1}), 12, 0.05, first, last)
    end
    assert(#values == 240, #values .. " bins")
    return values
  end
  -- The number of frames scales each term by an exact half.
  local first, second, mean = rdf(1, 1), rdf(2, 2), rdf(1, 2)
  for i = 1, 240 do
    assert(mean[i] == (first[i] + second[i]) / 2, "bin " .. i)
  end

  -- After the first frame a container of another length is emptied.
  local values = core.averageQ6(ice, ice_table, false)
  assert(type(values) == "userdata" and #values == 4096)
  core.calcRDF(out, values, dseams.read(ice_path, {frame = 2, type = 1}), 12, 0.05, 1, 2)
  assert(#values == 240)
  for i = 1, 240 do assert(values[i] == second[i] / 2, "bin " .. i) end

  local ok, message = pcall(core.calcRDF, out, 1, ice, 12, 0.05, 1, 1)
  assert(not ok and tostring(message):find("rdfValues", 1, true), tostring(message))
end

-- writeHistogram appends to files in the working directory, so it runs in
-- the output directory: a value for each site and one for each neighbour.
do
  local code = [[
    local core = require("dseams").core
    local cloud = core.readLammpsTrjO(arg[1], 1, 1)
    local list = core.neighListO(3.5, cloud, 1)
    core.getCorrelPlus(cloud, list, false)
    local q6 = {}
    for i, value in ipairs(core.averageQ6(cloud, list, false)) do q6[i] = value end
    core.writeHistogram(cloud, list, q6)
  ]]
  local file = assert(io.open(out .. "histogram.lua", "w"))
  file:write(code)
  file:close()
  local pipe = assert(io.popen("pwd"))
  local root = pipe:read("l")
  pipe:close()
  local expected = {["cij.txt"] = 4 * 4096, ["q3.txt"] = 4096, ["q6.txt"] = 4096}
  for name in pairs(expected) do os.remove(out .. name) end
  assert(os.execute(string.format("cd %q && %q histogram.lua %q", out, arg[-1], root .. "/" .. ice_path)))
  for name, count in pairs(expected) do
    local _, lines = read(out .. name):gsub("\n", "")
    assert(lines == count, string.format("%s has %d lines, want %d", name, lines, count))
  end
end

print("workflow_containers: tables and userdata agree")
