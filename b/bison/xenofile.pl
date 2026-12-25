use xenofile;
use File::Path qw[remove_tree];
use File::Spec ();
#
name 'bison';
kind 'binary';
homepage 'https://www.gnu.org/software/bison/';
description 'A general-purpose parser generator.';
license 'GPL-3.0';
#
my $IS_UNIX = sub ($ctx) { !$ctx->host_abi->is_plat(qw[windows mingw msys]) };
#
on_source sub ($ctx) {
    if ( $IS_UNIX->($ctx) ) {
        $ctx->add_urls(
            'https://ftp.gnu.org/gnu/bison/bison-$(version).tar.gz',
            'https://mirrors.ustc.edu.cn/gnu/bison/bison-$(version).tar.gz',
            'https://mirror.csclub.uwaterloo.ca/gnu/bison/bison-$(version).tar.gz'
        );
    }
};
#
add_versions
    '3.7.4' => 'fbabc7359ccd8b4b36d47bfe37ebbce44805c052526d5558b95eda125d1677e2',
    '3.7.6' => '69dc0bb46ea8fc307d4ca1e0b61c8c355eb207d0b0c69f4f8462328e74d7b9ea',
    '3.8.2' => '06c9e13bdf7eb24d4ceb6b59205a4f67c2c7e7213119644430fe82fbd14a0abb';
#
add_extsources 'pacman::bison', when => { subhost => 'msys' };
#
on_load sub ($ctx) {
    if ( $ctx->is_windows ) {
        $ctx->add_requires( 'winflexbison', private => true );
    }
    elsif ( $ctx->is_plat(qw[linux bsd]) ) {
        $ctx->add_requires('m4');
    }
    $ctx->add_env( PATH => 'bin' );
};
on_install sub ($ctx) {
    return if $ctx->is_subhost('msys');
    $ctx->add_env( 'BISON_PKGDATADIR', 'share/bison' );
    $ctx->mark_as_pathenv('BISON_PKGDATADIR');
    #
    if ( $ctx->is_windows ) {
        my $wfb = $ctx->dep('winflexbison') // die "Missing winflexbison dependency\n";
        Xeno::Util::copy_tree( $wfb->prefix, $ctx->stage_dir );
        unlink File::Spec->catfile( $ctx->stage_dir, 'bin',     'flex.exe' );
        unlink File::Spec->catfile( $ctx->stage_dir, 'include', 'FlexLexer.h' );
        return;
    }
    #
    $ctx->autotools_install;
    my $doc = File::Spec->catdir( $ctx->stage_dir, 'share', 'doc' );
    remove_tree($doc) if -d $doc;
};
on_test sub ($ctx) {
    $ctx->run( 'bison', '-h' ) unless $ctx->is_cross;
};
