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
add_versions
    '1.6.0' => '936b74c60b19c317c3f3cb1b114575032528dbdaf428740483200ea874c2ca0a',
    '1.5.0' => 'a806f8a92f879dcd0146f3f1153fdffe845f2fc0df9b1a26c19312b7b0a29c86',
    '1.4.0' => '48ed850ce772fef1b44ca23639b0a57e38884045ed2cbb18ab137ef33ec713f9';
#
add_extsources 'pkgconfig::xtrans';
add_extsources 'apt::xtrans-dev', 'pacman::xtrans', when => { plat => 'linux' };
#
on_check sub ($ctx) {
    die "xtrans is not supported on Windows\n" if $ctx->is_windows;
};
#
on_check sub ($ctx) {
    die "xtrans is not supported on " . $ctx->plat . "\n" unless $ctx->is_plat(qw[macosx linux bsd cygwin]) || $ctx->is_cross;
};
#
on_load sub ($ctx) {
    if ( $ctx->is_plat(qw[macosx linux bsd cygwin]) || $ctx->is_cross ) {
        $ctx->add_requires_tool('pkg-config');
        $ctx->add_requires(qw[util-macros xorgproto]);
    }
};
#
on_install sub ($ctx) {
    $ctx->replace_in_file( 'Xtranslcl.c', '# include <sys/stropts.h>', '# include <sys/ioctl.h>', plain => true );
    $ctx->replace_in_file( 'Xtranslcl.c', '# include <stropts.h>',     '# include <sys/ioctl.h>', plain => true );
    my @configs = (
        '--sysconfdir=' . File::Spec->catdir( $ctx->stage_dir, 'etc' ), '--localstatedir=' . File::Spec->catdir( $ctx->stage_dir, 'var' ),
        '--disable-dependency-tracking',                                '--disable-silent-rules',
        '--enable-docs=no'
    );
    $ctx->autotools_install( \@configs );
};
#
on_test sub ($ctx) {
    $ctx->has_ctypes( 'Xtransaddr', includes => 'X11/Xtrans/Xtrans.h' ) or die "Xtransaddr type test failed\n";
};
