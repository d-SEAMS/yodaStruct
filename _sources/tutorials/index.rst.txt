=========
Tutorials
=========


Tutorials are learning-oriented. The flagship path is
``dseams.read`` to ``dseams.chill_plus`` to ``dseams.cages``.

Available tutorials
-------------------

.. table::

    +----------------------------------------------------------------------+-------------------------------------------------------------------+
    | Tutorial                                                             | Description                                                       |
    +======================================================================+===================================================================+
    | `Read a dump and classify <read-and-classify.rst>`_                  | Load the shipped LAMMPS dump, run CHILL+, and flag HC / DDC cages |
    +----------------------------------------------------------------------+-------------------------------------------------------------------+
    | `Measure hydrogen-bond geometry and lifetimes <hydrogen-bonds.rst>`_ | Identify donor and acceptor IDs, then measure persistence         |
    +----------------------------------------------------------------------+-------------------------------------------------------------------+
    | `Measure ion coordination and density <radial-structure.rst>`_       | Compare neighbour counts and slab densities from Lua and Fennel   |
    +----------------------------------------------------------------------+-------------------------------------------------------------------+
    | `Measure periodic Voronoi geometry <voronoi.rst>`_                   | Inspect volumes, surface areas and image-resolved faces           |
    +----------------------------------------------------------------------+-------------------------------------------------------------------+

.. toctree::
   :maxdepth: 1

   read-and-classify
   hydrogen-bonds
   radial-structure
   voronoi

How-tos solve a goal you already have. Reference names the Lua
table. Explanation is why this tree is a library.

Getting help
------------

`How-to guides <../howto/index.rst>`_
    solve a specific task

`Lua surface <../reference/lua.rst>`_
    live names

`Explanation <../explanation/index.rst>`_
    why there is no second CLI
