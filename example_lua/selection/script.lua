-- Molecules with an atom in a slab of the box, together with the others of every
-- hydrogen-bonded ring that has an oxygen in the slab. A slab cut this way keeps
-- its rings whole.
--
--   lua example_lua/selection/script.lua [OUTPUT_DIR/]
--
-- Each system has a directory with the molecule IDs in
-- selection/IDtextFiles/molID-FRAME.dat, for the LAMMPS group command, and a
-- dump in selection/dumpFiles/ with 1 in the last column for every selected
-- atom.
local dseams = require("dseams")
local core = dseams.core

local out = arg and arg[1] or "runOne/"
local oxygen, hydrogen = 1, 2 -- LAMMPS types
local cutoff = 3.5 -- oxygen to oxygen, in Angstrom
local max_ring = 6
local first, last, step = 1, 1, 1
local everywhere = {0, 0, 0} -- an axis with equal bounds is not limited

for name, width in pairs({["clathrate-thf"] = 34.728, ["tiny-selectionTest"] = 31.728}) do
  for frame = first, last, step do
    local all = core.readLammpsTrj("input/traj/" .. name .. ".lammpstrj", frame)
    local function atoms(kind)
      return core.getPointCloudAtomsOfOneAtomType(all, core.PointCloud.new(), kind, false, everywhere, everywhere)
    end
    local oxygens = atoms(oxygen)
    local neighbours = dseams.neighbors(oxygens, {cutoff = cutoff, type = oxygen})
    local bonds = core.getHbondNetworkFromClouds(oxygens, atoms(hydrogen), neighbours)
    local rings = core.ringNetwork(core.neighbourListByIndex(oxygens, bonds), max_ring)
    core.selectAtomsInSliceWithRingEdgeAtoms(out .. name .. "/", rings, oxygens, all,
                                             {0, 0, 0}, {width, 0, 0}, false)
  end
end
