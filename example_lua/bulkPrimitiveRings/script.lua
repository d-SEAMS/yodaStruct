-- Primitive rings of a bulk hydrogen-bond network, here a structure II
-- clathrate hydrate of tetrahydrofuran. A unit cell of structure II has 144
-- pentagons and 16 hexagons, the faces of its cages.
--
--   lua example_lua/bulkPrimitiveRings/script.lua [OUTPUT_DIR/]
--
-- Writes bulkTopo/num_rings.dat, the number of rings of each size, and a
-- LAMMPS data file with a type for each atom.
local dseams = require("dseams")
local core = dseams.core

local out = arg and arg[1] or "runOne/"
local trajectory = "input/traj/clathrate-thf.lammpstrj"
local oxygen, hydrogen = 1, 2 -- LAMMPS types
local cutoff = 3.5 -- oxygen to oxygen, in Angstrom
local max_ring = 6
local first, last, step = 1, 1, 1

for frame = first, last, step do
  local cloud = dseams.read(trajectory, {frame = frame, type = oxygen})
  local bonds = dseams.hbonds(cloud, {
    path = trajectory, frame = frame, cutoff = cutoff, type = oxygen, h_type = hydrogen,
  })
  local network = core.neighbourListByIndex(cloud, bonds)
  local rings = core.ringNetwork(network, max_ring)
  core.bulkRingNumberAnalysis(out, rings, network, cloud, max_ring, first)
end
