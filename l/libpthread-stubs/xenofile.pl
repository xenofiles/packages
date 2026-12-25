use v5.40;
use xenofile;
#
name 'libpthread-stubs';
homepage 'https://www.x.org/';
description 'X.Org: pthread-stubs.pc';
license 'MIT';
#
add_urls 'https://xcb.freedesktop.org/dist/libpthread-stubs-$(version).tar.gz',
    'https://www.x.org/archive/individual/lib/libpthread-stubs-$(version).tar.gz';
#
add_versions
    '0.4' => '50d5686b79019ccea08bcbd7b02fe5a40634abcfd4146b6e75c6420cc170e9d9',
    '0.5' => '593196cc746173d1e25cb54a93a87fd749952df68699aab7e02c085530e87747';
#
add_extsources 'pkgconfig::pthread-stubs';
add_tool_deps 'pkg-config';
#
on_check sub ($ctx) {
    die "libpthread-stubs is not supported on " . $ctx->plat . "\n" unless $ctx->is_plat(qw[macosx linux bsd cygwin]) || $ctx->is_cross;
};
#
on_install sub ($ctx) {
    $ctx->autotools_install;
};
#
on_test sub ($ctx) {
    $ctx->run_tool( 'pkg-config', '--exists', 'pthread-stubs' );
};
