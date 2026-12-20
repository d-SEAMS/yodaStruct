===================
Install the library
===================


.. contents::


Problem
-------

You need ``require("dseams")`` to resolve in a ``lua`` process. That
takes two files: the helpers (``lua/dseams.lua``) and the compiled
module (``dseams_core.so``). This page is how meson builds the
``.so``, where an install puts both files, and how Lua finds them.

This tree builds no ``yodaStruct`` executable. The engine CLI is
``seams`` in `seams-core <https://github.com/d-SEAMS/seams-core>`_.

What meson emits
----------------

The meson project name is ``luadseams``. The only compile target is
the shared module ``dseams_core`` (``src/lua_api.cpp`` and
``src/luaopen.cpp``), with ``name_prefix`` empty, so the file on disk
is ``dseams_core.so``. The C entry is ``luaopen_dseams_core``.

Meson links the seams-core subproject statically with ``with_tests=false``
and ``with_cli=false``. It requires rgsafemath by default and reports
``rgsafemath in seams-core: YES`` for a build with that backend. Building
the bundled rgsafemath 0.9.0 requires Cargo and Rust 1.89 or newer.

Lua is probed as ``lua-5.4``, ``lua5.4``, ``lua-5.3``, ``lua5.3``, then
``lua``, each ``>=5.3,<5.5`` and with a visible ``lua.h``. The wrap
(``lua-5.4``) is last. ``--wrap-mode=nofallback`` disables that wrap.
The build writes a ``lua.hpp`` that includes those headers by
absolute path so sol does not pick a distro 5.5 ``lua.hpp``.

Installed data (meson ``install: true`` on the module, plus
``install_data``):

.. table::

    +----------------------------------------------+----------------------------------+
    | artifact                                     | default destination              |
    +==============================================+==================================+
    | ``dseams_core.so``                           | ``$prefix/lib/dseams_core.so``   |
    +----------------------------------------------+----------------------------------+
    | ``dseams.lua``, ``yoda.lua``, ``dseams.fnl`` | ``$prefix/share/luadseams/lua/`` |
    +----------------------------------------------+----------------------------------+
    | vendored ``fennel.lua``                      | ``$prefix/share/luadseams/``     |
    +----------------------------------------------+----------------------------------+

meson does not rewrite Lua's default ``package.path``. You set
``LUA_PATH`` and ``LUA_CPATH``, or you symlink into a versioned Lua
tree.

In-tree build
-------------

From the repository root:

.. code:: bash

    meson setup bbdir --wrap-mode=nofallback
    meson compile -C bbdir
    export LUA_PATH="$PWD/lua/?.lua;;"
    export LUA_CPATH="$PWD/bbdir/?.so;;"
    lua example_lua/library/read.lua

The meson test ``dseams_library_read`` sets those two variables the
same way and runs ``example_lua/library/read.lua`` with
``workdir`` at the source root.

meson install
-------------

.. code:: bash

    meson setup bbdir --wrap-mode=nofallback --prefix="$PWD/prefix"
    meson compile -C bbdir
    meson install -C bbdir
    export LUA_PATH="$PWD/prefix/share/luadseams/lua/?.lua;;"
    export LUA_CPATH="$PWD/prefix/lib/?.so;;"
    lua example_lua/library/read.lua

``require("dseams")`` loads ``dseams.lua``, which calls
``require("dseams_core")``. ``package.cpath`` must match
``dseams_core.so`` (no ``lib`` prefix). A ``cpath`` of
``$prefix/lib/lua/5.4/?.so`` does not find
``$prefix/lib/dseams_core.so`` unless you add a symlink.

Nix
---

The flake package installs the meson layout, then:

- symlinks ``dseams.lua`` and ``yoda.lua`` into
  ``$out/share/lua/${luaversion}/``

- symlinks ``dseams_core.so`` into ``$out/lib/lua/${luaversion}/``
  when the file exists

- writes a setup-hook that prepends
  ``$out/share/luadseams/lua/?.lua`` to ``LUA_PATH`` and
  ``$out/lib/?.so`` to ``LUA_CPATH``

``nix develop`` sets those two variables to the installed library:

.. code:: bash

    nix build
    nix develop
    lua example_lua/library/read.lua

``dseams.fnl`` is installed under ``share/luadseams/lua/``. It is not
on the versioned ``share/lua/`` path. Load kebab-case wrappers with
``fennel.dofile`` on that file; see `Fennel <fennel.rst>`_.

How require finds the module
----------------------------

.. code:: lua

    local dseams = require("dseams")  -- lua/dseams.lua via LUA_PATH
    -- that file does:
    --   local core = require("dseams_core")  -- dseams_core.so via LUA_CPATH

``require("yoda")`` is ``lua/yoda.lua``, which returns
``require("dseams")``.

Optional readers are whatever seams-core compiled. That subproject
probes pkg-config and, unless wrap fallbacks are disabled, can build
readcon-core from its wrap when no system copy is installed.
``chemfiles`` turns on PDB, GRO, and DCD. ``readcon-core`` turns on
``.con``. Either library may be absent; the build still produces
LAMMPS and XYZ reads. This binding does not probe those libraries
itself. ``dseams.has_readcon()`` and ``dseams.has_chemfiles()`` follow
the ``SEAMS_HAS_READCON`` and ``SEAMS_HAS_CHEMFILES`` macros on the
linked engine.

- ``dseams.has_readcon()`` is true only when that engine has
  readcon-core, which registers ``core.readCon``

- ``dseams.has_chemfiles()`` is true only when that engine has
  chemfiles, which registers ``core.readChemfiles``

``dseams.read`` errors with a clear message when you pass ``.con`` /
``.pdb`` / ``.gro`` / ``.dcd`` and the matching query is false. LAMMPS
dumps and ``.xyz`` do not need those backends.

Verification
------------

.. code:: bash

    lua -e 'print(require("dseams").read ~= nil)'
    lua example_lua/library/read.lua

The second command prints ``dseams_lib nop=250`` when the shipped
dump path resolves.

Choose the arithmetic
---------------------

Set ``SEAMS_PRODUCT`` and ``SEAMS_SUM`` before starting Lua or the host that
embeds it. The defaults are ``fp64`` and ``left``. To check the cubic ice
fixture with compensated products and sums, run this from the repository
root with the module on the Lua search path.

.. code:: bash

    SEAMS_PRODUCT=dot2 SEAMS_SUM=neumaier lua example_lua/library/determinism.lua

The script checks all 4096 CHILL+ labels. Its output includes
``nop=4096 cubic=4096 product=dot2 sum=neumaier``. The last two fields
echo the environment. Check the backend in the module's Meson log.
Run the script in a separate process with ``SEAMS_PRODUCT=repro`` and
``SEAMS_SUM=repro`` to select reproducible products and sums. The product
requires rgsafemath 0.7.0 or newer.

Next steps
----------

- `Quickstart <../quickstart.rst>`_ - First ``require``

- `Read a dump and classify <../tutorials/read-and-classify.rst>`_ - CHILL+ and cages

- `Embed in a Lua host <embed-lua.rst>`_ - Load the ``.so`` from C

- `Troubleshooting <troubleshooting.rst>`_ - ``module not found`` and empty clouds
