use v5.40;
use xenofile;
#
name 'libglvnd';
homepage 'https://gitlab.freedesktop.org/glvnd/libglvnd';
description 'The GL Vendor-Neutral Dispatch library';
license 'MIT';
driver 'meson';
#
add_urls 'https://gitlab.freedesktop.org/glvnd/libglvnd/-/releases/v$(version)/downloads/libglvnd-$(version).tar.gz',
    'https://gitlab.freedesktop.org/glvnd/libglvnd.git';
add_version '1.7.0' => '13ae5bb99a5a2869fbe00aadb49b21fd9c13dfbf59844b0f88d521098094d44a';
#
add_extsources 'pkgconfig::gl',        'pkgconfig::opengl';
add_extsources 'apt::libgl1-mesa-dev', when => { plat => 'linux' };
#
add_tool_deps qw[meson ninja pkg-config python@^3.0];
add_deps qw[libx11 libxext xorgproto];
#
on_check sub ($ctx) {
    die "libglvnd is only supported on Linux and BSD\n" unless $ctx->is_plat(qw[linux bsd]);
};
#
on_install sub ($ctx) {
    $ctx->meson_install(
        [   qw[
                -Dx11=enabled
                -Dglx=enabled
                -Degl=true
                -Dgles1=true
                -Dgles2=true
                -Dheaders=true
            ]
        ]
    );
};
#
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'glXQueryVersion', includes => 'GL/glx.h' ) or die "glXQueryVersion link test failed\n";
};
