use File::Copy ();
use File::Spec ();
use Xeno::Util ();
use xenofile;
#
name 'python2';
homepage 'https://www.python.org/';
description 'The python programming language.';
#
my $IS_WIN_X86   = sub ($ctx) { $ctx->host_abi->is_plat('windows') && $ctx->host_abi->is_arch('x86') };
my $IS_WIN_X64   = sub ($ctx) { $ctx->host_abi->is_plat('windows') && !$ctx->host_abi->is_arch('x86') };
my $IS_UNIX_HOST = sub ($ctx) { !$ctx->host_abi->is_plat('windows') };
#
add_urls 'https://cdn.jsdelivr.net/gh/xmake-mirror/python-releases@$(version)/python-$(version).win32.tar.gz',
    'https://github.com/xmake-mirror/python-releases/raw/$(version)/python-$(version).win32.tar.gz',
    'https://gitlab.com/xmake-mirror/python-releases/-/raw/$(version)/python-$(version).win32.tar.gz', when => $IS_WIN_X86;
add_versions
    '2.7.15' => '4a7be2b440b74776662daaeb6bb6c5574bb6d0f4ddc0ad03ce63571ab2353303',
    '2.7.18' => '9efaf273aa2e7d23fa22efa2936619ec91cf9ee189f707e375f9063fadeabcd6',
    when     => $IS_WIN_X86;
#
add_urls 'https://cdn.jsdelivr.net/gh/xmake-mirror/python-releases@$(version)/python-$(version).win64.tar.gz',
    'https://github.com/xmake-mirror/python-releases/raw/$(version)/python-$(version).win64.tar.gz',
    'https://gitlab.com/xmake-mirror/python-releases/-/raw/$(version)/python-$(version).win64.tar.gz', when => $IS_WIN_X64;
add_versions
    '2.7.15' => 'c81c4604b4176ff26be8d37cf48a2582e71a5e8f475b531c2e5d032a39511acb',
    '2.7.18' => '0e1adec089c4358b4ff1cd392c8bd7c975e0bf7c279aee91e7aaa04c00fb2c10',
    when     => $IS_WIN_X64;
#
add_urls 'https://www.python.org/ftp/python/$(version)/Python-$(version).tgz',
    'https://github.com/xmake-mirror/cpython/releases/download/v$(version)/Python-$(version).tgz', when => $IS_UNIX_HOST;
add_versions
    '2.7.15' => '18617d1f15a380a919d517630a9cd85ce17ea602f9bbdc58ddc672df4b0239db',
    '2.7.18' => 'da3080e3b488f648a3d7a4560ddee895284c3380b11d6de75edb986526b9a814',
    when     => $IS_UNIX_HOST;
#
add_tool_deps 'openssl', 'ca-certificates', when => { host => [ 'macosx', 'linux', 'bsd' ] };
add_tool_deps 'libffi', 'zlib', when => { host => [ 'linux', 'bsd' ] };
add_syslinks 'util', 'pthread', 'dl', when => { host => [ 'linux', 'bsd' ] };
#
on_load sub ($ctx) {
    if ( $ctx->host_abi->is_plat(qw[windows cygwin]) || $ctx->is_subhost('msys') ) {
        $ctx->add_includedirs('include');
        $ctx->add_env( 'PYTHONPATH', File::Spec->catdir( 'Lib', 'site-packages' ) );
        $ctx->add_env( 'PATH',       'bin' );
    }
    else {
        $ctx->add_includedirs( File::Spec->catdir( 'include', 'python2.7' ) );
        $ctx->add_env( 'PYTHONPATH', File::Spec->catdir( 'lib', 'python2.7', 'site-packages' ) );
        $ctx->add_env( 'PATH',       'bin' );
    }
};
on_install sub ($ctx) {
    my $stage = $ctx->stage_dir;
    if ( $ctx->host_abi->is_plat(qw[windows cygwin]) || $ctx->is_subhost('msys') ) {
        my $bindir = File::Spec->catdir( $stage, 'bin' );
        my $libdir = File::Spec->catdir( $stage, 'lib' );
        Xeno::Util::ensure_dir($_) for ( $bindir, $libdir );

        # If extracted inside an inner wrapper directory (e.g. python-2.7.18.win64/), unnest it
        my $content_dir = $ctx->src_dir;
        opendir my $top_dh, $content_dir or die "Cannot open src_dir: $!\n";
        my @top_entries = grep { $_ ne '.' && $_ ne '..' } readdir $top_dh;
        closedir $top_dh;
        if ( @top_entries == 1 && -d File::Spec->catdir( $content_dir, $top_entries[0] ) ) {
            $content_dir = File::Spec->catdir( $content_dir, $top_entries[0] );
        }
        Xeno::Util::copy_tree( $content_dir, $stage );
        my $libs_src = File::Spec->catdir( $content_dir, 'libs' );
        Xeno::Util::copy_tree( $libs_src, $libdir ) if -d $libs_src;
        opendir my $dh, $content_dir or die "Cannot open content_dir: $!\n";
        for my $entry ( readdir $dh ) {
            next if $entry eq '.' || $entry eq '..';
            my $src = File::Spec->catfile( $content_dir, $entry );
            next unless -f $src;
            if ( $entry =~ /\.(?:exe|dll)\z/i ) {
                File::Copy::copy( $src, File::Spec->catfile( $bindir, $entry ) ) or die "Failed to copy '$src' to '$bindir': $!\n";
            }
        }
        closedir $dh;
        my $py_bin  = File::Spec->catfile( $bindir, 'python.exe' );
        my $py2_bin = File::Spec->catfile( $bindir, 'python2.exe' );
        if ( -f $py_bin && !-f $py2_bin ) {
            File::Copy::copy( $py_bin, $py2_bin ) or die "Failed to copy python.exe to python2.exe: $!\n";
        }
        die "python.exe missing in '$bindir'\n" unless -f $py_bin;
        $ctx->run( $py_bin, '-m', 'pip', 'install', 'wheel' );
        return;
    }
    on_test sub ($ctx) {
        $ctx->run( 'python2', '--version' );
        $ctx->run( 'python2', '-c', 'import pip' );
        $ctx->run( 'python2', '-c', 'import setuptools' );
        $ctx->run( 'python2', '-c', 'import wheel' );
        if ( $ctx->kind ne 'binary' ) {
            die "PyModule_New test failed\n" unless $ctx->has_cfuncs( 'PyModule_New', includes => 'Python.h' );
        }
    }
};
