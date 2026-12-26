use v5.40;
use xenofile;
#
name 'xorgproto';
kind 'header_only';
homepage 'https://www.x.org/';
description 'X.Org: Protocol Headers';
license 'MIT';
#
add_urls(
    xorg   => 'https://xorg.freedesktop.org/archive/individual/proto/xorgproto-$(version).tar.gz',
    mirror => 'https://support.garz-fricke.com/mirror/xorgproto-$(version).tar.xz'
);
#
add_version 'xorg:2023.2'   => 'c791aad9b5847781175388ebe2de85cb5f024f8dabf526d5d699c4f942660cc3';
add_version 'mirror:2023.2' => 'b61fbc7db82b14ce2dc705ab590efc32b9ad800037113d1973811781d5118c2c';
add_version 'xorg:2022.2'   => 'da351a403d07a7006d7bdc8dcfc14ddc1b588b38fb81adab9989a8eef605757b';
add_version 'xorg:2021.5'   => 'be6ddd6590881452fdfa170c1c9ff87209a98d36155332cbf2ccbc431add86ff';
#
# Map system pkg-config (xproto.pc) across Linux, BSDs, and Cygwin
add_extsources 'pkgconfig::xproto', when => sub ($ctx) { !$ctx->is_windows };
add_extsources 'apt::x11proto-dev', when => { plat => 'linux' };
#
my sub _is_unix_build ($ctx) {
    return $ctx->is_plat(qw[macosx linux bsd cygwin]) || ( $ctx->is_cross && !$ctx->is_windows && !$ctx->is_android && !$ctx->is_wasm );
}
#
on_check sub ($ctx) {
    die "xorgproto is not supported on Windows\n" if $ctx->is_windows;
};
#
on_load sub ($ctx) {
    if ( _is_unix_build($ctx) ) {
        $ctx->add_requires_tool('pkg-config');
        $ctx->add_requires('util-macros');
    }
};
#
on_install sub ($ctx) {
    my @configs = (
        '--sysconfdir=' . $ctx->stage_dir . '/etc', '--localstatedir=' . $ctx->stage_dir . '/var',
        '--disable-dependency-tracking',            '--disable-silent-rules'
    );
    $ctx->autotools_install( \@configs );
};
#
on_test sub ($ctx) {
    $ctx->has_cincludes('X11/Xproto.h') or die "X11/Xproto.h check failed\n";
};
