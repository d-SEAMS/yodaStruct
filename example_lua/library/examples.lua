-- Runs one of the examples in example_lua/ and checks its answers against the
-- crystal, or against a count that does not use the same function.
--
--   lua examples.lua NAME OUTPUT_DIR/
local dseams = require("dseams")
local core = dseams.core

local name, out = arg[1], arg[2]
assert(name and out, "usage: examples.lua NAME OUTPUT_DIR/")

local confined_water = "input/traj/exampleTraj.lammpstrj" -- oxygen is type 2

-- What the example prints, for the ones that write no file.
local printed = {}
local show = print
function print(line)
  printed[#printed + 1] = line
  show(line)
end

local function printed_number(pattern)
  local total
  for _, line in ipairs(printed) do
    local number = line:match(pattern)
    if number then total = (total or 0) + tonumber(number) end
  end
  return assert(total, "nothing printed matches " .. pattern)
end

-- The library adds a row to a table, or a frame to a dump, for each run.
local function last_row(path)
  local last
  for line in io.lines(path) do
    if line:find("%S") then last = line end
  end
  local row = {}
  for word in last:gmatch("%S+") do row[#row + 1] = tonumber(word) end
  return row
end

local function last_frame(path)
  local atoms, columns
  for line in io.lines(path) do
    local header = line:match("^ITEM: ATOMS (.*)")
    if header then
      atoms, columns = {}, {}
      for word in header:gmatch("%S+") do columns[#columns + 1] = word end
    elseif line:find("^ITEM:") then
      columns = nil
    elseif columns then
      local atom, k = {}, 0
      for word in line:gmatch("%S+") do
        k = k + 1
        atom[columns[k]] = tonumber(word) or word
      end
      atoms[#atoms + 1] = atom
    end
  end
  return atoms
end

local function equal_rows(path, expected)
  local row = table.concat(last_row(path), " ")
  assert(row == expected, string.format("%s has %q, want %q", path, row, expected))
end

local checks = {}

-- For each ring size a table has the size, the number of blocks, how many are
-- deformed, and the percentage of the tube length.
function checks.iceNanotube()
  local strict = last_row(out .. "strict/topoINT/nPrisms.dat")
  local shape = last_row(out .. "shape/topoINT/nPrisms.dat")
  assert(#strict == 17 and #shape == 17, "three- to six-rings")
  assert(strict[6] == 4 and strict[7] > 0, "no square prism in the tube")
  for k = 2, 14, 4 do
    local size = strict[k]
    assert(size == shape[k])
    assert(strict[k + 2] == 0, "the strict criterion takes no deformed block")
    assert(shape[k + 1] - shape[k + 2] == strict[k + 1],
           "the blocks that are not deformed are the strict ones, ring size " .. size)
    assert(shape[k + 3] <= 100, "longer than the tube")
    -- All blocks have one height. Each percentage has six digits.
    assert(math.abs(shape[k + 3] * strict[k + 1] - strict[k + 3] * shape[k + 1])
             <= 1e-5 * shape[k + 3] * strict[k + 1], "ring size " .. size)
  end
end

-- Structure II has 136 molecules, 144 pentagons and 16 hexagons in a unit
-- cell: 16 cages of 12 pentagons and 8 of 12 pentagons and 4 hexagons, with
-- every face between two cages.
function checks.bulkPrimitiveRings()
  local molecules = dseams.read("input/traj/clathrate-thf.lammpstrj", {type = 1}).nop
  local cells = molecules // 136
  assert(cells > 0 and molecules == 136 * cells)
  equal_rows(out .. "bulkTopo/num_rings.dat", string.format("1 3 0 4 0 5 %d 6 %d", 144 * cells, 16 * cells))
end

-- A perfect cubic crystal: one cluster, double-diamond cages only, and every
-- molecule in one.
function checks.bulkTopologicalCriterion()
  equal_rows(out .. "clusterStats.dat", "1 4096 1 4096 4096")
  local topology = last_row(out .. "topology/bulkTopo/cageData.dat")
  assert(topology[3] > 0, "no double-diamond cage")
  local expected = string.format("1 0 %d 0 0 0", topology[3])
  equal_rows(out .. "topology/bulkTopo/cageData.dat", expected)
  equal_rows(out .. "matching/bulkTopo/cageData.dat", expected)
  local atoms = last_frame(out .. "matching/bulkTopo/dumpFiles/dump-1.lammpstrj")
  assert(#atoms == 4096)
  for _, atom in ipairs(atoms) do assert(atom.type == 2, "atom " .. atom.id .. " is in no cage") end
end

-- The same crystal is cubic before and after the correction, and its cluster
-- is moved to the centre of the box.
function checks.chillPlus()
  equal_rows(out .. "bop/chillPlus.txt", "1 4096 0 0 0 0 0 4096")
  equal_rows(out .. "bop/supaaChill.txt", "1 4096 0 0 0 0 0 4096")
  for _, file in ipairs({"waterChillP", "waterSupaaP", "largestIce"}) do
    local atoms = last_frame(out .. file .. ".lammpstrj")
    assert(#atoms == 4096, file)
    for _, atom in ipairs(atoms) do assert(atom.type == "Ic", file .. " atom " .. atom.id) end
  end
  local cloud = dseams.read("input/traj/mW_cubic.lammpstrj", {type = 1})
  for k, axis in ipairs({"x", "y", "z"}) do
    local sum = 0
    for _, atom in ipairs(last_frame(out .. "largestIce.lammpstrj")) do sum = sum + atom[axis] end
    local centre = cloud:boxLow()[k] + cloud:box()[k] / 2
    -- Six digits of a coordinate below 100 are right to half of 1e-4.
    assert(math.abs(sum / 4096 - centre) < 1e-4, axis .. " of the centroid")
  end
end

-- The three-rings are the triangles of the hydrogen-bond network and the
-- four-rings are its squares without a diagonal.
function checks.monolayer()
  local cloud = dseams.read(confined_water, {type = 2})
  local network = core.neighbourListByIndex(cloud, dseams.hbonds(cloud, {
    path = confined_water, cutoff = 3.5, type = 2, h_type = 1,
  }))
  local bonded = {}
  for i = 1, #network do
    bonded[i] = {}
    for j = 2, #network[i] do bonded[i][network[i][j] + 1] = true end
  end
  local triangles, squares = 0, 0
  for a = 1, #bonded do
    for c = a + 1, #bonded do
      local common = {}
      for b in pairs(bonded[a]) do
        if bonded[c][b] then common[#common + 1] = b end
      end
      if bonded[a][c] then
        triangles = triangles + #common
      else
        for i = 1, #common do
          for j = i + 1, #common do
            if not bonded[common[i]][common[j]] then squares = squares + 1 end
          end
        end
      end
    end
  end
  -- A triangle is found from each of three bonds, a square from two diagonals.
  triangles, squares = triangles // 3, squares // 2
  assert(squares > 0, "no square in the network")
  for _, plane in ipairs({"XY", "XZ", "YZ"}) do
    local row = last_row(out .. "topoMonolayer/coverageArea" .. plane .. ".dat")
    assert(#row == 7 and row[2] == 3 and row[3] == triangles and row[5] == 4 and row[6] == squares,
           string.format("%s has %d and %d rings, want %d and %d", plane, row[3], row[6], triangles, squares))
    assert(row[7] > 0 and row[7] < 100, "area in " .. plane)
  end

  -- Oxygens do not overlap, and the first shell is one hydrogen bond away.
  local highest, at, bins
  for line in io.lines(out .. "topoMonolayer/rdf.dat") do
    if line:find("^#") then
      highest, at, bins = 0, 0, 0
    else
      local r, g = line:match("^(%S+) (%S+)$")
      r, g = tonumber(r), tonumber(g)
      bins = bins + 1
      assert(r > 2.4 or g == 0, "a pair of oxygens at " .. r)
      if r < 3.5 and g > highest then highest, at = g, r end
    end
  end
  assert(bins == 240 and at > 2.7 and at < 2.9, "first peak at " .. at)
end

-- One template for each molecule, 3 x 3 radial products for each of the seven
-- angular channels, and one q6 for each molecule.
function checks.structureDesc()
  local molecules = dseams.read(confined_water, {type = 2}).nop
  assert(printed_number("^template %S+ (%d+)$") == molecules)
  assert(printed_number("^soap terms (%d+)$") == 3 * 3 * 7)
  assert(printed_number("^voronoi q6 atoms (%d+)$") == molecules)
end

-- The selected molecules are those with an atom in the slab and the others of
-- every ring that has an oxygen in it.
function checks.selection()
  for system, width in pairs({["clathrate-thf"] = 34.728, ["tiny-selectionTest"] = 31.728}) do
    local path = "input/traj/" .. system .. ".lammpstrj"
    local oxygens = dseams.read(path, {type = 1})
    local bonds = dseams.hbonds(oxygens, {path = path, cutoff = 3.5, type = 1, h_type = 2})
    local atoms, expected = {}, {}
    for _, atom in ipairs(last_frame(path)) do
      atoms[atom.id] = atom
      atom.in_slab = atom.x >= 0 and atom.x <= width
      if atom.in_slab then expected[atom.mol] = true end
    end
    for _, ring in ipairs(core.ringNetwork(core.neighbourListByIndex(oxygens, bonds), 6)) do
      local touches, members = false, {}
      for k, i in ipairs(ring) do
        members[k] = atoms[bonds[i + 1][1]] -- a row starts with its own ID
        touches = touches or members[k].in_slab
      end
      if touches then
        for _, atom in ipairs(members) do expected[atom.mol] = true end
      end
    end

    local dir = out .. system .. "/selection/"
    local selected, line = {}, nil
    for text in io.lines(dir .. "IDtextFiles/molID-1.dat") do line = text end
    for word in line:gmatch("%S+") do
      local first, last = word:match("^(%d+):?(%d*)$")
      for id = tonumber(first), tonumber(last) or tonumber(first) do selected[id] = true end
    end
    for id in pairs(expected) do assert(selected[id], system .. " lacks molecule " .. id) end
    for id in pairs(selected) do assert(expected[id], system .. " has molecule " .. id) end
    for _, atom in ipairs(last_frame(dir .. "dumpFiles/dump-1.lammpstrj")) do
      assert(atom.inSlice == (selected[atom.mol] and 1 or 0), system .. " atom " .. atom.id)
    end
  end
end

-- Two six-rings for each site of a perfect diamond network.
function checks.fennel()
  local sites = printed_number("^fennel sites=(%d+)")
  assert(sites == 4096 and printed_number("rings=(%d+)$") == 2 * sites)
end

-- These two assert as they go.
function checks.full_api()
  equal_rows(out .. "bop/chill.txt", "1 4096 0 0 0 4096")
  equal_rows(out .. "bop/chillNamed.txt", "1 4096 0 0 0 4096")
  assert(printed[#printed] == "full_api: done")
end

function checks.fennel_full()
  equal_rows(out .. "bop/chill.txt", "1 4096 0 0 0 4096")
  assert(printed[#printed] == "fennel_full: done")
end

local check = assert(checks[name], "no example has the name " .. name)
local script = "example_lua/" .. name .. "/script"
arg = {[0] = script, out}
local file = io.open(script .. ".lua")
if file then
  file:close()
  dofile(script .. ".lua")
else
  dofile("src/include/external/fennel/fennel.lua").dofile(script .. ".fnl")
end
check()
show("example " .. name .. " agrees")
