use xenofile;
use File::Basename qw[basename];
use File::Copy     qw[copy];
use File::Glob     qw[bsd_glob];
use File::Path     qw[make_path];
use File::Spec     ();
#
name 'babl';
homepage 'https://gegl.org/babl/';
description 'A pixel encoding and color space conversion engine.';
license 'LGPL-3.0-or-later';
#
add_urls 'https://ftp.fau.de/gimp/babl/$(version).tar.xz', version => sub ( $ver, $ctx ) {
    my ( $maj, $min ) = split /\./, $ver;
    return "$maj.$min/babl-$ver";
};
add_version '0.1.110' => 'bf47be7540d6275389f66431ef03064df5376315e243d0bab448c6aa713f5743';
add_configs lcms => { type => 'bool', default => false, description => 'Build with lcms' };
add_syslinks qw[dl m], when => { plat => [qw(linux bsd android)] };
add_tool_deps 'meson', 'ninja';
add_deps 'lcms', when => '+lcms';
on_check sub ($ctx) {
    die "babl does not support iphoneos, windows, or wasm\n" if $ctx->is_plat(qw[iphoneos windows wasm]);
};
#
on_load sub ($ctx) {
    if ( $ctx->is_mingw || $ctx->is_plat('msys') ) {
        $ctx->config_set( shared => true );
    }
};
#
on_install sub ($ctx) {
    my @configs = (
        '-Dwith-docs=false',   '-Denable-gir=false',
        '-Denable-vapi=false', '-Dgi-docgen=disabled',
        '-Dwith-lcms=' . ( $ctx->option('lcms') ? 'true' : 'false' )
    );
    $ctx->meson_install( \@configs );
    my $src_inc = File::Spec->catdir( $ctx->stage_dir, 'include', 'babl-0.1', 'babl' );
    my $dst_inc = File::Spec->catdir( $ctx->stage_dir, 'include', 'babl' );
    if ( -d $src_inc ) {
        make_path($dst_inc);
        for my $h ( bsd_glob( File::Spec->catfile( $src_inc, '*.h' ) ) ) {
            copy( $h, File::Spec->catfile( $dst_inc, basename($h) ) ) or die "Copy failed for '$h': $!\n";
        }
    }
};
#
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'babl_init', includes => 'babl/babl.h' ) or die "babl_init link test failed\n";
};
