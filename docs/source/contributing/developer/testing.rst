

Testing
-------

Library tests
~~~~~~~~~~~~~

Use Lua 5.3 or 5.4, Eigen and BLAS/LAPACK. Building the bundled
rgsafemath requires Cargo and Rust 1.89 or newer.

.. code:: bash

    meson setup bbdir
    meson compile -C bbdir
    meson test -C bbdir -v --print-errorlogs

The suite loads ``lua/dseams.lua`` and ``bbdir/dseams_core.so`` and runs
the scripts under ``example_lua/library/``. That covers a LAMMPS read,
RDF, running coordination number, coordination number, the workflow
helpers, the legacy chain, topology, and the Fennel wrappers.

``dseams_workflow_containers`` passes every list argument once as a Lua
table and once as container userdata, and requires one answer.

``dseams_dot2_neumaier``, ``dseams_ozaki_repro`` and ``dseams_repro_repro``
each launch Lua with a distinct product and sum pair. They check every
atom of the cubic ice fixture against the expected CHILL+ label.
For a build that supplies dependencies through pkg-config, check the
rgsafemath version in the Meson configure log.

Example tests
~~~~~~~~~~~~~

``example_lua/library/examples.lua`` runs one script of ``example_lua/`` and
checks what it prints and writes. The answers come from the crystal
(rings and cages in a unit cell, one cluster with every molecule) or from
a count that does not call the same function.

.. code:: bash

    meson test -C bbdir -v --suite examples --print-errorlogs

The output of each script is in ``bbdir/runOne/``.

Reader tests
~~~~~~~~~~~~

``example_lua/library/readers.lua`` checks four fixtures:

.. table::

    +---------------------+-----------------------------+--------------+
    | Test                | File                        | Reader       |
    +=====================+=============================+==============+
    | ``dseams_read_con`` | ``input/readers/cuh2.con``  | readcon-core |
    +---------------------+-----------------------------+--------------+
    | ``dseams_read_pdb`` | ``input/readers/water.pdb`` | chemfiles    |
    +---------------------+-----------------------------+--------------+
    | ``dseams_read_gro`` | ``input/readers/water.gro`` | chemfiles    |
    +---------------------+-----------------------------+--------------+
    | ``dseams_read_dcd`` | ``input/readers/water.dcd`` | chemfiles    |
    +---------------------+-----------------------------+--------------+

All four run in every build and none skips. Meson passes ``on`` when
the build has that reader and ``off`` when it does not. With ``on``,
``has_chemfiles`` or ``has_readcon`` must be true in Lua and
``has-chemfiles`` or ``has-readcon`` in ``dseams.fnl``, and the fixture is
read and checked. The DCD read also requires the box lengths
10, 10, 10. A missing file, a wrong atom count, or an empty box
fails the test. With ``off``, both queries must be false, the compiled read must
be absent, and ``read`` from Lua and from Fennel must raise the
missing-reader error. ``input/readers/water.dcd`` is a two-atom
trajectory written by chemfiles.

.. code:: bash

    meson test -C bbdir -v --suite readers --print-errorlogs

Build with both libraries when they should be present. Configuration
with the options enabled fails when seams-core did not set
``SEAMS_HAS_CHEMFILES`` or ``SEAMS_HAS_READCON``. The con, PDB, GRO, and
DCD reads then all run:

.. code:: bash

    meson setup bbdir \
      -Dseams-core:with_chemfiles=enabled \
      -Dseams-core:use_vendored_chemfiles=enabled \
      -Dseams-core:with_readcon=enabled \
      -Dwith_chemfiles=enabled -Dwith_readcon=enabled
    meson compile -C bbdir
    LUA_PATH="$PWD/lua/?.lua;;" LUA_CPATH="$PWD/bbdir/?.so;;" \
      lua -e 'local d=require("dseams"); assert(d.has_chemfiles()==true); assert(d.has_readcon()==true)'
    meson test -C bbdir -v --suite readers --print-errorlogs

The ``chemfiles and readcon`` CI job builds both readers from the
seams-core source. It checks both queries, runs the full ``meson test``,
and requires a read of all four fixtures. It also rebuilds with both
Lua reader switches disabled and checks that the reader suite reports
all four formats unavailable.

Documentation build
~~~~~~~~~~~~~~~~~~~

.. code:: bash

    cd docs && emacs --batch --load export.el
    sphinx-build -b html docs/source docs/build

Doxygen runs from ``docs/source/conf.py`` before Sphinx reads the XML.
