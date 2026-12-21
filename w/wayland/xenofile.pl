use xenofile;
use File::Path qw[make_path];
use File::Spec ();
#
name 'wayland';
homepage 'https://wayland.freedesktop.org/';
description 'Wayland is a protocol for a compositor to talk to its clients as well as a C library implementation of that protocol.';
license 'MIT';
#
add_urls 'https://gitlab.freedesktop.org/wayland/wayland/-/releases/$(version)/downloads/wayland-$(version).tar.xz',
    'https://deb.debian.org/debian/pool/main/w/wayland/wayland_$(version).orig.tar.xz';
#
add_versions
    '1.18.0' => '4675a79f091020817a98fd0484e7208c8762242266967f55a67776936c2e294d',
    '1.19.0' => 'baccd902300d354581cd5ad3cc49daa4921d55fb416a5883e218750fef166d15',
    '1.23.0' => '05b3e1574d3e67626b5974f862f36b5b427c7ceeb965cb36a4e6c2d342e45ab2',
    '1.23.1' => '864fb2a8399e2d0ec39d56e9d9b753c093775beadc6022ce81f441929a81e5ed',
    '1.24.0' => '82892487a01ad67b334eca83b54317a7c86a03a89cfadacfef5211f11a5d0536',
    '1.25.0' => 'c065f040afdff3177680600f249727e41a1afc22fccf27222f15f5306faa1f03',
    '1.26.0' => '64176eaa46e4969903e286f8e5ef8331affc17fdf03ac9b58381d2b23162b7a3';
#
add_extsources 'apt::libwayland-dev', 'pacman::wayland', when => { plat => 'linux' };
#
add_tool_deps 'meson', 'ninja@>=1.8.2', 'bison', 'pkg-config';
add_deps qw[libxml2 libffi expat];
add_deps 'epoll-shim', when => { plat => 'bsd' };
#
on_check sub ($ctx) {
    die "wayland only supports native linux or bsd\n" unless ( $ctx->is_linux && !$ctx->is_cross ) || $ctx->is_bsd;
};
on_load sub ($ctx) {
    $ctx->add_env( PATH => 'bin' );
};
on_install sub ($ctx) {
    my $stage   = $ctx->stage_dir;
    my $aclocal = File::Spec->catdir( $stage, 'share', 'aclocal' );
    make_path($aclocal);
    #
    $ctx->prepend_env_path( 'PKG_CONFIG_PATH', File::Spec->catdir( $stage, 'lib', 'pkgconfig' ), File::Spec->catdir( $stage, 'share', 'pkgconfig' ) );
    $ctx->prepend_env_path( 'LD_LIBRARY_PATH', File::Spec->catdir( $stage, 'lib' ) );
    $ctx->prepend_env_path( 'ACLOCAL_PATH',    $aclocal );
    $ctx->set_env( 'ACLOCAL', "aclocal -I $aclocal" );
    #
    my @configs = (
        '-Ddtd_validation=false', '-Ddocumentation=false',
        '-Dtests=false',          '-Dc_link_args=-lm',
        '-Dscanner=' . ( $ctx->is_cross ? 'false' : 'true' )
    );
    $ctx->meson_install( \@configs );
};
on_test sub ($ctx) {
    $ctx->run( 'wayland-scanner', '--version' ) unless $ctx->is_cross;
    $ctx->has_cfuncs( 'wl_list_init', includes => 'wayland-util.h' ) or die "wl_list_init link test failed\n";
};
