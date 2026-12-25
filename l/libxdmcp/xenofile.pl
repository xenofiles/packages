use v5.40;
use File::Spec;
use xenofile;
#
name 'libxdmcp';
homepage 'https://www.x.org/';
description 'X.Org: X Display Manager Control Protocol library';
license 'MIT';
#
add_urls xorg   => 'https://www.x.org/archive/individual/lib/libXdmcp-$(version).tar.gz';
add_urls mirror => 'https://www.rro.rs/gentoo-distfiles/distfiles/25/libXdmcp-$(version).tar.xz';
#
add_versions
    'xorg:1.1.3'   => '2ef9653d32e09d1bf1b837d0e0311024979653fe755ad3aaada8db1aa6ea180c',
    'xorg:1.1.4'   => '55041a8ff8992ab02777478c4b19c249c0f8399f05a752cb4a1a868a9a0ccb9a',
    'xorg:1.1.5'   => '31a7abc4f129dcf6f27ae912c3eedcb94d25ad2e8f317f69df6eda0bc4e4f2f3',
    'mirror:1.1.5' => 'd8a5222828c3adab70adf69a5583f1d32eb5ece04304f7f8392b6a353aa2228c';
#
add_extsources 'pkgconfig::xdmcp';
add_extsources 'apt::libxdmcp-dev', 'pacman::libxdmcp', when => { plat => 'linux' };
#
add_configs shared => { type => 'bool', default => true, description => 'Build shared library' };
#
on_check sub ($ctx) {
    die "libxdmcp is not supported on " . $ctx->plat . "\n" unless $ctx->is_plat(qw[macosx linux bsd]) || $ctx->is_cross;
};
#
on_load sub ($ctx) {
    if ( $ctx->is_plat(qw[macosx linux bsd]) || $ctx->is_cross ) {
        $ctx->add_requires_tool('pkg-config');
        $ctx->add_requires('xorgproto');
    }
};
#
on_install sub ($ctx) {
    my @configs = (
        '--sysconfdir=' . File::Spec->catdir( $ctx->stage_dir, 'etc' ), '--localstatedir=' . File::Spec->catdir( $ctx->stage_dir, 'var' ),
        '--disable-dependency-tracking',                                '--disable-silent-rules',
        '--enable-docs=no'
    );
    push @configs, '--with-pic' if $ctx->option('pic');
    $ctx->autotools_install( \@configs );
};
#
on_test sub ($ctx) {
    $ctx->has_ctypes( 'xdmOpCode', includes => 'X11/Xdmcp.h' ) or die "xdmOpCode type test failed\n";
};
