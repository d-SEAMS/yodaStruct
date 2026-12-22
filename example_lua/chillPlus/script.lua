-- CHILL+ states of bulk ice, their correction by the averaged q6 order
-- parameter, and the largest ice cluster.
--
--   lua example_lua/chillPlus/script.lua [OUTPUT_DIR/]
--
-- bop/chillPlus.txt and bop/supaaChill.txt count the states of a frame before
-- and after the correction. waterChillP.lammpstrj and waterSupaaP.lammpstrj
-- have the state of each molecule, and largestIce.lammpstrj has the largest
-- cluster with its centroid at the centre of the box.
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

  core.chillPlus_cij(cloud, neighbours, false)
  core.chillPlus_iceType(cloud, neighbours, out, first, false, "chillPlus.txt")
  core.writeDump(cloud, out, "waterChillP.lammpstrj")

  core.modifyChill(cloud, core.averageQ6(cloud, neighbours, false))
  core.percentage_Ice(cloud, out, first, false, "supaaChill.txt")
  core.writeDump(cloud, out, "waterSupaaP.lammpstrj")

  local cluster, bonds = core.PointCloud.new(), {}
  core.clusterAnalysis(out, cluster, cloud, neighbours, bonds, cutoff, first, "q6")
  core.recenterCluster(cluster, bonds)
  core.writeDump(cluster, out, "largestIce.lammpstrj")
end
