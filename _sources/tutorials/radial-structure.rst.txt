====================================
Measure ion coordination and density
====================================


Use the d-SEAMS library :cite:p:`goswamiDSEAMSDeferredStructural2020` to
measure the radial distribution from cations to anions, count unlike
neighbours in a shell, and count cations from a slab density profile.

Follow the `quickstart <../quickstart.rst>`_ to load the library.
Run the examples from the yodaStruct checkout. The shipped
``input/traj/tiny-ions.lammpstrj`` frame has two cations of type 1 and two
anions of type 2 in a periodic cube with 10 Å sides.

Read both ion types and measure their coordination
--------------------------------------------------

Pass ``all = true`` to keep both types. ``type_i`` identifies the central
sites and ``type_j`` identifies their neighbours. The RDF is dimensionless
and the running coordination is the mean number of type-2 sites within
each shell's outer edge per type-1 site. Both Lua functions return shell
centres in ``r``. For uniform bins, multiply the one-based bin index by
the bin width to get its outer edge.

Save the two Lua blocks together as ``ion_structure.lua`` and run
``lua ion_structure.lua``. Use a 4 Å RDF range and eight bins. Distances
use the minimum image in the periodic cube. Each cation is :math:`\sqrt{2}` Å
from its nearest anion, so the running count in the third bin, with
outer edge 1.5 Å, is one.

.. code:: lua

    local dseams = require("dseams")
    local cloud = dseams.read("input/traj/tiny-ions.lammpstrj", {all = true})
    assert(cloud.nop == 4)

    local options = {type_i = 1, type_j = 2, cutoff = 4.0, bins = 8}
    local rdf = dseams.rdf(cloud, options)
    local running = dseams.running_cn(cloud, options)
    local shell_bin = 3
    local shell_edge = shell_bin * options.cutoff / options.bins
    print(string.format("RDF bins: %d", #rdf.g))
    print(string.format("Anions within %.1f Å per cation: %.2f", shell_edge, running.cn[shell_bin]))

Recover the cation count from the slab density
----------------------------------------------

This profile divides the box into two equal slabs perpendicular to z.
``rho`` holds the number density of each slab, in Å⁻³. Multiply each
value by its slab volume in Å³ and sum the results to recover the
cation count.

.. code:: lua

    local profile = dseams.density(cloud, {type = 1, bins = 2, axis = "z"})
    local box = cloud:box()
    local slab_volume = box[1] * box[2] * box[3] / #profile.rho
    local cations = (profile.rho[1] + profile.rho[2]) * slab_volume
    print(string.format("Cations recovered from the density: %.0f", cations))

::

    RDF bins: 8
    Anions within 1.5 Å per cation: 1.00
    Cations recovered from the density: 2

Read the same running coordination in Fennel
--------------------------------------------

Save this block as ``ion_structure.fnl``. Fennel loads the same Lua
module and uses the same bin indexing.

.. code:: fennel

    (local dseams (require :dseams))
    (local cloud (dseams.read "input/traj/tiny-ions.lammpstrj" {:all true}))
    (local options {:type_i 1 :type_j 2 :cutoff 4.0 :bins 8})
    (local running (dseams.running_cn cloud options))
    (local shell-bin 3)
    (local shell-edge (/ (* shell-bin options.cutoff) options.bins))
    (print (string.format "Anions within %.1f Å per cation: %.2f"
                          shell-edge (. running.cn shell-bin)))

.. code:: bash

    lua -e 'dofile("src/include/external/fennel/fennel.lua").dofile("ion_structure.fnl")'

The Fennel example prints the same 1.00 anions per cation at 1.5 Å.

See the `References <../references.rst>`_ for publications.
