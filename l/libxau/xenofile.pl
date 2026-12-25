use v5.40;
use File::Spec ();
use xenofile;
#
name 'libxau';
homepage 'https://www.x.org/';
description 'X.Org: A Sample Authorization Protocol for X';
license 'MIT';
#
add_urls xorg   => 'https://www.x.org/archive/individual/lib/libXau-$(version).tar.gz';
add_urls mirror => 'https://featherwallet.org/files/sources/libXau-$(version).tar.gz';
#
add_versions
    'xorg:1.0.10'   => '51a54da42475d4572a0b59979ec107c27dacf6c687c2b7b04e5cf989a7c7e60c',
    'xorg:1.0.11'   => '3a321aaceb803577a4776a5efe78836eb095a9e44bbc7a465d29463e1a14f189',
    'xorg:1.0.12'   => '2402dd938da4d0a332349ab3d3586606175e19cb32cb9fe013c19f1dc922dcee',
    'mirror:1.0.12' => '2402dd938da4d0a332349ab3d3586606175e19cb32cb9fe013c19f1dc922dcee';
#
add_extsources 'pkgconfig::xau';
add_extsources 'apt::libxau-dev', 'pacman::libxau', when => { plat => 'linux' };
#
add_configs shared => { type => 'bool', default => true, description => 'Build shared library' };
#
on_check sub ($ctx) {
    die "libxau is not supported on " . $ctx->plat . "\n" unless $ctx->is_plat(qw[macosx linux bsd cygwin]) || $ctx->is_cross;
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
    my @configs = (
        '--sysconfdir=' . File::Spec->catdir( $ctx->stage_dir, 'etc' ), '--localstatedir=' . File::Spec->catdir( $ctx->stage_dir, 'var' ),
        '--disable-dependency-tracking',                                '--disable-silent-rules'
    );
    push @configs, '--with-pic' if $ctx->option('pic');
    $ctx->autotools_install( \@configs );
};
#
on_test sub ($ctx) {
    $ctx->has_ctypes( 'Xauth', includes => 'X11/Xauth.h' ) or die "Xauth type test failed\n";
};
