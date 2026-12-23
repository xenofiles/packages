use v5.40;
use xenofile;
#
name 'libxau';
homepage 'https://www.x.org/';
description 'X.Org: A Sample Authorization Protocol for X';
license 'MIT';
#
add_urls(
    xorg   => 'https://www.x.org/archive/individual/lib/libXau-$(version).tar.gz',
    mirror => 'https://featherwallet.org/files/sources/libXau-$(version).tar.gz'
);
#
add_version 'xorg:1.0.12'   => '2402dd938da4d0a332349ab3d3586606175e19cb32cb9fe013c19f1dc922dcee';
add_version 'mirror:1.0.12' => '2402dd938da4d0a332349ab3d3586606175e19cb32cb9fe013c19f1dc922dcee';
add_version 'xorg:1.0.11'   => '3a321aaceb803577a4776a5efe78836eb095a9e44bbc7a465d29463e1a14f189';
add_version 'xorg:1.0.10'   => '51a54da42475d4572a0b59979ec107c27dacf6c687c2b7b04e5cf989a7c7e60c';
#
add_configs shared => { type => 'bool', default => sub ($ctx) { $ctx->abi->is_shared }, description => 'Build shared library' };
#
# Map system pkg-config (xau.pc on Linux, BSDs, and Cygwin) and distro package managers
add_extsources 'pkgconfig::xau', when => sub ($ctx) { !$ctx->is_windows };
add_extsources 'apt::libxau-dev', 'pacman::libxau', when => { plat => 'linux' };
#
my sub _is_unix_build ($ctx) {
    return $ctx->is_plat(qw[macosx linux bsd cygwin]) || ( $ctx->is_cross && !$ctx->is_windows && !$ctx->is_android && !$ctx->is_wasm );
}
#
on_check sub ($ctx) {
    die "libxau is not supported on Windows\n" if $ctx->is_windows;
};
#
on_load sub ($ctx) {
    if ( _is_unix_build($ctx) ) {
        $ctx->add_requires_tool('pkgconfig');
        $ctx->add_requires( 'util-macros', 'xorgproto' );
    }
};
#
on_install sub ($ctx) {
    my @configs = (
        '--sysconfdir=' . $ctx->stage_dir . '/etc',
        '--localstatedir=' . $ctx->stage_dir . '/var',
        '--disable-dependency-tracking',
        '--disable-silent-rules',
        '--enable-static=' . ( $ctx->is_shared ? 'no'  : 'yes' ),
        '--enable-shared=' . ( $ctx->is_shared ? 'yes' : 'no' )
    );
    if ( $ctx->option('pic') ) {
        push @configs, '--with-pic';
    }
    $ctx->autotools_install( \@configs );
};
#
on_test sub ($ctx) {
    $ctx->has_ctypes( 'Xauth', includes => 'X11/Xauth.h' ) or die "Xauth type check failed\n";
};
