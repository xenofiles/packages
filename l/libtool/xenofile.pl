use xenofile;
use File::Spec ();
#
name 'libtool';
kind 'binary';
homepage 'https://www.gnu.org/software/libtool/';
description 'A generic library support script.';
#
add_urls 'http://ftpmirror.gnu.org/libtool/libtool-$(version).tar.gz', 'https://mirrors.ustc.edu.cn/gnu/libtool/libtool-$(version).tar.gz',
    'git://git.savannah.gnu.org/libtool.git';
#
add_urls temp => 'https://alpha.gnu.org/gnu/libtool/libtool-$(version).tar.xz';
#
add_versions
    '2.4.6'      => 'e3bd4d5d3d025a36c21dd6af7ea818a2afcd4dfc1ea5a17b39d7854bcd0c06e3',
    '2.4.5'      => '509cb49c7de14ce7eaf88993cf09fd4071882699dfd874c2e95b31ab107d6987',
    '2.4.7'      => '04e96c2404ea70c590c546eba4202a4e12722c640016c12b9b2f1ce3d481e9a8',
    '2.5.4'      => 'da8ebb2ce4dcf46b90098daf962cffa68f4b4f62ea60f798d0ef12929ede6adf',
    'temp:2.6.0' => '69e6d28ae880fda08e0dc080ef2e38077ea2765a0d84e1afcfcfe1e605c911ac';
#
add_syslinks 'dl', when => { plat => 'linux' };
#
add_extsources 'apt::libtool', 'pacman::libtool', when => { host => 'linux' };
add_extsources 'brew::libtool', when => { host => 'macosx' };
#
add_tool_deps 'autoconf', 'm4';
#
on_check sub ($ctx) {
    die "libtool only supports macosx, linux, or bsd\n" unless $ctx->is_plat(qw[macosx linux bsd]);
};
on_load sub ($ctx) {
    $ctx->add_env( PATH => 'bin' ) if $ctx->xenofile->kind ne 'binary';
};
on_install sub ($ctx) {
    my @configs = (
        '--disable-dependency-tracking',                         '--enable-ltdl-install',
        '--enable-shared=' . ( $ctx->is_shared ? 'yes' : 'no' ), '--enable-static=' . ( $ctx->is_shared ? 'no' : 'yes' )
    );
    $ctx->autotools_install( \@configs );
    #
    if ( $ctx->is_plat('macosx') ) {
        my $bindir = File::Spec->catdir( $ctx->stage_dir, 'bin' );
        my $src    = File::Spec->catfile( $bindir, 'libtoolize' );
        my $dst    = File::Spec->catfile( $bindir, 'glibtoolize' );
        if ( -f $src && !-e $dst ) {
            symlink $src, $dst or die "Failed to symlink '$dst' -> '$src': $!\n";
        }
    }
};
on_test sub ($ctx) {
    if ( $ctx->kind ne 'binary' ) {
        $ctx->has_cfuncs( 'lt_dlopen', includes => 'ltdl.h' ) or die "lt_dlopen link test failed\n";
    }
    else {
        $ctx->run( 'libtool', '--version' );
    }
};
