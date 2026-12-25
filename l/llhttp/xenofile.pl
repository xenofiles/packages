use v5.40;
use File::Spec;
use xenofile;
#
name 'llhttp';
homepage 'https://github.com/nodejs/llhttp';
description 'Port of http_parser to llparse';
license 'MIT';
#
add_urls 'https://github.com/nodejs/llhttp/archive/refs/tags/release/$(version).tar.gz';
add_versions
    'v9.5.0' => '956d68fbe263eecd774aadc4e8880fdb380526f712745ab4ee1402d251a3b362',
    'v9.4.4' => '5600adb1498f82a9c719b8eb19310021737388e0d92362a6d47be532710d3c96',
    'v9.4.3' => '1eb813c7437b31a87496a1cd3ed79f00746720f5e7e29c79b42c02cb69f36c39',
    'v9.4.2' => 'ba717a2f99f340a0ee9796aaf2b1acca057e1e37682ffd2bc4def4d3b6bc4005',
    'v9.4.1' => '86a8c16759fdcc7aa2c9841fbe8ba2e77ea98be7d5d45615f2604776d0ff78c7',
    'v9.3.1' => 'c14a93f287d3dbd6580d08af968294f8bcc61e1e1e3c34301549d00f3cf09365',
    'v9.3.0' => '1a2b45cb8dda7082b307d3366607023aa65549d6f060da1d246b1313da22b685a',
    'v9.2.1' => '3c163891446e529604b590f9ad097b2e98b5ef7e4d3ddcf1cf98b62ca668f23e',
    'v8.1.0' => '9da0d23453e8e242cf3b2bc5d6fb70b1517b8a70520065fcbad6be787e86638e',
    'v3.0.0' => '02931556e69f8d075edb5896127099e70a093c104a994a57b4d72c85b48d25b0';
#
add_tool_deps 'cmake';
#
on_install sub ($ctx) {
    if ( $ctx->is_plat('wasm') ) {
        $ctx->replace_in_file( 'src/api.c', '#if defined(__wasm__)', '#if defined(__wasm__) && !defined(__EMSCRIPTEN__)', plain => true );
    }
    $ctx->replace_in_file( 'include/llhttp.h', '__wasm__',              '__GNUC__', plain => true );
    $ctx->replace_in_file( 'include/llhttp.h', '_WIN32',                '_MSC_VER', plain => true );
    $ctx->replace_in_file( 'include/llhttp.h', '__declspec(dllexport)', '',         plain => true ) if $ctx->is_static;
    my @cflags = $ctx->is_cross ? ('-flax-vector-conversions') : ();
    if ( Xeno::Version::compare( $ctx->version, '9.2.1' ) >= 0 ) {
        my @configs;
        if ( Xeno::Version::compare( $ctx->version, '9.3.1' ) >= 0 ) {
            push @configs, '-DLLHTTP_BUILD_SHARED_LIBS=' . ( $ctx->is_shared ? 'ON' : 'OFF' ),
                '-DLLHTTP_BUILD_STATIC_LIBS=' . ( $ctx->is_shared ? 'OFF' : 'ON' );
        }
        else {
            push @configs, '-DBUILD_SHARED_LIBS=' . ( $ctx->is_shared ? 'ON' : 'OFF' ), '-DBUILD_STATIC_LIBS=' . ( $ctx->is_shared ? 'OFF' : 'ON' );
        }
        $ctx->cmake_install( \@configs, ( @cflags ? ( cflags => \@cflags ) : () ) );
    }
    else {
        my $cmake = <<~'CMAKE';
            cmake_minimum_required(VERSION 3.15)
            project(llhttp LANGUAGES C)
            file(GLOB LLHTTP_SRCS "src/*.c")
            add_library(llhttp ${LLHTTP_SRCS})
            target_include_directories(llhttp PUBLIC "${CMAKE_CURRENT_SOURCE_DIR}/include")
            if(WIN32 AND BUILD_SHARED_LIBS)
                set_target_properties(llhttp PROPERTIES WINDOWS_EXPORT_ALL_SYMBOLS ON)
            endif()
            install(TARGETS llhttp RUNTIME DESTINATION bin LIBRARY DESTINATION lib ARCHIVE DESTINATION lib)
            install(FILES include/llhttp.h DESTINATION include)
            CMAKE
        Xeno::Util::write_bytes( File::Spec->catfile( $ctx->src_dir, 'CMakeLists.txt' ), $cmake );
        $ctx->cmake_install( [], ( @cflags ? ( cflags => \@cflags ) : () ) );
    }
    if ( $ctx->is_shared ) {
        my $hdr = File::Spec->catfile( $ctx->stage_dir, 'include', 'llhttp.h' );
        $ctx->replace_in_file( $hdr, '__declspec(dllexport)', '__declspec(dllimport)', plain => true ) if -f $hdr;
    }
};
#
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'llhttp_init', includes => 'llhttp.h' ) or die "llhttp_init link test failed\n";
};
