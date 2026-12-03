=================================
Count hydrogen-bonded water pairs
=================================


Build the library with the `quickstart <../quickstart.rst>`_, then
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

To follow an individual pair across saved frames, use the
`trajectory lifetime tutorial <https://python.dseams.info/tutorials/hydrogen-bonds.html>`_.
