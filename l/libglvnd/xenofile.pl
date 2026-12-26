use v5.40;
use xenofile;
#
name 'libglvnd';
homepage 'https://gitlab.freedesktop.org/glvnd/libglvnd';
description 'libglvnd: the GL Vendor-Neutral Dispatch library';
license 'MIT';
driver 'meson';
#
add_urls 'https://gitlab.freedesktop.org/glvnd/libglvnd/-/archive/$(version)/libglvnd-$(version).tar.gz',
    'https://gitlab.freedesktop.org/glvnd/libglvnd.git';
add_versions 'v1.3.4' => 'c42061da999f75234f9bca501c21144d9a5768c5911d674eceb8650ce3fb94bb';
#
add_configs shared => { type => 'bool', default => true, readonly => true, description => 'Build shared library.' };
#
add_extsources 'pkgconfig::gl', 'apt::libglvnd-dev', 'pacman::libglvnd', when => { plat => 'linux' };
add_extsources 'pkgconfig::gl', when => { plat => 'bsd' };
#
add_tool_deps qw[meson ninja pkg-config python@^3.0];
add_deps qw[libx11 libxext xorgproto];
#
on_check sub ($ctx) {
    die "libglvnd is only supported on Linux and BSD\n" unless $ctx->is_plat(qw[linux bsd]);
};
#
on_install sub ($ctx) {
    my @cflags = map { Xeno::Util::quote_flag("-I$_") } Xeno::Util::dedup_first( map { $_->include_dirs } $ctx->deps );
    $ctx->meson_install(
        [   qw[
                -Dx11=enabled
                -Dglx=enabled
                -Dheaders=true
            ]
        ],
        ( @cflags ? ( cflags => \@cflags ) : () )
    );
};
#
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'glInitNames', includes => 'GL/gl.h' ) or die "glInitNames link test failed\n";
};
