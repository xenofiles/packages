use File::Copy ();
use File::Spec ();
use xenofile;
#
name 'bzip2';
homepage 'https://sourceware.org/bzip2/';
description 'Freely available, patent free, high-quality data compressor.';
#
add_urls 'https://sourceware.org/pub/bzip2/bzip2-$(version).tar.gz', 'https://pub.sortix.org/mirror/bzip2/bzip2-$(version).tar.gz';
add_versions '1.0.8' => 'ab5a03176ee106d3f0fa90e381da478ddae405918153cca248e682cd0c4a2269';
#
add_extsources 'pacman::bzip2', when => { plat => 'mingw', subhost => 'msys' };
add_extsources 'pacman::bzip2', 'apt::libbz2-dev', when => { plat => 'linux' };
add_extsources 'brew::bzip2',   when => { plat => 'macosx' };
#
add_tool_deps 'cmake';
#
on_load sub ($ctx) {

    # @see https://github.com/xmake-io/xmake-repo/pull/8179#issuecomment-3327113818, patches from msys2/MINGW-packages.
    if ( $ctx->is_plat( 'msys', 'mingw', 'cygwin' ) ) {
        $ctx->add_patches( '*', 'patches/cygming.patch',       '7e67f77172b19f3e6c1f0875b1d3e9cb79211f8e1c752794ef9afd3704f928cf' );
        $ctx->add_patches( '*', 'patches/show-progress.patch', '57f35bd9ef9113629c1d0ab6bcbbb7c0df0f7f4402ba0dccada32aa1cfe838f5' );
    }
};
#
on_install sub ($ctx) {
    my $enable_tools = !$ctx->is_wasm;
    $ctx->add_env( 'PATH', 'bin' ) unless $ctx->is_plat( 'iphoneos', 'android' );
    $ctx->copy_port;
    #
    my @configs = (
        '-DCMAKE_BUILD_TYPE=' .  ( $ctx->is_debug  ? 'Debug' : 'Release' ),
        '-DBUILD_SHARED_LIBS=' . ( $ctx->is_shared ? 'ON'    : 'OFF' ),
        '-DENABLE_TOOLS=' .      ( $enable_tools   ? 'ON'    : 'OFF' )
    );
    $ctx->cmake_install( \@configs );
    #
    if ($enable_tools) {
        my $bindir = File::Spec->catdir( $ctx->stage_dir, 'bin' );
        if ( $ctx->is_plat( 'windows', 'mingw', 'msys', 'cygwin' ) ) {
            my $src = File::Spec->catfile( $bindir, 'bzip2.exe' );
            File::Copy::copy( $src, File::Spec->catfile( $bindir, 'bzcat.exe' ) )   if -f $src;
            File::Copy::copy( $src, File::Spec->catfile( $bindir, 'bunzip2.exe' ) ) if -f $src;
        }
        elsif ( $ctx->is_subhost('windows') ) {
            my $src = File::Spec->catfile( $bindir, 'bzip2' );
            File::Copy::copy( $src, File::Spec->catfile( $bindir, 'bzcat' ) )   if -f $src;
            File::Copy::copy( $src, File::Spec->catfile( $bindir, 'bunzip2' ) ) if -f $src;
        }
        else {
            my $link = sub ( $target, $alias ) {
                my $dst = File::Spec->catfile( $bindir, $alias );
                unlink $dst if -l $dst || -e $dst;
                symlink $target, $dst or die "Failed to symlink '$dst' -> '$target': $!\n";
            };
            $link->( 'bzip2', 'bzcat' );
            $link->( 'bzip2', 'bunzip2' );
            #
            for my $script (qw[bzdiff bzgrep bzmore]) {
                my $s = File::Spec->catfile( $ctx->src_dir, $script );
                my $d = File::Spec->catfile( $bindir,       $script );
                if ( -f $s ) {
                    File::Copy::copy( $s, $d ) or die "Failed to copy '$s' to '$d': $!\n";
                    chmod 0755, $d;
                }
            }
            $link->( 'bzdiff', 'bzcmp' );
            $link->( 'bzgrep', 'bzegrep' );
            $link->( 'bzgrep', 'bzfgrep' );
            $link->( 'bzmore', 'bzless' );
        }
    }
};
#
on_test sub ($ctx) {
    if ( !$ctx->is_cross ) {
        $ctx->run( 'bunzip2', '--help' );
        $ctx->run( 'bzcat',   '--help' );
        $ctx->run( 'bzip2',   '--help' );
    }
    die "BZ2_bzCompressInit test failed\n" unless $ctx->has_cfuncs( 'BZ2_bzCompressInit', includes => 'bzlib.h' );
};
