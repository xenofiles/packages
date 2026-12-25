use v5.40;
use File::Copy qw[copy];
use File::Spec;
use xenofile;
#
name 'gperf';
kind 'binary';
homepage 'https://www.gnu.org/software/gperf';
description 'Perfect hash function generator.';
license 'GPL-3.0-or-later';
#
add_urls 'https://ftpmirror.gnu.org/gnu/gperf/gperf-$(version).tar.gz', 'https://ftp.gnu.org/gnu/gperf/gperf-$(version).tar.gz';
add_versions
    '3.1'   => '588546b945bba4b70b6a3a616e80b4ab466e3f33024a352fc2198112cdbb3ae2',
    '3.2.1' => 'ed5ad317858e0a9badbbada70df40194002e16e8834ac24491307c88f96f9702';
#
add_extsources 'apt::gperf', 'pacman::gperf', when => { plat => 'linux' };
add_tool_deps 'cmake', when => sub ($ctx) { $ctx->is_msvc };
#
on_check sub ($ctx) {
    die "gperf is unsupported on " . $ctx->plat . "\n" unless $ctx->is_plat(qw[windows macosx linux bsd msys cygwin]);
};
#
on_install sub ($ctx) {
    if ( $ctx->is_msvc ) {
        copy( File::Spec->catfile( $ctx->src_dir, 'src', 'config.h.in' ), File::Spec->catfile( $ctx->src_dir, 'src', 'config.h' ) ) or die $!;
        my $cmake = <<~'CMAKE';
            cmake_minimum_required(VERSION 3.15)
            project(gperf LANGUAGES C CXX)
            file(GLOB GPERF_SRCS "lib/*.c" "lib/*.cc" "src/*.cc")
            add_executable(gperf ${GPERF_SRCS})
            target_include_directories(gperf PRIVATE lib src)
            install(TARGETS gperf RUNTIME DESTINATION bin)
            CMAKE
        Xeno::Util::write_bytes( File::Spec->catfile( $ctx->src_dir, 'CMakeLists.txt' ), $cmake );
        $ctx->cmake_install();
        return;
    }
    $ctx->replace_in_file( 'lib/getline.cc', 'register',                '',                    plain => true );
    $ctx->replace_in_file( 'lib/getopt.h',   '#ifdef __GNU_LIBRARY__',  '#if 1',               plain => true );
    $ctx->replace_in_file( 'lib/getopt.c',   'register',                '',                    plain => true );
    $ctx->replace_in_file( 'lib/getopt.c',   'extern char *getenv ();', '#include <stdlib.h>', plain => true );
    $ctx->replace_in_file( 'lib/getopt.c',   'extern int strncmp ();',  '#include <string.h>', plain => true );
    $ctx->autotools_install();
};
#
on_test sub ($ctx) {
    $ctx->run( 'gperf', '--version' );
};
