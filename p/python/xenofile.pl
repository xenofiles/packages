use lib '../../../Xeno.pm/lib';
use xenofile;
use File::Basename qw[basename dirname];
use File::Copy     qw[copy];
use File::Glob     qw[bsd_glob];
use File::Path     qw[make_path];
use File::Spec;
#
name 'python';
homepage 'https://www.python.org/';
description 'The python programming language.';
license 'PSF';
#
my $IS_WIN_X86   = sub ($ctx) { $ctx->host_abi->is_windows && $ctx->host_abi->is_arch('x86') };
my $IS_WIN_X64   = sub ($ctx) { $ctx->host_abi->is_windows && $ctx->host_abi->is_arch('x64') };
my $IS_WIN_ARM64 = sub ($ctx) { $ctx->host_abi->is_windows && $ctx->host_abi->is_arch('a64') };
my $IS_UNIX      = sub ($ctx) { !$ctx->host_abi->is_windows };
#
my %WIN32_VERS = (
    '2.7.18'  => '95e21c87c9f38fa8068e014fc3683c3bc2c827f64875e620b9ecd3c75976a79c',
    '3.7.9'   => '55c8a408a11e598964f5d581589cf7f8c622e3cad048dce331ee5a61e5a6f57f',
    '3.8.10'  => 'f520d2880578df076e3df53bf9e147b81b5328db02d8d873670a651fa076be50',
    '3.9.5'   => 'ce0bfe8ced874d8d74a6cf6a98f13f5afee27cffbaf2d1ee0f09d3a027fab299',
    '3.9.6'   => '2918246384dfb233bd8f8c2bcf6aa3688e6834e84ab204f7c962147c468f8d12',
    '3.9.10'  => 'e2c8e6b792748289ac27ef8462478022c96e24c99c4c3eb97d3afe510d9db646',
    '3.9.13'  => 'c60ec0da0adf3a31623073d4fa085da62747085a9f23f4348fe43dfe94ea447b',
    '3.10.6'  => 'c1a07f7685b5499f58cfad2bb32b394b853ba12b8062e0f7530f2352b0942096',
    '3.10.11' => '7fac6ed9a58623f31610024d2c4d6abb33fac0cf741ec1a5285d056b5933012e',
    '3.11.3'  => '992648876ecca6cfbe122dc2d9c358c9029d9fdb83ee6edd6e54926bf0360da6',
    '3.11.8'  => 'f5e399d12b00a4f73dc3078b7b4fe900e1de6821aa3e31d1c27c6ef4e33e95d9',
    '3.11.9'  => '2337068c1b320dc9692c4867ae25435f79b9d5855d467bffa7d5c7f8c21535a9',
    '3.12.3'  => '49bbcd200cda1f56452feeaf0954045e85b27a93b929034cc03ab198c4d9662e',
    '3.12.8'  => 'b4ec65bf24417c4098c8d1f30a30fec12680aedd7094de3caf35e5e2d55d9c46',
    '3.12.10' => 'c23a8efcecadbe19fead675c621af54dc8fa086f1526b568718343f06b6dc1d2',
    '3.13.1'  => 'f89b297ca94ced2fbdad7919518ebf05005f39637f8ec5b01e42f2c71d53a673',
    '3.13.2'  => '67ccaa5e8fb05e8e15a46f9262368fcfef190b1cfab3e2511acada7d68cf6464',
    '3.13.11' => '653e1afc3ff4ffec13d0b03633b9aaf4bf7c129bf17ca81429f92da21c4f932e',
    '3.13.12' => '457b41e1d630b4dca0916aa12e77991a2e2e9f8be85917bfcd39b41723ffc573',
    '3.14.3'  => '12bb9251a2aa9800ce27f3af25056e04bc7b356033c5fcee2b6de86206d97751'
);
for my $v ( sort keys %WIN32_VERS ) {
    add_version
        $v => {
        url              => "https://github.com/xmake-mirror/python-windows/releases/download/$v/python-$v.win32.zip",
        sha256           => $WIN32_VERS{$v},
        strip_components => 0
        },
        when => $IS_WIN_X86;
}
#
my %WIN64_VERS = (

    # '2.7.18'  => '6680835ed5b818e2c041c7033bea47ace17f6f3b73b0d6efb6ded8598a266754',
    '3.7.9'   => 'd0d879c934b463d46161f933db53a676790d72f24e92143f629ee5629ae286bc',
    '3.8.10'  => 'acf35048274404dd415e190bf5b928fae3b03d8bb5dfbfa504f9a183361468bd',
    '3.9.5'   => '3265059edac21bf4c46fac13553a5d78417e7aa209eceeffd0250aa1dd8d6fdf',
    '3.9.6'   => '57ccd1b1b5fbc62882bd2a6f47df6e830ba39af741acf0a1d2f161eef4e87f2e',
    '3.9.10'  => '4cee67e2a529fe363e34f0da57f8e5c3fc036913dc838b17389b2319ead0927e',
    '3.9.13'  => '6774fdd872fc55b028becc81b7d79bdcb96c5e0eb1483cfcd38224b921c94d7d',
    '3.10.6'  => '8cbc234939a679687da44c3bbc6d6ce375ea4b84c4fa8dbc1bf5befc43254b58',
    '3.10.11' => '96663f508643c1efec639733118d4a8382c5c895b82ad1362caead17b643260e',
    '3.11.3'  => '708c4e666989b3b00057eaea553a42b23f692c4496337a91d17aced931280dc4',
    '3.11.8'  => '2be5fdc87a96659b75f2acd9f4c4a7709fcfccb7a81cd0bd11e9c0e08380e55c',
    '3.11.9'  => 'ff8b748fb2a0a0e0bdab521f6164ea452fa2adc41db3c0962c325a4ef1f6f485',
    '3.12.3'  => '00a80ccce8738de45ebe73c6084b1ea92ad131ec79cbe5c033a925c761cb5fdc',
    '3.12.8'  => '7f8cf0a21a076d2646b26c5248ae47f1dbc870bc059670915e042f6eb1850ecb',
    '3.12.10' => 'c6218cb107638583bd51f617cd7400e903e3c0c7fbe3f5b3c3d87efeb4738fbf',
    '3.13.1'  => '104d1de9eb6ff7c345c3415a57880dc0b2c51695515f2a87097512e6d77e977d',
    '3.13.2'  => 'baee66e4d1b16a220bf61d64a210676f6d6fef69c65959ffd9828264c7fe8ef5',
    '3.13.11' => 'baf6d05e5e505616b1d48af6009198e64a371d175013c6bed90e691a569b3b9d',
    '3.13.12' => '927a81a2fe9c3c494591498f7fe83cb97c7a3ad9b602e33e73308b332fd03967',
    '3.14.3'  => 'd5cee33688f433285199b01a7cca91b2fb09cc38a25a7c92bc045eb2441d9fff'
);
for my $v ( sort keys %WIN64_VERS ) {
    add_version
        $v => {
        url              => "https://github.com/xmake-mirror/python-windows/releases/download/$v/python-$v.win64.zip",
        sha256           => $WIN64_VERS{$v},
        strip_components => 0
        },
        when => $IS_WIN_X64;
}
#
my %WINARM64_VERS = (
    '3.11.9'  => 'aac50091bc0cf97fa2e5882ec79ab94a42c5345f01e8802b10783ddf4d2ce81e',
    '3.12.10' => 'ca559e226e5bb99ccad687817c191ddf4d972ac3f582f26e88c80f94884ff29f',
    '3.13.2'  => 'f121c4a9a1118d297814155c93e75ef376f3d0bbccbd5cf38598d6e833b0e858',
    '3.13.11' => 'b6b180c932d1495da32ceaa998987729010ebaa8aefdcaadc2ee16367fc09263',
    '3.13.12' => 'ec5553e711a9883b05a82a6330ddb6755c924eda5962e6b0ced5dbeb9d448de6',
    '3.14.3'  => '4be66ea1b51c10f234d3e517219421648cd943764ab18e6372a019be0d4f86d9'
);
for my $v ( sort keys %WINARM64_VERS ) {
    add_version
        $v => {
        url              => "https://github.com/xmake-mirror/python-windows/releases/download/$v/python-$v.winarm64.zip",
        sha256           => $WINARM64_VERS{$v},
        strip_components => 0
        },
        when => $IS_WIN_ARM64;
}
#
add_urls 'https://www.python.org/ftp/python/$(version)/Python-$(version).tgz', when => $IS_UNIX;
add_versions

    # '2.7.18'  => 'da3080e3b488f648a3d7a4560ddee895284c3380b11d6de75edb986526b9a814',
    '3.7.9'   => '39b018bc7d8a165e59aa827d9ae45c45901739b0bbb13721e4f973f3521c166a',
    '3.8.10'  => 'b37ac74d2cbad2590e7cd0dd2b3826c29afe89a734090a87bf8c03c45066cb65',
    '3.9.5'   => 'e0fbd5b6e1ee242524430dee3c91baf4cbbaba4a72dd1674b90fda87b713c7ab',
    '3.9.6'   => 'd0a35182e19e416fc8eae25a3dcd4d02d4997333e4ad1f2eee6010aadc3fe866',
    '3.9.10'  => '1aa9c0702edbae8f6a2c95f70a49da8420aaa76b7889d3419c186bfc8c0e571e',
    '3.9.13'  => '829b0d26072a44689a6b0810f5b4a3933ee2a0b8a4bfc99d7c5893ffd4f97c44',
    '3.10.6'  => '848cb06a5caa85da5c45bd7a9221bb821e33fc2bdcba088c127c58fad44e6343',
    '3.10.11' => 'f3db31b668efa983508bd67b5712898aa4247899a346f2eb745734699ccd3859',
    '3.11.3'  => '1a79f3df32265d9e6625f1a0b31c28eb1594df911403d11f3320ee1da1b3e048',
    '3.11.8'  => 'd3019a613b9e8761d260d9ebe3bd4df63976de30464e5c0189566e1ae3f61889',
    '3.11.9'  => 'e7de3240a8bc2b1e1ba5c81bf943f06861ff494b69fda990ce2722a504c6153d',
    '3.12.3'  => 'a6b9459f45a6ebbbc1af44f5762623fa355a0c87208ed417628b379d762dddb0',
    '3.12.8'  => '5978435c479a376648cb02854df3b892ace9ed7d32b1fead652712bee9d03a45',
    '3.12.10' => '15d9c623abfd2165fe816ea1fb385d6ed8cf3c664661ab357f1782e3036a6dac',
    '3.13.0'  => '12445c7b3db3126c41190bfdc1c8239c39c719404e844babbd015a1bc3fafcd4',
    '3.13.1'  => '1513925a9f255ef0793dbf2f78bb4533c9f184bdd0ad19763fd7f47a400a7c55',
    '3.13.2'  => 'b8d79530e3b7c96a5cb2d40d431ddb512af4a563e863728d8713039aa50203f9',
    '3.13.11' => '03cfedbe06ce21bc44ce09245e091a77f2fee9ec9be5c52069048a181300b202',
    '3.13.12' => '12e7cb170ad2d1a69aee96a1cc7fc8de5b1e97a2bdac51683a3db016ec9a2996',
    '3.14.3'  => 'd7fe130d0501ae047ca318fa92aa642603ab6f217901015a1df6ce650d5470cd',
    when      => $IS_UNIX;
#
add_configs headeronly => { type => 'bool', default => false, description => 'Use header only version.' };
add_configs pgo        => { type => 'bool', default => false, description => 'Enable profile-guided optimizations (--enable-optimizations).' };
#
add_syslinks qw[util pthread], when => { plat => [qw[linux bsd]] };
add_syslinks 'dl',             when => { plat => 'linux' };
#
on_load sub ($ctx) {
    my $ver = $ctx->version;
    if ( $ctx->is_plat('windows') ) {
        $ctx->add_pathenv( PYTHONPATH => 'Lib/site-packages' );
        $ctx->add_pathenv( PATH       => 'bin', 'Scripts' );
        return;
    }
    #
    my $priv = $ctx->option('headeronly') ? true : false;
    my $ossl_spec
        = Xeno::Version::compare( $ver, '3.10' ) >= 0 ?
        ( Xeno::Version::compare( $ver, '3.14.11' ) < 0 ? 'openssl@>=1.1.1a,<4.0' : 'openssl@>=1.1.1a' ) :
        'openssl@<4.0';
    $ossl_spec = "xeno::$ossl_spec" if $ctx->is_plat('openbsd');
    $ctx->add_requires( $ossl_spec,        private => $priv );
    $ctx->add_requires( 'ca-certificates', private => $priv );

    #if ( Xeno::Version::compare( $ver, '3.10' ) >= 0 ) {
    #    $ctx->add_requires( 'openssl@>=1.1.1-a', private => $priv );
    #    $ctx->add_requires( 'ca-certificates',   private => $priv );
    #}
    #else {
    #    $ctx->add_requires( 'openssl',         private => $priv );
    #    $ctx->add_requires( 'ca-certificates', private => $priv );
    #}
    $ctx->add_requires( qw[libffi zlib], private => true ) if $ctx->is_plat(qw[linux bsd]);
    #
    my ( $maj, $min ) = split /\./, $ver;
    my $pyver = "python$maj.$min";
    $ctx->add_pathenv( PYTHONPATH => "lib/$pyver/site-packages" );
    $ctx->add_pathenv( PATH       => 'bin', 'Scripts' );
};
on_install sub ($ctx) {
    my $ver = $ctx->version;
    my ( $maj, $min ) = split /\./, $ver;
    my $stage = $ctx->stage_dir;
    #
    if ( $ctx->is_plat('windows') ) {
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
        copy( $py_exe, File::Spec->catfile( $bin_dir, $maj >= 3 ? 'python3.exe' : 'python2.exe' ) ) or die $!;
        $ctx->run( $py_exe, '-m', 'pip', 'install', '--upgrade', '--force-reinstall', 'pip' );
        $ctx->run( $py_exe, '-m', 'pip', 'install', '--upgrade', 'setuptools' );
        $ctx->run( $py_exe, '-m', 'pip', 'install', 'wheel' );
        return;
    }
    #
    my @configs = (
        '--enable-ipv6',
        '--with-ensurepip',
        ( $ctx->option('pgo') ? ('--enable-optimizations') : () ),
        '--libdir=' . File::Spec->catdir( $stage, 'lib' ),
        '--with-platlibdir=lib',
        '--datadir=' . File::Spec->catdir( $stage, 'share' ),
        '--datarootdir=' . File::Spec->catdir( $stage, 'share' )
    );
    #
    if ( my $ossl = $ctx->dep('openssl') ) {
        my $pfx = $ossl->prefix;
        if ( defined($pfx) && -d File::Spec->catdir( $pfx, 'include' ) ) {
            push @configs, "--with-openssl=$pfx", '--with-openssl-rpath=auto' if $maj >= 3;
        }
    }
    my ( @cppflags, @ldflags );
    push @cppflags, '-fPIC'           if $ctx->is_plat(qw[linux bsd]);
    push @ldflags,  '-Wl,-z,wxneeded' if $ctx->is_plat('openbsd');
    for my $dep_name (qw[zlib libffi openssl]) {
        my $d = $ctx->dep($dep_name) // next;
        next if $d->source eq 'system';
        push @cppflags, map {"-I$_"} $d->include_dirs;
        push @ldflags,  map {"-L$_"} $d->lib_dirs;

        # Ensure the runtime linker on BSD/Linux can find the store dependencies during bootstrap import checks
        push @ldflags, map {"-Wl,-rpath,$_"} $d->lib_dirs unless $ctx->is_apple || $ctx->is_windows;
    }
    push @configs, 'CPPFLAGS=' . join( ' ', @cppflags ) if @cppflags;
    push @configs, 'LDFLAGS=' . join( ' ', @ldflags )   if @ldflags;
    if ( $ctx->is_plat('openbsd') ) {
        push @configs, '--without-mimalloc', 'OPT=-DNDEBUG -g -O2 -Wall';
        $ctx->set_env( 'PYTHONFAULTHANDLER', '1' );
    }
    if ( $ctx->is_plat('cygwin') ) {
        my $cyg_bld = $ctx->build_dir;
        $ctx->prepend_env_path( 'PATH', $cyg_bld, File::Spec->catdir( $cyg_bld, 'build' ), glob( File::Spec->catdir( $cyg_bld, 'build', 'lib.*' ) ) );
        $ctx->set_env( 'PYTHONPATH', join( ':', glob( File::Spec->catdir( $cyg_bld, 'build', 'lib.*' ) ) ) );
        $ctx->replace_in_file(
            'Modules/timemodule.c',
            qr/Py_BUILD_ASSERT\(sizeof\(clk_id\) == sizeof\(\*p\)\);/,
            '/* Py_BUILD_ASSERT(sizeof(clk_id) == sizeof(*p)); */'
        );
    }

    # Prevent check_extension_modules.py from deleting built .so/.dll modules if importing them fails in the build chroot
    my $check_modules_script = File::Spec->catfile( $ctx->src_dir, 'Tools', 'build', 'check_extension_modules.py' );
    if ( -f $check_modules_script ) {
        $ctx->replace_in_file( $check_modules_script, 'os.unlink(modinfo.filename)', 'pass # os.unlink(modinfo.filename)', plain => true );
    }
    if ( $ctx->is_apple ) {
        $ctx->replace_in_file(
            'Lib/ctypes/macholib/dyld.py',
            'DEFAULT_LIBRARY_FALLBACK = [',
            "DEFAULT_LIBRARY_FALLBACK = [ '$stage/lib',",
            plain => true
        );
    }
    if ( $ctx->is_linux ) {
        $ctx->replace_in_file( './configure', '-lssl -lcrypto', '-lssl -lcrypto -ldl', plain => true );
    }
    my $pyver = "python$maj.$min";
    make_path( File::Spec->catdir( $stage, 'lib', $pyver ) ) if Xeno::Version::compare( $ver, '3.12.0' ) >= 0;
    $ctx->set_env( 'PYTHONHOME', '' );
    $ctx->set_env( 'PYTHONPATH', '' );
    require Xeno::Tool::Autotools;
    my $at     = Xeno::Tool::Autotools->new;
    my @cflags = $ctx->is_plat(qw[linux bsd]) ? ('-fPIC') : ();
    $at->configure( $ctx, \@configs, cflags => \@cflags );

    if ( $ctx->is_plat(qw[linux freebsd dragonfly netbsd]) ) {
        $ctx->replace_in_file(
            File::Spec->catfile( $ctx->build_dir, 'Makefile' ),
            'LINKFORSHARED=',
            'LINKFORSHARED=-Wl,-z,origin -Wl,-rpath,$$ORIGIN/../lib ',
            plain => true
        );
    }
    $at->build( $ctx, cflags => \@cflags );
    $at->install( $ctx, cflags => \@cflags );
    my $bin_dir = File::Spec->catdir( $stage, 'bin' );
    my $py      = File::Spec->catfile( $bin_dir, 'python' );
    if ( $maj >= 3 && -f File::Spec->catfile( $bin_dir, 'python3' ) ) {
        copy( File::Spec->catfile( $bin_dir, 'python3' ),        $py ) or die $!;
        copy( File::Spec->catfile( $bin_dir, 'python3-config' ), File::Spec->catfile( $bin_dir, 'python-config' ) )
            if -f File::Spec->catfile( $bin_dir, 'python3-config' );
        chmod 0755, $py;
    }
    my $inc_sub = ( $maj == 3 && $min <= 8 ) ? "${pyver}m" : $pyver;
    $ctx->add_include_dirs( File::Spec->catdir( $stage, 'include', $inc_sub ) );
    $ctx->add_libs($pyver) unless $ctx->option('headeronly');
    my $sp = File::Spec->catdir( $stage, 'lib', $pyver, 'site-packages' );
    $ctx->set_env( 'PYTHONHOME', '' );
    $ctx->set_env( 'PYTHONPATH', $sp );
    $ctx->prepend_env_path( 'PATH',            $bin_dir );
    $ctx->prepend_env_path( 'LD_LIBRARY_PATH', File::Spec->catdir( $stage, 'lib' ) ) unless $ctx->is_apple;
    $ctx->run_in( $stage, $py, '-m', 'pip', 'install', '--upgrade', '--force-reinstall', 'pip' );
    $ctx->run_in( $stage, $py, '-m', 'pip', 'install', '--upgrade', 'setuptools' );
    $ctx->run_in( $stage, $py, '-m', 'pip', 'install', 'wheel' );
};
on_test sub ($ctx) {
    $ctx->run_in( $ctx->stage_dir, 'python', '--version' );
    $ctx->run_in( $ctx->stage_dir, 'python', '-c', 'import pip, setuptools, wheel' );
    if ( $ctx->kind ne 'binary' && !$ctx->option('headeronly') ) {
        $ctx->has_cfuncs( 'PyModule_New', includes => 'Python.h' ) or die "PyModule_New link test failed\n";
    }
};
