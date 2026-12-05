=================================
Measure periodic Voronoi geometry
=================================


The ordinary Voronoi cell of a generator contains positions closer
to that site than any other. The d-SEAMS engine
:cite:p:`goswamiDSEAMSDeferredStructural2020` constructs certified
periodic cells. VORO++ :cite:p:`rycroftVoro2009` describes the reference
periodic construction.

Tessellate a one-site cube
--------------------------

The provided fixture contains one generator in a periodic cube of
side 3 Å. The six sides of its cell touch translated images of the
same generator, so the image shifts distinguish the six neighbours.

.. code:: lua

    local dseams = require("dseams")
    local cloud = dseams.read("input/traj/voronoi-one.lammpstrj", {all = true})
    local cells = dseams.voronoi(cloud)
    print(string.format("Volume: %.1f", cells.volumes[1]))
    print(string.format("Surface area: %.1f", cells.surface_areas[1]))
    print(string.format("Image faces: %d", #cells.face_areas))

From the binding checkout, save this as ``measure_voronoi.lua`` and run
``lua measure_voronoi.lua`` with the library paths from
`quickstart <../quickstart.rst>`_.

::

    Volume: 27.0
    Surface area: 54.0
    Image faces: 6

.. figure:: ../_static/voronoi-one-site.svg
   :alt: One-site periodic cube showing a Voronoi cell and its six translated neighbouring generators.

   The single periodic Voronoi cell fills its box.

Inspect a periodic face
-----------------------

The ``volumes`` and ``surface_areas`` arrays are in input site order.
``site_offsets`` delimits face rows, and ``face_offsets`` delimits vertex
rows. Both offset arrays count from zero. The ``neighbours`` array uses
one-based frame indices. The ``shifts`` array contains lattice image
triples, and ``vertex_offsets`` contains Cartesian displacements from
the owning generator (angstrom).

Append this block to the script:

.. code:: lua

    local face = cells.site_offsets[1] + 1
    local first = cells.face_offsets[face] + 1
    local last = cells.face_offsets[face + 1]
    print("Vertices on first face: " .. (last - first + 1))

::

    Vertices on first face: 4

The initial search radius is estimated from site density. Specify
``seed_radius`` in angstrom to change the starting radius; the native
engine expands the search until each cell can be certified.
For water in a pore, include framework sites if they should bound
the water cells; then select the water generator rows.
The inverse cell volume measures local packing, not phase identity.

Fennel
------

.. code:: fennel

    (local dseams (require :dseams))
    (local cloud (dseams.read "input/traj/voronoi-one.lammpstrj" {:all true}))
    (local cells (dseams.voronoi cloud))
    (print (string.format "Volume: %.1f" (. cells.volumes 1)))

Save the block as ``measure_voronoi.fnl`` and run it with the Fennel
compiler as shown in `Call dseams from Fennel <../howto/fennel.rst>`_.

See the `References <../references.rst>`_ for publications.
