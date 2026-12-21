use xenofile;
use File::Copy qw[copy];
use File::Glob qw[bsd_glob];
use File::Spec ();
#
name 'zlib';
homepage 'http://www.zlib.net';
description 'A Massively Spiffy Yet Delicately Unobtrusive Compression Library';
license 'zlib';
#
add_urls 'https://github.com/madler/zlib/archive/refs/tags/$(version).tar.gz', 'https://github.com/madler/zlib.git';
#
add_versions
    'v1.4'    => '4331355048e286908260fdbeaa0b8cf75ceaf2907c75855a093a6487c7032aaa',
    'v1.3.2'  => 'b99a0b86c0ba9360ec7e78c4f1e43b1cbdf1e6936c8fa0f6835c0cd694a495a1',
    'v1.2.10' => '42cd7b2bdaf1c4570e0877e61f2fdc0bce8019492431d054d3d86925e5058dc5',
    'v1.2.11' => '629380c90a77b964d896ed37163f5c3a34f6e6d897311f1df2a7016355c45eff',
    'v1.2.12' => 'd8688496ea40fb61787500e863cc63c9afcbc524468cedeb478068924eb54932',
    'v1.2.13' => '1525952a0a567581792613a9723333d7f8cc20b87a81f920fb8bc7e3f2251428',
    'v1.3'    => 'b5b06d60ce49c8ba700e0ba517fa07de80b5d4628a037f4be8ad16955be7a7c0',
    'v1.3.1'  => '17e88863f3600672ab49182f217281b6fc4d3c762bde361935e436a95214d05c';
#
add_patches 'v1.2.10', 'patches/v1.2.10/fix-macosx-fdopen.patch', sha256 => '382a129e1e604c0da6121e993cd2e7e70069fb287dcdf85a9aa9ff5bd7cb7872';
add_patches 'v1.2.11', 'patches/v1.2.10/fix-macosx-fdopen.patch', sha256 => '382a129e1e604c0da6121e993cd2e7e70069fb287dcdf85a9aa9ff5bd7cb7872';
add_patches 'v1.2.12', 'patches/v1.2.12/fix-macosx-fdopen.patch', sha256 => '9ccc43fbd2946fabb688ed687506710ed42bf6039d1034060183f8c5cb65a7ff';
add_patches 'v1.2.13', 'patches/v1.2.13/fix-macosx-fdopen.patch', sha256 => '4ed4e669e853b9490ec39df35739ba4bbf08dcb245c8f5e26659e736c3007685';
#
add_configs zutil => { type => 'bool', default => false, description => 'Export zutil.h api' };
#
add_extsources 'pacman::zlib', when => { plat => 'mingw', subhost => 'msys' };
add_extsources 'pacman::zlib', 'apt::zlib1g-dev', when => { plat => 'linux' };
add_extsources 'brew::zlib',   when => { plat => 'macosx' };
#
add_tool_deps 'cmake';
#
on_fetch sub ( $ctx, $opt ) {
    return undef if $ctx->is_plat(qw[windows mingw]);
    require Xeno::Probe;
    my $probe = Xeno::Probe->new( target_abi => $ctx->abi, host_abi => $ctx->host_abi );
    my $r     = $probe->probe_system( 'zlib', includes => 'zlib.h', links => 'z' ) // return undef;
    return {
        include_dirs => [ $r->include_dirs ],
        lib_dirs     => [ $r->lib_dirs ],
        libs         => [ $r->libs ],
        shared_libs  => [ $r->shared_libs ],
        static_libs  => [ $r->static_libs ]
    };
};
on_install sub ($ctx) {
    my @cfg = ('-DCMAKE_POLICY_VERSION_MINIMUM=3.5');
    push @cfg, '-DZLIB_BUILD_EXAMPLES=OFF';
    $ctx->cmake_install( \@cfg );

    # zlib's CMakeLists installs both shared & static targets; keep the requested linkage clean
    my $lib_dir = File::Spec->catdir( $ctx->stage_dir, 'lib' );
    my $bin_dir = File::Spec->catdir( $ctx->stage_dir, 'bin' );
    if ( $ctx->is_static ) {
        unlink $_ for bsd_glob( File::Spec->catfile( $bin_dir, '*.dll' ) );
        unlink $_ for bsd_glob( File::Spec->catfile( $lib_dir, '*.dll.a' ) );
        unlink $_ for bsd_glob( File::Spec->catfile( $lib_dir, '*.so*' ) );
        unlink $_ for bsd_glob( File::Spec->catfile( $lib_dir, '*.dylib' ) );
        unlink $_ for bsd_glob( File::Spec->catfile( $lib_dir, 'zlib.lib' ) );
        unlink $_ for bsd_glob( File::Spec->catfile( $lib_dir, 'zdll.lib' ) );
    }
    else {
        unlink $_ for bsd_glob( File::Spec->catfile( $lib_dir, 'libz.a' ) );
        unlink $_ for bsd_glob( File::Spec->catfile( $lib_dir, 'libzlibstatic.a' ) );
        unlink $_ for bsd_glob( File::Spec->catfile( $lib_dir, 'zlibstatic.lib' ) );
    }
    if ( $ctx->is_shared && $ctx->is_windows ) {
        $ctx->add_defines('ZLIB_DLL');
    }
    if ( $ctx->option('zutil') ) {
        copy( File::Spec->catfile( $ctx->src_dir, 'zutil.h' ), File::Spec->catfile( $ctx->stage_dir, 'include', 'zutil.h' ) ) or
            die "Failed to copy zutil.h: $!\n";
    }
};
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'inflate', includes => 'zlib.h' ) or die "inflate link test failed (missing in zlib.h)\n";
};
