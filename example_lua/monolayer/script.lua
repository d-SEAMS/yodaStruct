-- Rings and radial distribution function of water confined to a slab. The
-- polygons of the hydrogen-bond network are counted by size, with the area
-- they cover in each plane as a percentage of the confining sheet.
--
--   lua example_lua/monolayer/script.lua [OUTPUT_DIR/]
--
-- Writes coverageAreaXY.dat, coverageAreaXZ.dat, coverageAreaYZ.dat and
-- rdf.dat under topoMonolayer/, and a LAMMPS data file with a type for each
-- atom.
local dseams = require("dseams")
local core = dseams.core

local out = arg and arg[1] or "runOne/"
local trajectory = "input/traj/exampleTraj.lammpstrj"
local oxygen, hydrogen = 2, 1 -- LAMMPS types
local cutoff = 3.5 -- oxygen to oxygen, in Angstrom
local max_ring = 4
local sheet_area = 50 * 50 -- of the confining sheet, in Angstrom^2
local rdf_cutoff, bin_width = 12, 0.05 -- in Angstrom, below half the box
local first, last, step = 1, 1, 1

local rdf = {} -- each frame adds its share of the mean
for frame = first, last, step do
  local cloud = dseams.read(trajectory, {frame = frame, type = oxygen})
  local bonds = dseams.hbonds(cloud, {
    path = trajectory, frame = frame, cutoff = cutoff, type = oxygen, h_type = hydrogen,
  })
  local network = core.neighbourListByIndex(cloud, bonds)
  local rings = core.ringNetwork(network, max_ring)
  core.ringAnalysis(out, rings, network, cloud, max_ring, sheet_area, first)
  core.calcRDF(out, rdf, cloud, rdf_cutoff, bin_width, first, last)
end
