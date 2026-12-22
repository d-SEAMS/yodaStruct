=================
require("dseams")
=================


``require("dseams")`` loads ``lua/dseams.lua`` on ``dseams_core``.
``require("yoda")`` loads the same table.

Cage flags are hexagonal cage (HC) and double-diamond cage (DDC).
The chill bond-order classifier (CHILL) and CHILL+ return state
names. Pair correlation here means a radial distribution function (RDF).

Fennel call shape lives in `Fennel <../howto/fennel.rst>`_.
Compiled names on ``dseams.core`` live in
`Compiled registrations <lua-functions.rst>`_.

Public names
------------

.. code:: lua

    local dseams = require("dseams")
    local cloud = dseams.read("input/traj/exampleTraj.lammpstrj", {type = 2})
    local types = dseams.chill_plus(cloud, {cutoff = 3.5, type = 2})
    local nl = dseams.core.neighListO(3.5, cloud, 2)

``read``
    suffix-dispatching loader.

``has_chemfiles``
    true when this build reads PDB, GRO, and DCD through chemfiles.

``has_readcon``
    true when this build reads ``.con`` through readcon-core.

``neighbors``
    cutoff neighbour list by atom ID.

``neighbors_pair``
    I-J cutoff neighbour list.

``cn``
    site-site coordination number.

``rdf``
    partial three-dimensional RDF.

``running_cn``
    running integral of that pair correlation.

``knn``
    k-nearest graph by atom ID.

``chill_plus``
    CHILL+ state names, no output file.

``chill``
    CHILL labels, no dump on disk.

``cages``
    seeded HC/DDC per-atom flags.

``cages_by_signature``
    closed cages selected by their face census.

``guest_occupancy``
    assign guest atoms to periodic cage centres.

``fingerprint``
    label-independent bonded-topology keys.

``topology_library``
    serialize topology keys under a label.

``classify_topology``
    name atoms from one or more key libraries.

``ion_environment``
    classify ion hydration shells by ice flags.

``shell_ring_census``
    count rings that intersect a shell.

``hbonds``
    hydrogen-bond adjacency table.

``directed_hbonds``
    donor, hydrogen and acceptor IDs and geometry.

``hbond_lifetime``
    streaming lifetime accumulator.

``voronoi``
    certified periodic cell and image-resolved face geometry.

``density``
    Cartesian number-density profile.

``site_table``
    parse a type-to-site mapping.

``pairs``
    mutual nearest cation-anion pairs.

``domain``
    largest mapped-site domain statistics.

``core``
    ``require("dseams_core")``; compiled registrations.

These names form the public surface. Locals in ``lua/dseams.lua``
(``suffix``, ``opts``) stay private. Callers may drop the option
table. Defaults match ``lua/dseams.lua``.

Call the compiled functions on ``dseams.core``. They are not globals.

Calling conventions
-------------------

PointCloud userdata
~~~~~~~~~~~~~~~~~~~

Readers return a ``PointCloud`` userdata. ``dseams.core.PointCloud.new()``
makes an empty one for a function that fills it, such as
``clusterAnalysis``, ``getPointCloudAtomsOfOneAtomType`` and the
``readFrame*`` readers.
``dseams.core.RingUpdater.new(maxDepth)`` and
``dseams.core.AffiliationUpdater.new()`` make the incremental ring and
cage updaters.

PointCloud userdata fields:

``nop``
    particle count.

``currentFrame``
    frame index just read.

``box()``
    box lengths, 3-number table.

``boxLow()``
    box origin, 3-number table.

``iceTypes()``
    per-particle state name strings.

``iceTypes()`` yields one of ``cubic``, ``hexagonal``, ``water``,
``interfacial``, ``clathrate``, ``interClathrate``, ``reCubic``, ``reHex``,
``unclassified``.

Tables vs userdata
~~~~~~~~~~~~~~~~~~

A neighbour list, a ring list or a list of values has one of two
shapes: a Lua table, or the container userdata that holds a C++
vector. Both accept ``#`` and ``ipairs``.

Every name on ``dseams.core`` takes both shapes. The list goes in **by value**, so the function never changes the caller's copy.

Two functions fill a list for the caller. ``calcRDF`` adds the share of
each frame to ``rdfValues``, which starts empty. ``clusterAnalysis`` writes
the neighbour list of the cluster to ``iceNeighbourList``. A table is
refilled and a container is changed in place. Any other value raises an
error that names the argument.

Most names hand back a Lua table. ``neighborList`` (the other spelling of
``neighListO``), ``getPrimitiveRings`` (the other spelling of
``ringNetwork``), ``averageQ6``, ``shellRingCensus``, ``periodicCentroid`` and
``indicesOf`` hand back container userdata.

Wrapped names spell optionals in Lua (``sol::optional``). A raw bind
skips the C++ default arguments. Names without a Lua wrapper need every
argument the bound C++ signature requires.

``read(path[, opts])``
----------------------

Suffix-dispatching loader. Returns a ``PointCloud``.

..
   # proseguard:off proselint.Uncomparables

.. table::

    +--------------------------------+-----------------------------------------+-----------------------------------------------------------------------------------------------------------+
    | suffix                         | backend                                 | notes                                                                                                     |
    +================================+=========================================+===========================================================================================================+
    | ``.xyz``                       | ``readXYZ``                             | the file; ``opts.frame`` unused                                                                           |
    +--------------------------------+-----------------------------------------+-----------------------------------------------------------------------------------------------------------+
    | ``.con``                       | ``readCon``                             | missing unless this tree compiled readcon                                                                 |
    +--------------------------------+-----------------------------------------+-----------------------------------------------------------------------------------------------------------+
    | ``.pdb`` / ``.gro`` / ``.dcd`` | ``readChemfiles``                       | absent without chemfiles; ``opts.type`` defaults to ``-1`` (keep all)                                     |
    +--------------------------------+-----------------------------------------+-----------------------------------------------------------------------------------------------------------+
    | other (LAMMPS dump)            | ``readLammpsTrj`` or ``readLammpsTrjO`` | ``opts.all = true`` keeps all atoms. Otherwise ``opts.type`` selects a type; nil tries type 2 then type 1 |
    +--------------------------------+-----------------------------------------+-----------------------------------------------------------------------------------------------------------+

``opts.frame`` is the 1-based frame index (default 1). ``opts.all = true``
calls ``core.readLammpsTrj`` and keeps every atom. Otherwise
``opts.type`` is the LAMMPS type ID to keep. The helper has no
region filter.

A dump slice that shrinks ``nop`` is
``dseams.core.readLammpsTrjreduced(path, frame, type, true, lo, hi)``.
``core.readLammpsTrjO`` takes the same five arguments after the path
and sets ``inSlice``. ``lo == hi`` leaves that direction open.
``{0,0,0}`` / ``{50,0,0}`` is ``x`` in ``[0, 50]``, with ``y`` and ``z`` open.
The type argument is any LAMMPS type (the ``O`` is historical).

..
   # proseguard:on proselint.Uncomparables

``neighbors(cloud[, opts])``
----------------------------

Cutoff neighbour list by atom ID. Calls
``core.neighListO(opts.cutoff or 3.5, cloud, opts.type or 1)``.
Hands back a Lua table of rows (self ID first).

Pair neighbours
---------------

``neighbors_pair(cloud[, opts])`` returns an I-J cutoff neighbour list. Calls
``core.neighListPair(opts.cutoff or 3.5, cloud, opts.type_i or 1, opts.type_j or 2)``. Like-type pairs reuse ``neighListO``.

``cn(cloud[, opts])``
---------------------

Site-site coordination number. Calls ``core.calcCN`` with
``opts.type_i`` (default 1), ``opts.type_j`` (default 2),
``opts.cutoff`` (default 4.5), and ``opts.bins`` (default
``floor(cutoff / 0.1)``). ``rhoJ`` is ``nJ / volume`` from the
partial RDF.

``rdf(cloud[, opts])``
----------------------

Partial three-dimensional radial distribution function. Calls
``core.calcRDF3D`` with ``opts.type_i`` (default 1), ``opts.type_j``
(default 2), ``opts.cutoff`` (default 12.0), and ``opts.bins`` (default
``floor(cutoff / 0.05)``). Hands back ``{r = r, g = g}``.

Running coordination number
---------------------------

``running_cn(cloud[, opts])`` integrates the partial ``g_IJ``.
Shared options and defaults match ``rdf``. The call is
``core.calcRunningCN``. Hands back ``{r = r, cn = cn}``, with
``rhoJ = nJ / volume``.

``knn(cloud[, opts])``
----------------------

..
   # proseguard:off proselint.Uncomparables

k-nearest graph by atom ID. Calls ``core.kNearestNeighbourList``.

- ``opts.k`` defaults to 4

- ``opts.cutoff`` (candidate cutoff) defaults to 5.0

- ``opts.type`` defaults to 1

- ``opts.mutual`` defaults to ``true``; the boolean ``false`` selects the union graph

CHILL+
------

``chill_plus(cloud[, opts])`` builds ``neighbors(cloud, opts)``, runs
``core.getCorrelPlus(cloud, nl, false)``, and returns
``core.getIceTypePlusNoPrint(cloud, nl, false)`` (1-based array of
state names). Writes no file. Mutates ``cloud``.

..
   # proseguard:on proselint.Uncomparables

``chill(cloud[, opts])``
------------------------

Same pipeline with ``core.getCorrel`` and ``core.getIceTypeNoPrint``.
Mutates ``cloud``. Writes no file.

``cages(cloud[, opts])``
------------------------

..
   # proseguard:off proselint.Uncomparables

Seeded HC/DDC membership. Builds mutual and union k-nearest graphs
(``opts.k`` 4, ``opts.cutoff`` 5.0, ``opts.type`` 1), converts each to an
index list, keeps six-membered rings, and calls
``core.seededCageAffiliation``. Hands back a table ``{hc = hc, ddc = ddc}``
of per-atom flags.

``opts.complete`` is the fifth argument of
``seededCageAffiliation``. The default is ``false``. ``true`` runs the
engine ring-adjacent walk: the last vertex of a six-ring whose
other vertices already carry an HC or DDC label.

.. code:: lua

    local dseams = require("dseams")
    local cloud = dseams.read("input/traj/exampleTraj.lammpstrj", {type = 2})
    local aff = dseams.cages(cloud, {type = 2})
    local filled = dseams.cages(cloud, {type = 2, complete = true})

``cages_by_signature(cloud, spec[, opts])``
-------------------------------------------

Closed polyhedra whose faces match a ring-size census. ``spec`` is a
comma-separated census such as ``"4:6,6:8"``, or one of the named
signatures ``"sodalite"``, ``"alpha"``, ``"512"``, ``"51262"``, ``"hc"``, and
``"ddc"``. The helper builds a cutoff neighbour graph with
``opts.cutoff`` (default 3.5) and ``opts.type`` (default 1), converts it
to cloud indices, enumerates primitive rings through ``opts.max_ring``
(default 8), and calls ``core.findBySignature``.

The result is an array of
``{signature=, faces=, vertices=, certificate=}`` tables. The ``"hc"``
and ``"ddc"`` names select the corresponding TUM finders.

.. code:: lua

    local sod = dseams.cages_by_signature(cloud, "sodalite", {type = 1})
    print(#sod, sod[1] and #sod[1].vertices)

``guest_occupancy(cloud, cages, guests[, opts])``
-------------------------------------------------

Assign guest atoms such as methane, THF, or ions to cages. ``cages``
is an array of zero-based cloud-index lists and ``guests`` is an array
of zero-based cloud indices. Each guest is assigned to the nearest
periodic cage centroid within ``opts.radius`` (default 4.0).

The result is
``{guestsPerCage=, cageOfGuest=, centreDistance=, occupied=, multiply=, free=}``.
``cageOfGuest`` contains zero-based cage indices and uses ``-1`` for a
free guest. ``core.periodicCentroid(cloud, atoms)`` computes a centroid
after unwrapping every cage atom to its minimum image about the first
atom.

``fingerprint(rows[, opts])``
-----------------------------

Compute label-independent topology keys for a bonded graph represented
as index rows, such as the result of ``core.neighbourListByIndex``.
``opts.hops`` defaults to 2 and ``opts.max_ring`` defaults to 7.
``opts.colours`` may supply one integer class per row so vertices of
different species cannot match.

The result is
``{key=, method=, atomKeys=, classes=, ringCensus=, hops=}``. ``method``
is ``"nauty"`` when the engine links nauty and ``"wl"`` otherwise.

``topology_library(rows, label[, opts])``
-----------------------------------------

Serialize the frame's distinct topology keys under ``label``.
``opts.library`` may contain an existing library to extend. ``opts.hops``,
``opts.max_ring``, and ``opts.colours`` have the same meanings and defaults
as for ``fingerprint``.

``classify_topology(rows, library[, opts])``
--------------------------------------------

Name every atom from a key-library string. ``library`` may instead be a
Lua sequence of library strings made at different hop counts; in that
case the deepest library containing an atom's key supplies its name and
``opts.hops`` is ignored.

The result is ``{labels=, counts=, depth=, matched=}``. An unmatched atom
has an empty string in ``labels``, depth 0, and contributes to
``counts.unmatched``.

.. code:: lua

    local lib2 = dseams.topology_library(rows, "Ic", {hops = 2})
    local lib3 = dseams.topology_library(rows, "Ic", {hops = 3})
    local named = dseams.classify_topology(rows, {lib2, lib3})
    print(named.matched, named.depth[1])

``ion_environment(cloud, ice, ions[, opts])``
---------------------------------------------

Classify each ion from its first water shell against ``ice``, a
one-based per-atom boolean list. ``ions`` contains zero-based cloud
indices. ``opts.type`` is the water atom type (default 1), and
``opts.cutoff`` is the shell radius (default 3.5). A shell is ``"ice"``
when every member is labelled, ``"liquid"`` when none is labelled, and
``"front"`` otherwise.

The result is
``{ion=, shell=, iceFraction=, state=, members=, nIce=, nFront=, nLiquid=}``.
``members[i]`` lists ion ``i``'s shell.

``shell_ring_census(rings, shell[, opts])``
-------------------------------------------

Count rings that have at least one vertex in ``shell``. ``rings`` and
``shell`` contain zero-based cloud indices, as returned by
``core.ringNetwork`` and ``ion_environment``. Rings larger than
``opts.max_ring`` (default 7) are ignored. ``census[s + 1]`` is the count
of rings of size ``s``. Passing ``env.members[i]`` as ``shell`` gives the
hydration-shell ring census for ion ``i``.

``seededCageAffiliation(strictRings, strictNList, permRings, permNList[, ringAdjacentCompletion])``
---------------------------------------------------------------------------------------------------

Compiled name on ``dseams.core``. Mutual-graph seeds, permissive-graph
fill. Hands back ``{hc = hc, ddc = ddc}``, each a 1-based array of
per-atom flags of length ``cloud.nop``.

Those per-atom flags are the return table.
``seededCageAffiliation`` takes the four ring and neighbour
arguments by value. A nested Lua table and a container
userdata both bind.

The fifth argument is ``ringAdjacentCompletion``, a boolean that
defaults to ``false`` when the call drops it. Pass ``true`` and the
accepted labels go through ``ring::ringAdjacentCompletion`` on the
permissive six-rings. HC flags and DDC flags run as two walks. The
walk is the all-but-one rule: a six-ring whose vertices all carry
that cage label but one fills the last vertex, and the walk
repeats until a fixed point.

.. code:: lua

    local dseams = require("dseams")
    local core = dseams.core
    local cloud = dseams.read("input/traj/exampleTraj.lammpstrj", {type = 2})
    local strict = core.neighbourListByIndex(
      cloud, core.kNearestNeighbourList(cloud, 4, 5.0, 2, true)
    )
    local union = core.neighbourListByIndex(
      cloud, core.kNearestNeighbourList(cloud, 4, 5.0, 2, false)
    )
    local function six(rings)
      local out = {}
      for _, ring in ipairs(rings) do
        if #ring == 6 then out[#out + 1] = ring end
      end
      return out
    end
    local strict_rings = six(core.ringNetwork(strict, 6))
    local union_rings = six(core.ringNetwork(union, 6))
    local aff = core.seededCageAffiliation(strict_rings, strict, union_rings, union)
    local filled = core.seededCageAffiliation(
      strict_rings, strict, union_rings, union, true
    )

``dseams.cages`` passes ``opts.complete or false`` as that fifth
argument. ``example_lua/library/topology.lua`` calls the compiled
name with ``true``.

..
   # proseguard:on proselint.Uncomparables

Worked examples: one script for each workflow
---------------------------------------------

Each directory under ``example_lua/`` has a script for one workflow. A
script takes the directory for its output files, with the slash at the
end:

.. code:: bash

    lua example_lua/chillPlus/script.lua runOne/

.. table::

    +---------------------------------------------------+--------------------------------------------------------------------------------+
    | Script                                            | Workflow                                                                       |
    +===================================================+================================================================================+
    | ``iceNanotube/script.lua``                        | prism blocks of an ice nanotube, by the strict criterion and by shape matching |
    +---------------------------------------------------+--------------------------------------------------------------------------------+
    | ``bulkPrimitiveRings/script.lua``                 | primitive rings of a structure II clathrate, by size                           |
    +---------------------------------------------------+--------------------------------------------------------------------------------+
    | ``bulkTopologicalCriterion/script.lua``           | HC and DDC cages, clusters of cages, and the RMSD from a perfect cage          |
    +---------------------------------------------------+--------------------------------------------------------------------------------+
    | ``chillPlus/script.lua``                          | CHILL+ states, the average q6 correction, and the largest ice cluster          |
    +---------------------------------------------------+--------------------------------------------------------------------------------+
    | ``monolayer/script.lua``                          | ring coverage and in-plane RDF of monolayer ice                                |
    +---------------------------------------------------+--------------------------------------------------------------------------------+
    | ``selection/script.lua``                          | molecules of a slab with the rings that cross it                               |
    +---------------------------------------------------+--------------------------------------------------------------------------------+
    | ``structureDesc/script.lua``                      | neighbours, hydrogen bonds and rings of one frame                              |
    +---------------------------------------------------+--------------------------------------------------------------------------------+
    | ``full_api/script.lua``                           | most of the names on ``dseams.core``                                           |
    +---------------------------------------------------+--------------------------------------------------------------------------------+
    | ``fennel/script.fnl``, ``fennel_full/script.fnl`` | the same library from Fennel                                                   |
    +---------------------------------------------------+--------------------------------------------------------------------------------+

``example_lua/library/examples.lua`` runs a script and checks its
answers. The meson suite is ``examples``:

.. code:: bash

    meson test -C bbdir --suite examples

Worked example: the ring chain
------------------------------

``legacy_chain.lua`` under ``example_lua/library/`` passes the
two shapes of a list through one chain. The script reads
``input/traj/exampleTraj.lammpstrj`` (oxygen type 2). A neighbour
table comes from ``dseams.neighbors``, then feeds
``getHbondNetwork``, ``bondNetworkByIndex``, ``getPrimitiveRings``, and
``prismAnalysis``. ``neighborList`` userdata binds those names too.
Both paths agree on the ring count. ``prismAnalysis`` writes
``topoINT/nPrisms.dat``.

..
   # proseguard:off proselint.Uncomparables

.. code:: lua

    local dseams = require("dseams")
    local core = dseams.core
    local path = "input/traj/exampleTraj.lammpstrj"
    local cloud = dseams.read(path, {type = 2})
    local nList = dseams.neighbors(cloud, {cutoff = 3.5, type = 2})
    local hbn = core.getHbondNetwork(path, cloud, nList, 1, 1)
    local byIndex = core.bondNetworkByIndex(cloud, hbn)
    local rings = core.getPrimitiveRings(byIndex, 6)
    local out = assert(os.tmpname())
    os.remove(out)
    assert(os.execute("mkdir -p " .. out))
    core.prismAnalysis(out .. "/", rings, byIndex, cloud, 6, 1, 1, 1, false)

..
   # proseguard:on proselint.Uncomparables

The meson test name is ``dseams_legacy_chain``. From a configured
build directory:

.. code:: bash

    meson test -C bbdir dseams_legacy_chain

``hbonds(cloud[, opts])``
-------------------------

Hydrogen-bond adjacency for the selected sites. The neighbour graph
uses ``opts.cutoff`` (default 3.5) and ``opts.type`` (default 1).

- With ``opts.path``, the helper reads hydrogens from that trajectory;
  ``opts.frame`` defaults to 1 and ``opts.h_type`` defaults to 1.

- With ``opts.h_cloud``, the helper uses the supplied hydrogen
  ``PointCloud`` instead.

- ``opts.dist`` and ``opts.angle`` use the engine defaults 2.42 and 30.0
  when dropped.

Hands back a nested Lua table. Supplying neither ``path`` nor
``h_cloud`` is an error.

``directed_hbonds(cloud, opts)``
--------------------------------

Read the cloud with ``all = true``. Required ``opts.donor_types`` and
``opts.acceptor_types`` are integer arrays of heavy-atom species. The
hydrogen species ``opts.h_type`` defaults to 2. ``cutoff``, ``dist`` and
``angle`` default to 3.5 angstroms, 2.42 angstroms and 30 degrees.
Setting ``exclude_same_mol = false`` permits intramolecular bonds.
The result is an array of tables with persistent atom IDs ``donor``,
``hydrogen``, ``acceptor``, distances ``d_DA``, ``d_AH``, and angle ``angle``.

``hbond_lifetime(opts)``
------------------------

Creates a native streaming accumulator. The required options are
``max_lag`` (saved frames; zero retains all lags) and ``dt`` (time
between saved frames). ``origin_stride`` defaults to 1 and ``directed``
defaults to true. The object is collected by Lua.

``lifetime:push(edges)``
    add an array of tables containing integer
    ``donor`` and ``acceptor`` IDs. Pass an empty table for an empty frame.

``lifetime:curve()``
    return arrays ``lag_time``, ``intermittent``,
    ``continuous``, and ``n_origins`` (eligible origin frames per lag).

`Measure hydrogen-bond geometry and lifetimes <../tutorials/hydrogen-bonds.rst>`_
shows the trajectory loop and interpretation.

``voronoi(cloud[, opts])``
--------------------------

Tessellates the selected generators in their periodic box.
``seed_radius`` is the initial radius in angstrom (zero estimates the
mean site spacing). The certified result contains ``volumes``,
``surface_areas``, ``site_offsets``, ``face_areas``, ``neighbours``,
``shifts``, ``face_offsets``, and ``vertex_offsets``. Neighbour indices
are one-based; offsets count faces and vertices from zero.

See `Measure periodic Voronoi geometry <../tutorials/voronoi.rst>`_
for a one-site example and face inspection.

``density(cloud[, opts])``
--------------------------

..
   # proseguard:off rgoswami.ReviewRegister

Cartesian number density along ``opts.axis``: ``"x"``, ``"y"``, ``"z"``,
or the matching zero-based index. The default direction is ``"z"``.
``opts.bins`` defaults to that span divided into about 0.1
length-unit bins.

- Type mode uses ``opts.type`` (default 0) and returns
  ``{centres = centres, rho = rho, axis = axis, atom_type = atom_type}``.

- Site mode requires both ``opts.table`` and ``opts.kind`` and returns
  ``{centres = centres, rho = rho, axis = axis, site_kind = site_kind}``.

..
   # proseguard:on rgoswami.ReviewRegister

Site mapping table
------------------

``site_table(spec)`` parses a comma-separated mapping such as
``"1=cationHead,2=anion,3=tail"``. That call yields a ``SiteTable``
userdata accepted by ``density``, ``pairs``, and ``domain``. Site kinds
live on ``dseams.core.Kind`` (alias ``SiteKind``), including ``polar``
and ``apolar``.

``pairs(cloud, opts)``
----------------------

Requires ``opts.table``. Maps the cloud to ionic sites and returns
mutual nearest unlike pairs as
``{pairs = pairs, count = count, n_cation = n_cation, n_anion = n_anion}``.
Each pair contains the original atom IDs.

``domain(cloud, opts)``
-----------------------

Requires ``opts.table`` and ``opts.kind``. The graph joins mapped sites
within ``opts.cutoff`` (default 3.5). Hands back
``{site_kind = site_kind, n = n, largest = largest, percolation = percolation}``.
``n`` is the selected site count and ``percolation = largest / n``.

``core``
--------

``require("dseams_core")`` returns this table. Every name from
``luaApi::registerAll`` (``src/lua_api.cpp``) lives here.

Usertypes (``PointCloud``, ``RingUpdater``, ``AffiliationUpdater``) live
on the Lua state, off this table. ``RingUpdater.new(6)`` works after
``require``.

Signatures for every compiled name live in
`Compiled registrations <lua-functions.rst>`_.
