project(
  'luadseams',
  ['cpp', 'c'],
version : '2.19.0',
  default_options : ['warning_level=1', 'cpp_std=c++20'],
  meson_version : '>=1.3.0'
)

# C++ engine. This repo is the Lua/Fennel library (require("dseams")).
# Do not probe chemfiles or readcon-core here. Meson caches a not-found
# dependency() for the whole build, and that cache skips the readcon-core
# wrap fallback inside seams-core. The readers are whatever that subproject
# compiled. It puts -DSEAMS_HAS_CHEMFILES and -DSEAMS_HAS_READCON on yds_dep.
math_choice = 'auto'
if get_option('with_rgsafemath').enabled()
    math_choice = 'enabled'
elif get_option('with_rgsafemath').disabled()
    math_choice = 'disabled'
endif
seams = subproject(
    'seams-core',
    default_options: [
        'default_library=static',
        'with_tests=false',
        'with_cli=false',
        'with_rgsafemath=' + math_choice,
    ],
)
# Eigen/BLAS inject -I/usr/include. Mark those as system includes so
# the Lua 5.3/5.4 -I wins over a distro lua.h in /usr/include.
yds_dep = seams.get_variable('yds_dep').as_system()

# The subproject's own dependency objects. found() is true when
# seams-core compiled that reader, including a readcon-core wrap.
# compiler.get_define() cannot take this internal dependency.
cpp = meson.get_compiler('cpp')
engine_has_chemfiles = seams.get_variable('chemfiles_dep').found()
engine_has_readcon = seams.get_variable('readcon_dep').found()
engine_has_math = seams.get_variable('rgsafemath_dep').found()
if math_choice == 'enabled' and not engine_has_math
    error('seams-core was built without rgsafemath')
elif math_choice == 'disabled' and engine_has_math
    error('The selected engine has rgsafemath. Use matching options for both projects.')
endif
summary('rgsafemath in seams-core', engine_has_math, bool_yn: true)
if get_option('with_chemfiles').enabled() and not engine_has_chemfiles
    error('seams-core was built without chemfiles (SEAMS_HAS_CHEMFILES unset)')
endif
if get_option('with_readcon').enabled() and not engine_has_readcon
    error('seams-core was built without readcon-core (SEAMS_HAS_READCON unset)')
endif

# Meson options control the Lua-facing readers even when seams-core
# was compiled with those backends available.
lua_has_chemfiles = engine_has_chemfiles and not get_option('with_chemfiles').disabled()
lua_has_readcon = engine_has_readcon and not get_option('with_readcon').disabled()

# Vendored sol does not support Lua 5.5 (LUA_ERRGCMM is gone).
# conda-forge gcc also drops `-I/usr/include` from the distro lua
# 5.5 pc file, so sol cannot include lua.h. Prefer 5.3/5.4 with a
# visible header; the wrap is last resort.
# lua_version=auto keeps that 5.4-then-5.3 search. A LuaRocks build
# passes the version it is installing, so a 5.3 rock does not link
# the 5.4 pc file when both are on the pkg-config path. A plain
# `lua` pc file is accepted only when its version matches.
lua_version_opt = get_option('lua_version')
if lua_version_opt == '5.3'
    lua_pc_names = ['lua-5.3', 'lua5.3', 'lua']
    lua_ver_req = ['>=5.3', '<5.4']
    lua_header_subdirs = ['lua5.3', 'lua-5.3']
    lua_version_num = '503'
elif lua_version_opt == '5.4'
    lua_pc_names = ['lua-5.4', 'lua5.4', 'lua']
    lua_ver_req = ['>=5.4', '<5.5']
    lua_header_subdirs = ['lua5.4', 'lua-5.4']
    lua_version_num = '504'
else
    lua_pc_names = ['lua-5.4', 'lua5.4', 'lua-5.3', 'lua5.3', 'lua']
    lua_ver_req = ['>=5.3', '<5.5']
    lua_header_subdirs = ['lua5.4', 'lua-5.4', 'lua5.3', 'lua-5.3']
    lua_version_num = ''
endif
lua_dep = disabler()
foreach name : lua_pc_names
    if not lua_dep.found()
        cand = dependency(name, version: lua_ver_req, required: false)
        if cand.found() and cpp.has_header('lua.h', dependencies: cand)
            lua_dep = cand
        endif
    endif
endforeach
if not lua_dep.found()
    if lua_version_opt == 'auto'
        lua_dep = dependency(
            'lua-5.4',
            version: ['>=5.3', '<5.5'],
            fallback: ['lua', 'lua_dep'],
        )
    else
        error(
            'Lua @0@ was requested (lua_version) and was not found'.format(
                lua_version_opt,
            ),
        )
    endif
endif

# pc -I/usr/include must not outrank -I<builddir> (distro lua.hpp).
lua_dep = lua_dep.as_system()

inc = include_directories('src/include/internal', 'src/include/external')

# sol does `#include <lua.hpp>` when __has_include(<lua.hpp>) is
# true. That is true whenever a distro 5.5 lua.hpp sits in
# /usr/include, even if a 5.3/5.4 -I is already on the line.
# Write a build-dir lua.hpp that includes the pkg-config headers
# by absolute path so -I<builddir> wins.
fs = import('fs')
lua_includedir = lua_dep.get_variable('includedir', default_value: '')
lua_h = ''
lua_lualib_h = ''
lua_lauxlib_h = ''
# includedir is often /usr/include, which holds lua5.3/lua.h next to
# lua5.4/lua.h and sometimes a distro 5.5 lua.h. Follow lua_version
# so the absolute path written below is the same ABI as the library
# we link. auto still prefers 5.4.
header_bases = []
foreach sub : lua_header_subdirs
    header_bases += lua_includedir / sub
endforeach
header_bases += lua_includedir
foreach base : header_bases
    if lua_h == '' and base != ''
        # fs.read/fs.exists reject paths outside the source tree.
        if fs.is_absolute(base)
            base_abs = base
        else
            base_abs = meson.project_source_root() / base
        endif
        cand = base_abs / 'lua.h'
        if cpp.has_header(cand)
            ver = cpp.get_define(
                'LUA_VERSION_NUM',
                prefix: '#include "' + cand + '"',
            ).strip()
            minor_n = cpp.get_define(
                'LUA_VERSION_MINOR_N',
                prefix: '#include "' + cand + '"',
            ).strip()
            # 5.5 defines LUA_VERSION_MINOR_N. auto accepts only 5.3/5.4.
            if ver != '' and minor_n == ''
                if lua_version_num == ''
                    version_ok = ver == '503' or ver == '504'
                else
                    version_ok = ver == lua_version_num
                endif
                if version_ok
                    lua_lualib_cand = base_abs / 'lualib.h'
                    lua_lauxlib_cand = base_abs / 'lauxlib.h'
                    if cpp.compiles(
                        '#include "' + lua_lualib_cand + '"\n#include "' + lua_lauxlib_cand + '"',
                        name: 'lua sibling headers',
                    )
                        lua_h = cand
                        lua_lualib_h = lua_lualib_cand
                        lua_lauxlib_h = lua_lauxlib_cand
                    endif
                endif
            endif
        endif
    endif
endforeach
if lua_h == ''
    error(
        'Lua @0@ lua.h not found under includedir=@1@'.format(
            lua_version_opt,
            lua_includedir,
        ),
    )
endif
lua_conf = configuration_data()
lua_conf.set('LUA_H', lua_h)
lua_conf.set('LUALIB_H', lua_lualib_h)
lua_conf.set('LAUXLIB_H', lua_lauxlib_h)
configure_file(
    input: 'src/lua_picked.hpp.in',
    output: 'lua.hpp',
    configuration: lua_conf,
)
lua_inc_args = ['-I' + meson.current_build_dir()]
add_project_arguments(lua_inc_args, language: 'cpp')

link_args = []
if host_machine.system() == 'linux'
    link_args += ['-Wl,--enable-new-dtags']
endif

reader_cpp_args = []
if not lua_has_chemfiles
    reader_cpp_args += ['-DDSEAMS_DISABLE_CHEMFILES']
endif
if not lua_has_readcon
    reader_cpp_args += ['-DDSEAMS_DISABLE_READCON']
endif

dseams_core = shared_module(
    'dseams_core',
    files('src/lua_api.cpp', 'src/luaopen.cpp'),
    name_prefix: '',
    name_suffix: 'so',
    dependencies: [lua_dep, yds_dep],
    include_directories: inc,
    cpp_args: lua_inc_args + reader_cpp_args,
    link_args: link_args,
    install_rpath: host_machine.system() == 'darwin' ? '@loader_path' : '$ORIGIN',
    install: true,
)

if host_machine.system() == 'darwin'
    meson.add_install_script(
        find_program('tools/relocate-linkcell.sh'),
        get_option('libdir'),
    )
endif

summary(
    {
        'PDB/GRO/DCD (chemfiles)': lua_has_chemfiles,
        '.con (readcon-core)': lua_has_readcon,
    },
    section: 'Readers',
    bool_yn: true,
)

install_data(
    ['lua/dseams.lua', 'lua/dseams.fnl', 'lua/yoda.lua', 'lua/yoda.fnl'],
    install_dir: get_option('datadir') / 'luadseams' / 'lua',
)
install_data(
    [
        'src/include/external/fennel/fennel.lua',
        'src/include/external/fennel/LICENSE-fennel',
    ],
    install_dir: get_option('datadir') / 'luadseams',
)

# A module linked against one Lua ABI crashes in an interpreter of the
# other, so the test interpreter must report the linked _VERSION. Every
# candidate is asked, because `lua` and even `lua5.4` can be a link to
# another version.
lua_dep_version = lua_dep.version().split('.')
if lua_dep_version.length() < 2
    error(
        'cannot read the Lua ABI from lua_dep version "@0@"'.format(
            lua_dep.version(),
        ),
    )
endif
lua_abi = lua_dep_version[0] + '.' + lua_dep_version[1]
if lua_version_opt != 'auto' and lua_abi != lua_version_opt
    error(
        'lua_version=@0@ resolved a Lua @1@ dependency'.format(
            lua_version_opt,
            lua_dep.version(),
        ),
    )
endif
lua_exe_found = false
lua_exe_mismatch = []
foreach name : ['lua' + lua_abi, 'lua-' + lua_abi, 'lua']
    if not lua_exe_found
        cand = find_program(name, required: false)
        if cand.found()
            cand_abi = run_command(
                cand,
                '-e', 'io.write((string.match(_VERSION, "5%.%d+")))',
                check: false,
            )
            if cand_abi.returncode() == 0 and cand_abi.stdout().strip() == lua_abi
                lua_exe = cand
                lua_exe_found = true
            else
                lua_exe_mismatch += [cand]
                message(
                    '@0@ reports Lua "@1@", the module links Lua @2@'.format(
                        cand.full_path(),
                        cand_abi.stdout().strip(),
                        lua_abi,
                    ),
                )
            endif
        endif
    endif
endforeach
summary(
    {
        'linked ABI': lua_abi,
        'test interpreter': lua_exe_found ? lua_exe.full_path() : 'none',
    },
    section: 'Lua',
)

lua_test_env = {
    'LUA_PATH': meson.project_source_root() / 'lua' / '?.lua;;',
    'LUA_CPATH': meson.current_build_dir() / '?.so;;',
}
lua_abi_check = meson.project_source_root() / 'example_lua/library/abi_match.lua'
# With only a wrong-version interpreter on PATH, register just this test
# so it fails instead of the suite disappearing.
if not lua_exe_found and lua_exe_mismatch.length() > 0
    test(
        'lua_abi_match',
        lua_exe_mismatch[0],
        args: [lua_abi_check, lua_abi],
        env: lua_test_env,
        workdir: meson.project_source_root(),
    )
endif
if lua_exe_found
    test(
        'lua_abi_match',
        lua_exe,
        args: [lua_abi_check, lua_abi],
        env: lua_test_env,
        workdir: meson.project_source_root(),
    )
    test(
        'dseams_library_read',
        lua_exe,
        args: [meson.project_source_root() / 'example_lua/library/read.lua'],
        env: lua_test_env,
        workdir: meson.project_source_root(),
        timeout: 120,
    )
    test(
        'dseams_library_rdf3d',
        lua_exe,
        args: [meson.project_source_root() / 'example_lua/library/rdf3d.lua'],
        env: lua_test_env,
        workdir: meson.project_source_root(),
        timeout: 120,
    )
    test(
        'dseams_library_runningcn',
        lua_exe,
        args: [
            meson.project_source_root() / 'example_lua/library/runningcn.lua',
        ],
        env: lua_test_env,
        workdir: meson.project_source_root(),
        timeout: 120,
    )
    test(
        'dseams_library_cn',
        lua_exe,
        args: [meson.project_source_root() / 'example_lua/library/cn.lua'],
        env: lua_test_env,
        workdir: meson.project_source_root(),
        timeout: 120,
    )
    test(
        'dseams_hbond_lifetime',
        lua_exe,
        args: [meson.project_source_root() / 'example_lua/library/hbond_lifetime.lua'],
        env: lua_test_env,
        workdir: meson.project_source_root(),
        timeout: 120,
    )
    test(
        'dseams_voronoi_geometry',
        lua_exe,
        args: [meson.project_source_root() / 'example_lua/library/voronoi_geometry.lua'],
        env: lua_test_env,
        workdir: meson.project_source_root(),
        timeout: 120,
    )
    test(
        'dseams_library_workflows',
        lua_exe,
        args: [
            meson.project_source_root() / 'example_lua/library/workflows.lua',
        ],
        env: lua_test_env,
        workdir: meson.project_source_root(),
        timeout: 120,
    )
    # The library takes an output directory with the slash at the end.
    example_out = meson.current_build_dir() / 'runOne'
    test(
        'dseams_workflow_containers',
        lua_exe,
        args: [
            meson.project_source_root() / 'example_lua/library/workflow_containers.lua',
            example_out / 'workflow_containers/',
        ],
        env: lua_test_env,
        workdir: meson.project_source_root(),
        timeout: 120,
    )
    foreach name : [
        'bulkPrimitiveRings',
        'bulkTopologicalCriterion',
        'chillPlus',
        'fennel',
        'fennel_full',
        'full_api',
        'iceNanotube',
        'monolayer',
        'selection',
        'structureDesc',
    ]
        test(
            'dseams_example_' + name,
            lua_exe,
            args: [
                meson.project_source_root() / 'example_lua/library/examples.lua',
                name,
                example_out / name + '/',
            ],
            env: lua_test_env,
            workdir: meson.project_source_root(),
            suite: 'examples',
            timeout: 120,
        )
    endforeach
    test(
        'dseams_legacy_chain',
        lua_exe,
        args: [
            meson.project_source_root() / 'example_lua/library/legacy_chain.lua',
        ],
        env: lua_test_env,
        workdir: meson.project_source_root(),
        timeout: 120,
    )
    test(
        'dseams_topology',
        lua_exe,
        args: [
            meson.project_source_root() / 'example_lua/library/topology.lua',
        ],
        env: lua_test_env,
        workdir: meson.project_source_root(),
        timeout: 120,
    )
    test(
        'dseams_fennel_workflows',
        lua_exe,
        args: [
            meson.project_source_root() / 'example_lua/library/fennel_workflows.lua',
        ],
        env: lua_test_env,
        workdir: meson.project_source_root(),
        timeout: 120,
    )
    lua_ozaki_env = lua_test_env + {
        'SEAMS_PRODUCT': 'ozaki-ii',
        'SEAMS_SUM': 'repro',
    }
    test(
        'dseams_ozaki_repro',
        lua_exe,
        args: [
            meson.project_source_root() / 'example_lua/library/determinism.lua',
        ],
        env: lua_ozaki_env,
        workdir: meson.project_source_root(),
        timeout: 120,
    )
    foreach mode, reduction : {'dot2': 'neumaier', 'repro': 'repro'}
        test(
            'dseams_' + mode + '_' + reduction,
            lua_exe,
            args: [meson.project_source_root() / 'example_lua/library/determinism.lua'],
            env: lua_test_env + {'SEAMS_PRODUCT': mode, 'SEAMS_SUM': reduction},
            workdir: meson.project_source_root(),
            timeout: 120,
        )
    endforeach
    # Every reader test runs in every build. A built reader must read its
    # fixture; a reader left out must report false and raise its error.
    readers_lua = meson.project_source_root() / 'example_lua/library/readers.lua'
    foreach kind, built : {
        'con': lua_has_readcon,
        'pdb': lua_has_chemfiles,
        'gro': lua_has_chemfiles,
        'dcd': lua_has_chemfiles,
    }
        test(
            'dseams_read_' + kind,
            lua_exe,
            args: [readers_lua, kind, built ? 'on' : 'off'],
            env: lua_test_env,
            workdir: meson.project_source_root(),
            suite: 'readers',
            timeout: 120,
        )
    endforeach
endif
