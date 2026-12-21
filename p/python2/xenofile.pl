use xenofile;
use File::Basename qw[basename];
use File::Copy     qw[copy];
use File::Glob     qw[bsd_glob];
use File::Path     qw[make_path];
use File::Spec     ();
#
name 'python2';
homepage 'https://www.python.org/';
description 'The python programming language.';
#
my $IS_WIN_X86 = sub ($ctx) { $ctx->host_abi->is_windows && $ctx->host_abi->is_arch('x86') };
my $IS_WIN_X64 = sub ($ctx) { $ctx->host_abi->is_windows && !$ctx->host_abi->is_arch('x86') };
my $IS_UNIX    = sub ($ctx) { !$ctx->host_abi->is_windows };
#
add_urls 'https://cdn.jsdelivr.net/gh/xmake-mirror/python-releases@$(version)/python-$(version).win32.tar.gz',
    'https://github.com/xmake-mirror/python-releases/raw/$(version)/python-$(version).win32.tar.gz',
    'https://gitlab.com/xmake-mirror/python-releases/-/raw/$(version)/python-$(version).win32.tar.gz', when => $IS_WIN_X86;
#
add_versions
    '2.7.15' => '4a7be2b440b74776662daaeb6bb6c5574bb6d0f4ddc0ad03ce63571ab2353303',
    '2.7.18' => '9efaf273aa2e7d23fa22efa2936619ec91cf9ee189f707e375f9063fadeabcd6',
    when     => $IS_WIN_X86;
#
add_urls 'https://cdn.jsdelivr.net/gh/xmake-mirror/python-releases@$(version)/python-$(version).win64.tar.gz',
    'https://github.com/xmake-mirror/python-releases/raw/$(version)/python-$(version).win64.tar.gz',
    'https://gitlab.com/xmake-mirror/python-releases/-/raw/$(version)/python-$(version).win64.tar.gz', when => $IS_WIN_X64;
#
add_versions
    '2.7.15' => 'c81c4604b4176ff26be8d37cf48a2582e71a5e8f475b531c2e5d032a39511acb',
    '2.7.18' => '0e1adec089c4358b4ff1cd392c8bd7c975e0bf7c279aee91e7aaa04c00fb2c10',
    when     => $IS_WIN_X64;
#
add_urls 'https://www.python.org/ftp/python/$(version)/Python-$(version).tgz',
    'https://github.com/xmake-mirror/cpython/releases/download/v$(version)/Python-$(version).tgz', when => $IS_UNIX;
#
add_versions
    '2.7.15' => '18617d1f15a380a919d517630a9cd85ce17ea602f9bbdc58ddc672df4b0239db',
    '2.7.18' => 'da3080e3b488f648a3d7a4560ddee895284c3380b11d6de75edb986526b9a814',
    when     => $IS_UNIX;
#
add_deps qw[openssl ca-certificates], when => { plat => [qw(macosx linux bsd)] };
add_deps qw[libffi zlib],             when => { plat => [qw(linux bsd)] };
add_syslinks qw[util pthread dl], when => { plat => [qw(linux bsd)] };
#
on_load sub ($ctx) {
    if ( $ctx->is_plat(qw[windows msys cygwin]) ) {
        $ctx->add_pathenv( PYTHONPATH => 'Lib/site-packages' );
        $ctx->add_pathenv( PATH       => 'bin' );
    }
    else {
        my ( $maj, $min ) = split /\./, $ctx->version;
        $ctx->add_pathenv( PYTHONPATH => "lib/python$maj.$min/site-packages" );
        $ctx->add_pathenv( PATH       => 'bin' );
    }
};
on_install sub ($ctx) {
    my $stage = $ctx->stage_dir;
    if ( $ctx->is_plat(qw[windows msys cygwin]) ) {
        Xeno::Util::copy_tree( $ctx->src_dir, $stage );
        my $bin_dir = File::Spec->catdir( $stage, 'bin' );
        my $lib_dir = File::Spec->catdir( $stage, 'lib' );
        make_path( $bin_dir, $lib_dir );
        for my $f ( bsd_glob( File::Spec->catfile( $ctx->src_dir, '*.exe' ) ), bsd_glob( File::Spec->catfile( $ctx->src_dir, '*.dll' ) ) ) {
            copy( $f, File::Spec->catfile( $bin_dir, basename($f) ) ) or die $!;
        }
        for my $f ( bsd_glob( File::Spec->catfile( $ctx->src_dir, 'libs', '*' ) ) ) {
            copy( $f, File::Spec->catfile( $lib_dir, basename($f) ) ) or die $!;
        }
        my $py_exe = File::Spec->catfile( $bin_dir, 'python.exe' );
        copy( $py_exe, File::Spec->catfile( $bin_dir, 'python2.exe' ) ) or die $!;
        $ctx->run( $py_exe, '-m', 'pip', 'install', 'wheel' );
        return;
    }
    my @configs = (
        '--enable-ipv6',                                      '--with-ensurepip',
        '--enable-optimizations',                             '--libdir=' . File::Spec->catdir( $stage, 'lib' ),
        '--datadir=' . File::Spec->catdir( $stage, 'share' ), '--datarootdir=' . File::Spec->catdir( $stage, 'share' )
    );
    $ctx->set_env( 'PYTHONHOME', '' );
    $ctx->set_env( 'PYTHONPATH', '' );
    $ctx->autotools_install( \@configs, cflags => ( $ctx->is_linux ? ['-fPIC'] : [] ) );
    $ctx->add_include_dirs( File::Spec->catdir( $stage, 'include', 'python2.7' ) );
};
on_test sub ($ctx) {
    $ctx->run( 'python2', '--version' );
    $ctx->run( 'python2', '-c', 'import pip, setuptools, wheel' );
    if ( $ctx->kind ne 'binary' ) {
        $ctx->has_cfuncs( 'PyModule_New', includes => 'Python.h' ) or die "PyModule_New link test failed\n";
    }
};
