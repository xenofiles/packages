use xenofile;
use File::Copy qw[copy];
use File::Spec;
#
name 'klib';
homepage 'http://attractivechaos.github.io/klib/';
description 'A standalone and lightweight C library';
license 'MIT';
#
add_urls 'https://github.com/attractivechaos/klib.git';
add_version '2024.06.03' => '29445495262cf34f4c3b82d3917ac83f3e1f3f58';
#
add_configs url    => { type => 'bool', default => false, description => 'Enable FILE-like interfaces to libcurl.' };
add_configs thread => { type => 'bool', default => false, description => 'Enable simple multi-threading models.' };
add_configs open   => { type => 'bool', default => false, description => 'Enable smart stream opening.' };
#
add_syslinks 'ws2_32', when => { plat => [qw[windows mingw]] };
add_syslinks 'm',      when => { plat => [qw[linux bsd]] };
add_tool_deps 'cmake';
add_deps 'zlib';
#
on_load sub ($ctx) {
    $ctx->add_requires('libcurl') if $ctx->option('url');
    $ctx->add_syslinks('pthread') if $ctx->option('thread');
};
on_install sub ($ctx) {
    $ctx->replace_in_file( 'bgzf.c',     'fp->uncompressed_block + input_length', '(char*)fp->uncompressed_block + input_length', plain => true );
    $ctx->replace_in_file( 'bgzf.c',     'fp->compressed_block + 18',             '(char*)fp->compressed_block + 18',             plain => true );
    $ctx->replace_in_file( 'knetfile.c', 'buf + l',                               '(char*)buf + l',                               plain => true );
    #
    if ( $ctx->is_windows || $ctx->is_mingw ) {
        $ctx->replace_in_file( 'khmm.c', '// new/delete hmm_par_t', '#include "rand48.c"', plain => true );
        copy( $ctx->asset_path('rand48.c'), File::Spec->catfile( $ctx->src_dir, 'rand48.c' ) ) or die "Failed to copy port/rand48.c: $!\n";
        if ( $ctx->is_windows ) {
            copy( $ctx->asset_path('unistd.h'), File::Spec->catfile( $ctx->src_dir, 'unistd.h' ) ) or die "Failed to copy port/unistd.h: $!\n";
        }
    }
    #
    my @srcs    = qw[kmath.c];
    my $has_x86 = $ctx->is_arch( 'x64', 'x86' ) ? 1 : 0;
    my $cmake   = <<~'CMAKE';
        cmake_minimum_required(VERSION 3.16)
        project(klib C)
        find_package(ZLIB REQUIRED)
        file(GLOB ALL_C "${CMAKE_CURRENT_SOURCE_DIR}/*.c")
        list(FILTER ALL_C EXCLUDE REGEX "/(rand48|kurl|kthread|kopen|ksw)\\.c$")
        file(GLOB ALL_H "${CMAKE_CURRENT_SOURCE_DIR}/*.h")
        list(FILTER ALL_H EXCLUDE REGEX "/(unistd|kurl|kthread|kopen|ksw)\\.h$")
        option(KLIB_URL "Enable kurl" OFF)
        option(KLIB_THREAD "Enable kthread" OFF)
        option(KLIB_OPEN "Enable kopen" OFF)
        option(KLIB_KSW "Enable ksw" OFF)
        if(KLIB_URL)
          list(APPEND ALL_C "${CMAKE_CURRENT_SOURCE_DIR}/kurl.c")
          list(APPEND ALL_H "${CMAKE_CURRENT_SOURCE_DIR}/kurl.h")
        endif()
        if(KLIB_THREAD)
          list(APPEND ALL_C "${CMAKE_CURRENT_SOURCE_DIR}/kthread.c")
          list(APPEND ALL_H "${CMAKE_CURRENT_SOURCE_DIR}/kthread.h")
        endif()
        if(KLIB_OPEN)
          list(APPEND ALL_C "${CMAKE_CURRENT_SOURCE_DIR}/kopen.c")
          list(APPEND ALL_H "${CMAKE_CURRENT_SOURCE_DIR}/kopen.h")
        endif()
        if(KLIB_KSW)
          list(APPEND ALL_C "${CMAKE_CURRENT_SOURCE_DIR}/ksw.c")
          list(APPEND ALL_H "${CMAKE_CURRENT_SOURCE_DIR}/ksw.h")
        endif()
        add_library(klib ${ALL_C})
        set_target_properties(klib PROPERTIES WINDOWS_EXPORT_ALL_SYMBOLS ON)
        set_source_files_properties("${CMAKE_CURRENT_SOURCE_DIR}/kmath.c" PROPERTIES COMPILE_DEFINITIONS "M_SQRT2=1.41421356237309504880")
        target_include_directories(klib PUBLIC $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}> $<INSTALL_INTERFACE:include>)
        target_link_libraries(klib PUBLIC ZLIB::ZLIB)
        if(KLIB_URL)
          find_package(CURL REQUIRED)
          target_link_libraries(klib PUBLIC CURL::libcurl)
        endif()
        if(KLIB_THREAD)
          find_package(Threads REQUIRED)
          target_link_libraries(klib PUBLIC Threads::Threads)
        endif()
        if(WIN32)
          target_link_libraries(klib PUBLIC ws2_32)
        endif()
        install(TARGETS klib ARCHIVE DESTINATION lib LIBRARY DESTINATION lib RUNTIME DESTINATION bin)
        install(FILES ${ALL_H} DESTINATION include)
        CMAKE
    Xeno::Util::write_text( File::Spec->catfile( $ctx->src_dir, 'CMakeLists.txt' ), $cmake );
    #
    my @configs = (
        '-DKLIB_URL=' .    ( $ctx->option('url')    ? 'ON' : 'OFF' ),
        '-DKLIB_THREAD=' . ( $ctx->option('thread') ? 'ON' : 'OFF' ),
        '-DKLIB_OPEN=' .   ( $ctx->option('open')   ? 'ON' : 'OFF' ),
        '-DKLIB_KSW=' .    ( $has_x86               ? 'ON' : 'OFF' )
    );
    unlink File::Spec->catfile( $ctx->src_dir, 'unistd.h' ) if $ctx->is_mingw;
    $ctx->cmake_install( \@configs );
};
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'kmalloc', includes => 'kalloc.h' ) or die "kmalloc link test failed\n";
};
