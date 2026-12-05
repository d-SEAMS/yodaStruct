============================================
Measure hydrogen-bond geometry and lifetimes
============================================


Use d-SEAMS :cite:p:`goswamiDSEAMSDeferredStructural2020` to identify
water hydrogen bonds. Build the library with the `quickstart <../quickstart.rst>`_, then
run this example from the yodaStruct checkout. It reads the shipped mixed
TIP4P frame. LAMMPS type 2 is oxygen and type 1 is hydrogen in this dump.

Build the hydrogen-bond network
-------------------------------

Load the oxygen positions with ``dseams.read``. Give ``dseams.hbonds`` the
same file and frame so it can read the hydrogens and associate them with
their parent waters.

Save this as ``water_bonds.lua``.

.. code:: lua

    local dseams = require("dseams")
    local path = "input/traj/exampleTraj.lammpstrj"
    local oxygens = dseams.read(path, {frame = 1, type = 2})
    local network = dseams.hbonds(oxygens, {
      path = path,
      frame = 1,
      type = 2,
      h_type = 1,
      cutoff = 3.5,
    })

    local pairs = 0
    for _, row in ipairs(network) do
      local oxygen = row[1]
      for j = 2, #row do
        if oxygen < row[j] then
          pairs = pairs + 1
        end
      end
    end

    print(string.format("%d oxygens, %d hydrogen-bonded pairs", #network, pairs))

.. code:: bash

    lua water_bonds.lua

::

    250 oxygens, 460 hydrogen-bonded pairs

Read the table
--------------

The first value in each row is the centre oxygen's atom ID. The remaining
values are its hydrogen-bonded partners. Each pair appears in both oxygen
rows. Counting from the smaller atom ID counts that pair once. A row with
only its centre ID has no hydrogen-bonded partners.

For another trajectory, use its oxygen and hydrogen type IDs and keep the
same frame number in both calls. The cutoff is the oxygen neighbour
distance in angstroms. The default hydrogen-to-acceptor cutoff is
2.42 angstroms and the default angle cutoff is 30 degrees.

Identify directed bonds
-----------------------

The adjacency table counts each bonded pair twice, and does not retain
the donor-hydrogen-acceptor direction. Read all atom types and choose
the heavy-atom donor and acceptor types independently. The small dimer
fixture contains exactly one directed bond with persistent IDs 11,
12, and 21.

.. code:: lua

    local dseams = require("dseams")
    local frame = dseams.read("input/traj/water-dimer.lammpstrj", {all = true})
    local edges = dseams.directed_hbonds(frame, {
      donor_types = {2}, acceptor_types = {2}, h_type = 1,
    })
    local bond = edges[1]
    print(bond.donor, bond.hydrogen, bond.acceptor)

::

    11  12  21

Each row includes ``d_DA`` and ``d_AH`` (distances in angstroms) and
``angle`` (acceptor-first degrees, zero for a linear bond). Different
donor and acceptor type sets let a mixed trajectory distinguish
water-water from water-framework hydrogen bonds.

Measure persistence over saved frames
-------------------------------------

Create a native lifetime accumulator. ``dt`` is the spacing of saved
frames, not the integration step; ``max_lag`` counts saved frames. Push
an empty table when no bonds exist. Duplicate donor-acceptor pairs
count once per frame.

Save the directed-bond block and this block together as
``water_lifetime.lua``. The three pushes represent a synthetic sequence
in which the bond is present, absent, and then present again.

.. code:: lua

    local lifetime = dseams.hbond_lifetime({max_lag = 2, dt = 0.5})
    lifetime:push(edges)
    lifetime:push({})
    lifetime:push(edges)
    local curve = lifetime:curve()
    print("lag(ps) intermittent continuous origins")
    for i, lag in ipairs(curve.lag_time) do
      print(string.format("%.1f %.6f %.6f %d", lag,
        curve.intermittent[i], curve.continuous[i], curve.n_origins[i]))
    end

.. code:: bash

    lua water_lifetime.lua

::

    11  12  21
    lag(ps) intermittent continuous origins
    0.0 1.000000 1.000000 3
    0.5 0.000000 0.000000 2
    1.0 1.000000 0.000000 1

.. figure:: ../_static/hbond-break-return.svg
   :alt: Intermittent and continuous lifetime curves for a bond that breaks and reforms.

   Intermittent correlation recovers when the pair reforms at 1 ps;
   continuous survival does not.

The intermittent correlation counts a pair if it exists at the origin
and lag, even if it breaks in between. Continuous survival requires
the pair at every saved frame in the interval. The ``n_origins`` array
counts eligible origin frames for each lag. Breaks shorter than the
frame spacing are unresolved.

For a trajectory with ``nframes`` saved frames, replace the synthetic
pushes with the following loop. Set ``path`` to your trajectory, and
choose the time spacing and species IDs that match your simulation.

.. code:: lua

    local lifetime = dseams.hbond_lifetime({max_lag = 20, dt = 0.5})
    for i = 1, nframes do
      local frame = dseams.read(path, {frame = i, all = true})
      local edges = dseams.directed_hbonds(frame, {
        donor_types = {2}, acceptor_types = {2}, h_type = 1,
      })
      lifetime:push(edges)
    end
    local curve = lifetime:curve()

Use atom IDs that are consistent throughout the trajectory. Set a
positive maximum lag for long trajectories to bound the accumulator's
memory.

Fennel
------

Fennel calls the same compiled accumulator, through the kebab-case
wrappers from ``lua/dseams.fnl``. Save this as ``water_lifetime.fnl``.

.. code:: fennel

    (local fennel (dofile "src/include/external/fennel/fennel.lua"))
    (local dseams (fennel.dofile "lua/dseams.fnl"))
    (local frame (dseams.read "input/traj/water-dimer.lammpstrj" {:all true}))
    (local edges (dseams.directed-hbonds frame
      {:donor_types [2] :acceptor_types [2] :h_type 1}))
    (local lifetime (dseams.hbond-lifetime {:max_lag 2 :dt 0.5}))
    (: lifetime :push edges)
    (: lifetime :push [])
    (: lifetime :push edges)
    (local curve (: lifetime :curve))
    (print (. curve.intermittent 3) (. curve.continuous 3))

.. code:: bash

    lua -e 'dofile("src/include/external/fennel/fennel.lua").dofile("water_lifetime.fnl")'

::

    1.0  0.0

See the `References <../references.rst>`_ for publications.
