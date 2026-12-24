use lib '../../../Xeno.pm/lib';
use xenofile;
use File::Spec;
#
name 'libffi';
homepage 'https://sourceware.org/libffi/';
description 'Portable Foreign Function Interface library.';
license 'MIT';
#
add_urls 'https://github.com/libffi/libffi/releases/download/v$(version)/libffi-$(version).tar.gz', 'https://github.com/libffi/libffi.git';
#
add_versions
    '3.4.8' => 'bc9842a18898bfacb0ed1252c4febcc7e78fa139fd27fdc7a3e30d9d9356119b',
    '3.4.7' => '138607dee268bdecf374adf9144c00e839e38541f75f24a1fcf18b78fda48b2d',
    '3.2.1' => 'd06ebb8e1d9a22d19e38d63fdb83954253f39bedc5d46232a05645685722ca37',
    '3.3'   => '72fba7922703ddfa7a028d513ac15a85c8d54c8d67f55fa5a4802885dc652056',
    '3.4.2' => '540fb721619a6aba3bdeef7d940d8e9e0e6d2c193595bc243241b77ff9e93620',
    '3.4.4' => 'd66c56ad259a82cf2a9dfc408b32bf5da52371500b84745f7fb8b645712df676',
    '3.4.6' => 'b0dea9df23c863a7a50e825440f3ebffabd65df1497108e5d437747843895a4e';
#
add_extsources 'apt::libffi-dev', 'pacman::libffi', when => { plat => 'linux' };
add_extsources 'brew::libffi', when => { plat => 'macosx' };
#
add_tool_deps 'cmake', when => sub ($ctx) {
    $ctx->is_msvc || !$ctx->is_plat(qw[macosx linux bsd mingw cygwin msys]);
};
on_load sub ($ctx) {
    if ( $ctx->is_windows && $ctx->is_static ) {
        $ctx->add_defines('FFI_STATIC_BUILD');
    }
    if ( $ctx->is_plat(qw[macosx linux bsd mingw cygwin msys]) && $ctx->version =~ /\A#/ ) {
        $ctx->add_requires_tool(qw[autoconf automake libtool]);
    }
};
on_install sub ($ctx) {
    if ( $ctx->is_plat(qw[macosx linux bsd mingw cygwin msys]) ) {
        $ctx->replace_in_file( 'src/aarch64/ffi.c', qr/ffi_data_to_code_pointer\s*\(\s*tramp\s*\)/, 'codeloc' )
            if $ctx->is_plat('netbsd') && $ctx->is_arch('a64');
        if ( -f File::Spec->catfile( $ctx->src_dir, 'src', 'aarch64', 'ffi.c' ) ) {
            my $n = $ctx->replace_in_file(
                'src/aarch64/ffi.c',
                qr/unsigned\s+char\s*\*\s*tramp_code\s*=\s*ffi_data_to_code_pointer\s*\(\s*tramp\s*\)\s*;/,
                "#ifdef __NetBSD__\n  unsigned char *tramp_code = codeloc;\n#else\n  unsigned char *tramp_code = ffi_data_to_code_pointer (tramp);\n#endif"
            );
            die "libffi: failed to patch ffi_data_to_code_pointer in src/aarch64/ffi.c\n" unless $n;
        }

        # https://github.com/libffi/libffi/issues/127
        my @cfg = qw[--disable-silent-rules --disable-dependency-tracking --disable-multi-os-directory];
        push @cfg, '--enable-debug'    if $ctx->is_debug;
        push @cfg, '--disable-symvers' if $ctx->is_mingw && ( $ctx->abi->compiler // '' ) eq 'clang';
        $ctx->autotools_install( \@cfg );
        #
        $ctx->add_include_dirs( File::Spec->catdir( $ctx->stage_dir, 'lib', 'libffi-' . $ctx->version, 'include' ) )
            if $ctx->version !~ /\A#/ && Xeno::Version::compare( $ctx->version, '3.2.1' ) <= 0;
        return;
    }

    # MSVC Windows, iOS, Android, cross (ported inline from xmake-repo port/xmake.lua)
    my $ver = $ctx->version;
    my ( $target, $arch_dir, $asm_lang, @arch_c, @arch_asm );
    my $with_raw = !$ctx->is_arch(qw[a32 a64]);
    if ( $ctx->is_msvc ) {
        if ( $ctx->is_arch('x64') ) {
            $target   = 'X86_WIN64';
            $arch_dir = 'src/x86';
            $asm_lang = 'ASM_MASM';
            @arch_c   = qw[src/x86/ffi64.c src/x86/ffiw64.c];
            @arch_asm = qw[src/x86/win64_intel.S];
        }
        elsif ( $ctx->is_arch('x86') ) {
            $target   = 'X86_WIN32';
            $arch_dir = 'src/x86';
            $asm_lang = 'ASM_MASM';
            @arch_c   = qw[src/x86/ffi.c];
            @arch_asm = qw[src/x86/sysv_intel.S];
        }
        elsif ( $ctx->is_arch('a64') ) {
            $target   = 'ARM_WIN64';
            $arch_dir = 'src/aarch64';
            $asm_lang = 'ASM_MARMASM';
            @arch_c   = qw[src/aarch64/ffi.c];
            @arch_asm = qw[src/aarch64/win64_armasm.S];
        }
        elsif ( $ctx->is_arch('a32') ) {
            $target   = 'ARM_WIN32';
            $arch_dir = 'src/arm';
            $asm_lang = 'ASM_MARMASM';
            @arch_c   = qw[src/arm/ffi.c];
            @arch_asm = qw[src/arm/sysv_msvc_arm32.S];
        }
        else {
            die 'Unsupported MSVC architecture: ' . $ctx->arch . "\n";
        }
    }
    else {
        $asm_lang = 'ASM';
        if ( $ctx->is_arch('x64') ) {
            $target   = 'X86_64';
            $arch_dir = 'src/x86';
            @arch_c   = qw[src/x86/ffi64.c src/x86/ffiw64.c];
            @arch_asm = qw[src/x86/unix64.S src/x86/win64.S];
        }
        elsif ( $ctx->is_arch('x86') ) {
            $target   = $ctx->is_plat('macosx') ? 'X86_DARWIN' : $ctx->is_plat('bsd') ? 'X86_FREEBSD' : 'X86';
            $arch_dir = 'src/x86';
            @arch_c   = qw[src/x86/ffi.c];
            @arch_asm = qw[src/x86/sysv.S];
        }
        elsif ( $ctx->is_arch('a64') ) {
            $target   = 'ARM64';
            $arch_dir = 'src/aarch64';
            @arch_c   = qw[src/aarch64/ffi.c];
            @arch_asm = qw[src/aarch64/sysv.S];
        }
        elsif ( $ctx->is_arch('a32') ) {
            $target   = 'ARM';
            $arch_dir = 'src/arm';
            @arch_c   = qw[src/arm/ffi.c];
            @arch_asm = qw[src/arm/sysv.S];
        }
        elsif ( $ctx->is_arch(qw[r64 r32]) ) {
            $target   = 'RISCV';
            $arch_dir = 'src/riscv';
            @arch_c   = qw[src/riscv/ffi.c];
            @arch_asm = qw[src/riscv/sysv.S];
        }
        elsif ( $ctx->is_arch(qw[w32 w64]) ) {
            $target   = 'WASM32';
            $arch_dir = 'src/wasm32';
            @arch_c   = qw[src/wasm32/ffi.c];
            @arch_asm = ();
        }
        else {
            die "Unsupported architecture: " . $ctx->arch . "\n";
        }
    }
    my @c_srcs = ( qw[src/prep_cif.c src/types.c src/closures.c src/tramp.c], ( $with_raw ? qw[src/raw_api.c src/java_raw_api.c] : () ), @arch_c );
    my $tramp_table  = ( $ctx->is_plat('macosx') && $ctx->is_arch('a64') ) ? 1 : 0;
    my %value_macros = (
        PACKAGE                   => '"libffi"',
        PACKAGE_NAME              => '"libffi"',
        PACKAGE_TARNAME           => '"libffi"',
        PACKAGE_BUGREPORT         => '""',
        PACKAGE_URL               => '""',
        VERSION                   => qq{"$ver"},
        PACKAGE_VERSION           => qq{"$ver"},
        PACKAGE_STRING            => qq{"libffi $ver"},
        LT_OBJDIR                 => '".libs/"',
        TARGET                    => $target,
        STDC_HEADERS              => '1',
        SIZEOF_DOUBLE             => '@SIZEOF_DOUBLE@',
        SIZEOF_LONG_DOUBLE        => '@SIZEOF_LONG_DOUBLE@',
        SIZEOF_SIZE_T             => '@SIZEOF_SIZE_T@',
        HAVE_LONG_DOUBLE          => '@HAVE_LONG_DOUBLE@',
        FFI_EXEC_TRAMPOLINE_TABLE => "$tramp_table",
        ( $ctx->is_plat(qw[linux android]) ? ( HAVE_HIDDEN_VISIBILITY_ATTRIBUTE => '1', EH_FRAME_FLAGS => '"a"' ) : () ),
        ( !$ctx->is_windows ? ( HAVE_AS_X86_PCREL => '1' ) : () ), ( $ctx->is_plat('macosx') ? ( SYMBOL_UNDERSCORE => '1' ) : () )
    );
    my $cfg_in = Xeno::Util::read_bytes( File::Spec->catfile( $ctx->src_dir, 'fficonfig.h.in' ) );
    $cfg_in =~ s{^#\s*undef\s+([A-Za-z_][A-Za-z0-9_]*)[ \t]*\r?$}{
        exists $value_macros{$1} ? "#define $1 $value_macros{$1}" : "#cmakedefine $1 1"
    }gme;
    Xeno::Util::write_bytes( File::Spec->catfile( $ctx->src_dir, 'fficonfig.h.cmake' ), $cfg_in );
    my $c_srcs_cmake   = join( "\n    ", map {qq{"$_"}} @c_srcs );
    my $asm_srcs_cmake = join( "\n    ", map {qq{"$_"}} @arch_asm );
    my $patch_building = ( $ver !~ /\A#/ && Xeno::Version::compare( $ver, '3.4.4' ) <= 0 ) ? 'ON' : 'OFF';
    my $cmake          = <<~"CMAKE";
        cmake_minimum_required(VERSION 3.15)
        project(libffi VERSION $ver LANGUAGES C)
        if(MSVC)
            enable_language($asm_lang)
        else()
            enable_language(ASM)
        endif()

        include(CheckIncludeFile)
        include(CheckSymbolExists)
        include(CheckTypeSize)

        check_include_file("inttypes.h"  HAVE_INTTYPES_H)
        check_include_file("memory.h"    HAVE_MEMORY_H)
        check_include_file("stdint.h"    HAVE_STDINT_H)
        check_include_file("stdlib.h"    HAVE_STDLIB_H)
        check_include_file("strings.h"   HAVE_STRINGS_H)
        check_include_file("string.h"    HAVE_STRING_H)
        check_include_file("sys/stat.h"  HAVE_SYS_STAT_H)
        check_include_file("sys/types.h" HAVE_SYS_TYPES_H)
        check_include_file("alloca.h"    HAVE_ALLOCA_H)
        if(HAVE_ALLOCA_H)
            check_symbol_exists("alloca" "alloca.h" HAVE_ALLOCA)
        endif()

        check_type_size("double"      SIZEOF_DOUBLE)
        check_type_size("long double" SIZEOF_LONG_DOUBLE)
        check_type_size("size_t"      SIZEOF_SIZE_T)
        if(SIZEOF_LONG_DOUBLE GREATER SIZEOF_DOUBLE)
            set(HAVE_LONG_DOUBLE 1)
        else()
            set(HAVE_LONG_DOUBLE 0)
        endif()

        set(VERSION "$ver")
        set(TARGET "$target")
        set(HAVE_LONG_DOUBLE_VARIANT 0)
        set(FFI_EXEC_TRAMPOLINE_TABLE $tramp_table)

        file(MAKE_DIRECTORY "\${CMAKE_CURRENT_BINARY_DIR}/include")
        configure_file("\${CMAKE_CURRENT_SOURCE_DIR}/fficonfig.h.cmake" "\${CMAKE_CURRENT_BINARY_DIR}/include/fficonfig.h" \@ONLY)
        configure_file("\${CMAKE_CURRENT_SOURCE_DIR}/include/ffi.h.in"  "\${CMAKE_CURRENT_BINARY_DIR}/include/ffi.h"       \@ONLY)

        if($patch_building)
            file(READ "\${CMAKE_CURRENT_BINARY_DIR}/include/ffi.h" _ffi_h)
            if(BUILD_SHARED_LIBS)
                string(REPLACE "!defined FFI_BUILDING" "1" _ffi_h "\${_ffi_h}")
            else()
                string(REPLACE "!defined FFI_BUILDING" "0" _ffi_h "\${_ffi_h}")
            endif()
            file(WRITE "\${CMAKE_CURRENT_BINARY_DIR}/include/ffi.h" "\${_ffi_h}")
        endif()

        set(FFI_C_SRCS
            $c_srcs_cmake
        )

        set(FFI_RAW_ASM_SRCS
            $asm_srcs_cmake
        )

        set(FFI_ASM_DEFS /DLIBFFI_ASM)
        if(BUILD_SHARED_LIBS)
            list(APPEND FFI_ASM_DEFS /DFFI_BUILDING_DLL)
        else()
            list(APPEND FFI_ASM_DEFS /DFFI_STATIC_BUILD)
        endif()

        set(FFI_ASM_SRCS "")
        if(MSVC)
            foreach(_s IN LISTS FFI_RAW_ASM_SRCS)
                get_filename_component(_base "\${_s}" NAME_WE)
                set(_out "\${CMAKE_CURRENT_BINARY_DIR}/\${_base}.asm")
                add_custom_command(
                    OUTPUT "\${_out}"
                    COMMAND "\${CMAKE_C_COMPILER}" /nologo /TC /P /EP
                            "/Fi\${_out}"
                            \${FFI_ASM_DEFS}
                            "/I\${CMAKE_CURRENT_BINARY_DIR}/include"
                            "/I\${CMAKE_CURRENT_SOURCE_DIR}/include"
                            "/I\${CMAKE_CURRENT_SOURCE_DIR}/$arch_dir"
                            "\${CMAKE_CURRENT_SOURCE_DIR}/\${_s}"
                    DEPENDS "\${CMAKE_CURRENT_SOURCE_DIR}/\${_s}"
                            "\${CMAKE_CURRENT_BINARY_DIR}/include/ffi.h"
                            "\${CMAKE_CURRENT_BINARY_DIR}/include/fficonfig.h"
                    VERBATIM
                )
                list(APPEND FFI_ASM_SRCS "\${_out}")
            endforeach()
        else()
            set(FFI_ASM_SRCS \${FFI_RAW_ASM_SRCS})
        endif()

        add_library(ffi \${FFI_C_SRCS} \${FFI_ASM_SRCS})
        target_include_directories(ffi
            PUBLIC
                "\${CMAKE_CURRENT_BINARY_DIR}/include"
                "\${CMAKE_CURRENT_SOURCE_DIR}/$arch_dir"
            PRIVATE
                "\${CMAKE_CURRENT_SOURCE_DIR}/include"
        )

        if(WIN32)
            if(BUILD_SHARED_LIBS)
                target_compile_definitions(ffi PRIVATE FFI_BUILDING_DLL)
            else()
                target_compile_definitions(ffi PUBLIC FFI_STATIC_BUILD)
            endif()
        elseif(NOT BUILD_SHARED_LIBS)
            target_compile_definitions(ffi PUBLIC FFI_STATIC_BUILD)
        endif()

        install(TARGETS ffi
            RUNTIME DESTINATION bin
            LIBRARY DESTINATION lib
            ARCHIVE DESTINATION lib
        )
        install(FILES
            "\${CMAKE_CURRENT_BINARY_DIR}/include/ffi.h"
            "\${CMAKE_CURRENT_SOURCE_DIR}/$arch_dir/ffitarget.h"
            DESTINATION include
        )
        CMAKE
    Xeno::Util::write_bytes( File::Spec->catfile( $ctx->src_dir, 'CMakeLists.txt' ), $cmake );
    $ctx->cmake_install();
};
#
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'ffi_closure_alloc', includes => 'ffi.h' ) or die "ffi_closure_alloc link test failed\n";
};
