-- Cages of bulk ice in the largest ice cluster of a frame: double-diamond cages
-- (cubic ice) and hexagonal cages (hexagonal ice) in the network of primitive
-- six-rings. Rings are slow to find in a dense liquid, so the cluster is
-- taken first.
--
--   lua example_lua/bulkTopologicalCriterion/script.lua [OUTPUT_DIR/]
--
-- topology/ has the counts of the topological network criterion in
-- bulkTopo/cageData.dat. matching/ has those of topological unit matching,
-- which also overlays each cage on the reference in templates/ and writes the
-- RMSD of each atom to bulkTopo/dumpFiles/.
local dseams = require("dseams")
local core = dseams.core

local out = arg and arg[1] or "runOne/"
local trajectory = "input/traj/mW_cubic.lammpstrj"
local water = 1 -- LAMMPS type
local cutoff = 3.5 -- first shell, in Angstrom
local first, last, step = 1, 1, 1

for frame = first, last, step do
  local cloud = dseams.read(trajectory, {frame = frame, type = water})
  local neighbours = dseams.neighbors(cloud, {cutoff = cutoff, type = water})
  -- The two outputs: the cluster and its neighbour list by index.
  local cluster, bonds = core.PointCloud.new(), {}
  core.clusterAnalysis(out, cluster, cloud, neighbours, bonds, cutoff, first, "q6")
  local rings = core.ringNetwork(bonds, 6)
  core.bulkTopologicalNetworkCriterion(out .. "topology/", rings, bonds, cluster, first, true)
  core.bulkTopoUnitMatching(out .. "matching/", rings, bonds, cluster, first, true, true)
end
