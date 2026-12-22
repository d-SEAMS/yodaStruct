-- Prisms of quasi-one-dimensional ice (an ice nanotube). The hydrogen-bond
-- network of a frame gives primitive rings, and two rings of one size that are
-- bonded atom by atom make a prism block.
--
--   lua example_lua/iceNanotube/script.lua [OUTPUT_DIR/]
--
-- The strict criterion needs every bond between the two rings. Shape matching
-- also takes a block with missing bonds, when it overlaps a perfect prism.
-- Each writes topoINT/nPrisms.dat, which has for every ring size the number of
-- blocks, how many of them are deformed, and the percentage of the tube length
-- that they cover, and a LAMMPS data file with a type for each atom.
local dseams = require("dseams")
local core = dseams.core

local out = arg and arg[1] or "runOne/"
local trajectory = "input/traj/exampleTraj.lammpstrj"
local oxygen, hydrogen = 2, 1 -- LAMMPS types
local cutoff = 3.5 -- oxygen to oxygen, in Angstrom
local max_ring = 6
local first, last, step = 1, 1, 1

local origin -- ID of the atom that stays at the start of the axis
for frame = first, last, step do
  local cloud = dseams.read(trajectory, {frame = frame, type = oxygen})
  local bonds = dseams.hbonds(cloud, {
    path = trajectory, frame = frame, cutoff = cutoff, type = oxygen, h_type = hydrogen,
  })
  origin = origin or bonds[1][1]
  local network = core.neighbourListByIndex(cloud, bonds)
  local rings = core.ringNetwork(network, max_ring)
  core.prismAnalysis(out .. "strict/", rings, network, cloud, max_ring, origin, first, frame, false)
  core.prismAnalysis(out .. "shape/", rings, network, cloud, max_ring, origin, first, frame, true)
end
