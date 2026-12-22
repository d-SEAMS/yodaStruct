-- Structure descriptors of a frame: the crystal template that fits each shell,
-- the SOAP power spectrum of one atom, and q6 with Voronoi weights.
--
--   lua example_lua/structureDesc/script.lua
local dseams = require("dseams")
local core = dseams.core

local trajectory = "input/traj/exampleTraj.lammpstrj"
local oxygen = 2 -- LAMMPS type
local cutoff = 3.5 -- first shell, in Angstrom

local cloud = dseams.read(trajectory, {type = oxygen})
local neighbours = dseams.neighbors(cloud, {cutoff = cutoff, type = oxygen})

local counts = {}
for _, hit in ipairs(core.classifyTemplates(cloud, neighbours, 12)) do
  counts[hit.name] = (counts[hit.name] or 0) + 1
end
for name, count in pairs(counts) do
  print(string.format("template %s %d", name, count))
end

local spectrum = core.soapSpectrum(cloud, 0, neighbours, 3, 6, cutoff)
print(string.format("soap terms %d", #spectrum))

local q6 = core.steinhardtQlVoronoi(cloud, cutoff, 6)
print(string.format("voronoi q6 atoms %d", #q6.ql))
