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
add_version '1.5.0' => 'a806f8a92f879dcd0146f3f1153fdffe845f2fc0df9b1a26c19312b7b0a29c86';
add_version '1.4.0' => '48ed850ce772fef1b44ca23639b0a57e38884045ed2cbb18ab137ef33ec713f9';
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
    $ctx->has_cincludes('X11/Xtrans/Xtrans.h') or die "X11/Xtrans/Xtrans.h check failed\n";
};
