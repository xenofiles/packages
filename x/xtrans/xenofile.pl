use v5.40;
use xenofile;
#
name 'xtrans';
kind 'header_only';
homepage 'https://www.x.org/';
description 'X.Org: X Network Transport layer shared code';
license 'MIT';
#
add_urls(
    'https://xorg.freedesktop.org/archive/individual/lib/xtrans-$(version).tar.gz',
    'https://www.x.org/archive/individual/lib/xtrans-$(version).tar.gz'
);
#
add_version '1.5.0' => '1ba4b703696bfdd206cc269ce147f9be6d4e24ef5c5d013739bf83451f28b493';
add_version '1.4.0' => '377c4496bf14358ad633e47d716d0430ecc322f16432f459e3e001bfb4979b41';
#
add_extsources 'pkgconfig::xtrans', when => sub ($ctx) { !$ctx->is_windows };
add_extsources 'apt::xtrans-dev',   when => { plat => 'linux' };
#
on_check sub ($ctx) {
    die "xtrans is not supported on Windows\n" if $ctx->is_windows;
};
#
on_load sub ($ctx) {
    if ( !$ctx->is_windows ) {
        $ctx->add_requires_tool('pkgconfig');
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
    $ctx->has_cincludes('X11/Xtrans/Xtrans.h') or die "X11/Xtrans/Xtrans.h check failed\n";
};
