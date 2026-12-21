use xenofile;
use File::Spec ();
#
name 'patchelf';
kind 'binary';
homepage 'https://github.com/NixOS/patchelf';
description 'A small utility to modify the dynamic linker and RPATH of ELF executables';
license 'GPL-3.0';
#
add_urls 'https://github.com/NixOS/patchelf/archive/refs/tags/$(version).tar.gz', 'https://github.com/NixOS/patchelf.git';
#
add_versions
    '0.19.1' => '39cd33c4810f10ec479d22b8ee6cf8e7acb77c356f3864e3270e2d45f7d23448',
    '0.18.0' => '1451d01ee3a21100340aed867d0b799f46f0b1749680028d38c3f5d0128fb8a7';
#
add_tool_deps qw[autoconf automake libtool];
#
on_check sub ($ctx) {
    die "patchelf only supports linux, bsd, or macosx\n" unless $ctx->is_plat(qw[linux bsd macosx]);
};
on_install sub ($ctx) {
    if ( !-f File::Spec->catfile( $ctx->src_dir, 'configure' ) ) {
        my $sh = $ctx->find_tool('sh') // '/bin/sh';
        if ( -f File::Spec->catfile( $ctx->src_dir, 'bootstrap.sh' ) ) {
            $ctx->run_src( $sh, 'bootstrap.sh' );
        }
        else {
            $ctx->run_src( 'autoreconf', '-fi' );
        }
    }
    #
    my @configs;
    push @configs, '--enable-debug' if $ctx->is_debug;
    $ctx->autotools_install( \@configs );
};
on_test sub ($ctx) {
    $ctx->run( 'patchelf', '--version' );
};
