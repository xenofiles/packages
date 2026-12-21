use xenofile;
use File::Basename qw[dirname];
use File::Glob     qw[bsd_glob];
use File::Path     qw[make_path];
use File::Spec;
#
name 'openssl3';
homepage 'https://www.openssl.org/';
description 'A robust, commercial-grade, and full-featured toolkit for TLS and SSL.';
license 'Apache-2.0';
#
add_urls 'https://github.com/openssl/openssl/archive/refs/tags/openssl-$(version).zip';
#
add_versions
    '3.6.5'  => 'e9773ec47f3bcfa4c3ab0a333d777bcb880f7ce9b5b488c954222dfd26dd9659',
    '3.6.3'  => 'e24124cb19d26f2045f53d3ee94871288136242931d001c71646c2403cfedee3',
    '3.6.2'  => '599a1053292f6aec83da0f98ecd48c587fdb3184f6d18a25ecc9a9ffbc024bb4',
    '3.6.1'  => 'b5fb172237ed3b1b47a9f7f15d3a40f9e9563f59f544b7078780ee27279a3c0f',
    '3.6.0'  => '273d989d1157f0bd494054e1b799b6bdba39d4acaff6dfcb8db02656f1b454dd',
    '3.5.7'  => 'aefd8a46c45e05858cc32c97ee5c8e6966254b7fd972051aa582e0a4bbe3b5c1',
    '3.5.6'  => '6a21a7ee475ff4fd25dc020045d3c9eb14729056ee207885e4cfa959bf449e27',
    '3.5.5'  => '00d0b9dbe230bf7adac34e6da4557ca8874bf1411547f7e13d86bdb4342c04f8',
    '3.5.4'  => '6e6ca87952a3908282bae88c6e6a5d38bc6fc25d5570218866e5f2d206c03be1',
    '3.5.1'  => '9a1472b5e2a019f69da7527f381b873e3287348f3ad91783f83fff4e091ea4a8',
    '3.4.6'  => '508db124a24203a6ba755aa95f68b206145e3aa6846f9c44e6f2ee1faca66be6',
    '3.4.5'  => 'be09c6aa135d39620bce7a89f11630e31699a65d2939226b644600b736eb4a63',
    '3.4.4'  => 'df15282cfd91ff525bebe91783e7a1912cdd6303627a6ca7caf50ce449bc85bb',
    '3.4.2'  => 'd313ac2ee07ad0d9c6e9203c6a485b3ecacac61c18fe450fe3c1d4db540ad71',
    '3.3.7'  => '9daf79eef0b94d3dd3cb49968ec777c42151ef9ce067632af5d820369fb3b176',
    '3.3.6'  => '9b604f79c0e7311ac97904d603d13c84425c35bfd83d73f9037c9cbf99bb262b',
    '3.3.4'  => '88c892a670df8924889f3bfd2f2dde822e1573a23dc4176556cb5170b40693ea',
    '3.3.2'  => '4cda357946f9dd5541b565dba35348d614288e88aeb499045018970c789c9d61',
    '3.3.1'  => '307284f39bfb7061229c57e263e707655aa80aa9950bf6def28ed63fec91a726',
    '3.2.6'  => '8d65844c317bf9c95420bc625d54cff40a82b5a7b0d0b15abb8a74ab299431a9',
    '3.2.5'  => '08a3fe150bd69a83ac64e222bdccf0698c493a94e161e4d080c82d1f308dc4e1',
    '3.1.8'  => 'bbd5cbd8cc8ea852d31c001a9b767eadef0548b098e132b580a1f0c80d1778b7',
    '3.0.21' => 'df3842f650bab371489eb67d8b04fdf4ef659573ec03c069326af034a82105a5',
    '3.0.20' => '5cc5b6e497cfa75ef61e8c4783212c3c374a47a144844c1c70fb0634127008aa',
    '3.0.19' => '82ff998847ee1346fefa7b6aa9402fbd0c81e971ad88793e44b21a39f2be1790',
    '3.0.17' => '1129500758754ce4ff7eba7e46403dd56d5aa0a4e517a8fff7dac6fe120d0461',
    '3.0.14' => '9590b9ae18c4de183be74dfc9da5be1f1e8f85dd631a78bc74c0ebc3d7e27a93',
    '3.0.7'  => 'fcb37203c6bf7376cfd3aeb0be057937b7611e998b6c0d664abde928c8af3eb7',
    '3.0.6'  => '9b45be41df0d6e9cf9e340a64525177662f22808ac69aee6bfb29c511284dae4',
    '3.0.5'  => '4313c91fb0412e6a600493eb7c59bd555c4ff2ea7caa247a98c8456ad6f9fc74',
    '3.0.4'  => '5b690a5c00e639f3817e2ee15c23c36874a1f91fa8c3a83bda3276d3d6345b76',
    '3.0.3'  => '9bc56fd035f980cf74605264b04d84497df657c4f7ca68bfa77512e745f6c1a6',
    '3.0.2'  => 'ce3cbb41411731852e52bf96c06f097405c81ebf60ba81e0b9ca05d41dc92681',
    '3.0.1'  => '53d8121af1c33c62a05a5370e9ba40fcc237717b79a7d99009b0c00c79bd7d78',
    '3.0.0'  => '1bdb33f131af75330de94475563c62d6908ac1c18586f7f4aa209b96b0bfc2f9';
#
add_patches '3.3.2', 'patches/3.3.2/command-line-length.patch', sha256 => 'e969153046f22d6abbdedce19191361f20edf3814b3ee47fb79a306967e03d81';
add_patches '3.6.0', 'patches/3.6.0/c20d4704e9e99a89d29f5ee848f9498694388905.patch',
    sha256 => '5d2523a6e0cc938c5d5acab849899da4b6a333b51151eaac5bd3b52741536bbc';
add_patches '3.5.5',           'patches/3.6.1/pr29826.patch',           sha256 => '395cade297b377130df1c8fe17cae94ff2b3d82ea1dc7fbac8acfeb597fa8b8b';
add_patches '3.6.1',           'patches/3.6.1/pr29826.patch',           sha256 => '395cade297b377130df1c8fe17cae94ff2b3d82ea1dc7fbac8acfeb597fa8b8b';
add_patches '>=3.5.1 <=3.5.7', 'patches/3.5.1/cpuid-setup-macos.patch', sha256 => '4334b33183c46a9fcc46af6548cd7d13a9772044d1d83bae8b91c77904e74c87';
add_patches '>=3.6.2 <=3.6.5', 'patches/3.5.1/cpuid-setup-macos.patch', sha256 => '4334b33183c46a9fcc46af6548cd7d13a9772044d1d83bae8b91c77904e74c87';
#
add_configs md2               => { type => 'bool', default => false, description => 'Enable MD2 on OpenSSL 3' };
add_configs 'multi-threading' => { type => 'bool', default => true,  description => 'Enable multi-threading support.' };
add_configs jom               => { type => 'bool', default => true,  description => 'Try using jom to compile in parallel on Windows.' };
#
add_extsources 'apt::libssl-dev', when => { plat => 'linux' };
add_syslinks qw[ws2_32 user32 crypt32 advapi32], when => { plat => [qw(windows mingw msys)] };
add_syslinks 'dl', when => sub ($ctx) { $ctx->is_linux || $ctx->is_bsd || $ctx->is_cross };
#
on_fetch sub ( $ctx, $opt ) {
    return undef unless $ctx->is_plat(qw[windows mingw msys]) && $ctx->host_abi->is_windows;
    my $bits  = $ctx->is_arch('x86') ? '32' : '64';
    my $pf    = $ENV{ProgramFiles} // 'C:/Program Files';
    my @roots = ( "$pf/OpenSSL", "$pf/OpenSSL-Win$bits", 'C:/OpenSSL', "C:/OpenSSL-Win$bits" );
    my ( @links, @linkdirs, $incdir, $bindir, $ver );
    my $sfx = $ctx->is_shared ? '' : '_static';
    for my $root (@roots) {
        next unless -d $root;
        for my $name ( "libssl$sfx", "libcrypto$sfx", 'libssl', 'libcrypto' ) {
            for my $sub ( 'lib', 'lib/VC', "lib/VC/x64/MD", "lib/VC/x64/MT" ) {
                my $cand = File::Spec->catfile( $root, $sub, "$name.lib" );
                if ( -f $cand && @links < 2 ) {
                    push @links,    $name;
                    push @linkdirs, File::Spec->catdir( $root, $sub );
                }
            }
        }
        my $ih = File::Spec->catfile( $root, 'include', 'openssl', 'ssl.h' );
        $incdir //= File::Spec->catdir( $root, 'include' ) if -f $ih;
        my $exe = File::Spec->catfile( $root, 'bin', 'openssl.exe' );
        if ( -f $exe ) {
            $bindir //= File::Spec->catdir( $root, 'bin' );
            my ( $out, $rc ) = Xeno::Util::capture_cmd( $exe, 'version' );
            $ver = $1 if $rc == 0 && $out =~ /(\d+\.\d+\.\d+[A-Za-z0-9-]*)/;
        }
        last if @links == 2;
    }
    return undef unless @links == 2;
    return {
        version      => $ver,
        include_dirs => [ $incdir ? ($incdir) : () ],
        lib_dirs     => [ Xeno::Util::dedup_first(@linkdirs) ],
        bin_dirs     => [ $bindir ? ($bindir) : () ],
        libs         => \@links
    };
};
on_load sub ($ctx) {
    $ctx->config_set( shared => false ) if $ctx->is_wasm;
    if ( $ctx->is_windows ) {
        $ctx->add_requires_tool('nasm');
        $ctx->add_links(qw[libssl libcrypto]);
    }
    else {
        $ctx->add_links(qw[ssl crypto]);
    }
    if ( ( $ctx->is_linux || $ctx->is_bsd || $ctx->is_cross ) && $ctx->option('multi-threading') ) {
        $ctx->add_syslinks('pthread');
    }
};
on_install sub ($ctx) {
    require Xeno::Tool::Make;
    my $stage = $ctx->stage_dir =~ s{\\}{/}gr;
    my $mk    = Xeno::Tool::Make->new;
    #
    if ( $ctx->is_msvc ) {
        my $msvc_ctx = $ctx->_with_msvc_env();
        my $target  = $ctx->is_arch('x86') ? 'VC-WIN32' : $ctx->is_arch('a64') ? 'VC-WIN64-ARM' : $ctx->is_arch('a32') ? 'VC-WIN32-ARM' : 'VC-WIN64A';
        my @configs = (
            'Configure',       'no-tests', $target, ( $ctx->is_shared ? 'shared' : 'no-shared' ),
            "--prefix=$stage", "--openssldir=$stage",
            ( $ctx->option('md2')             ? ('enable-md2') : () ),
            ( $ctx->option('multi-threading') ? 'threads'      : 'no-threads' )
        );
        #
        my $jom = $ctx->option('jom') ? $ctx->find_tool('jom') : undef;
        push @configs, 'no-makedepend' if defined $jom;
        #
        if ( $ctx->is_arch('a64') ) {
            $ctx->replace_in_file( 'Configurations/10-main.conf', '/Gs0 /GF /Gy', '/Gs4096 /GF /Gy', plain => true );
        }
        if ( $ctx->is_debug ) {
            push @configs, '/FS';
        }
        else {
            $ctx->replace_in_file( 'Configurations/10-main.conf',         '/debug', '', plain => true );
            $ctx->replace_in_file( 'Configurations/10-main.conf',         '/Zi',    '', plain => true );
            $ctx->replace_in_file( 'Configurations/50-masm.conf',         '/Zi',    '', plain => true );
            $ctx->replace_in_file( 'Configurations/50-win-clang-cl.conf', '/Zi',    '', plain => true )
                if Xeno::Version::compare( $ctx->version, '3.1' ) >= 0;
            $ctx->replace_in_file( 'util/copy.pl', 'if (-d $dest)', "if (! -e \$_) { next; }\n\tif (-d \$dest)", plain => true );
        }
        #
        $msvc_ctx->run_src( $^X, @configs );
        if ( defined $jom ) {
            $msvc_ctx->run_src( $jom, '-j' . $ctx->jobs );
            $msvc_ctx->run_src( $jom, 'install_sw' );
        }
        else {
            $mk->build($msvc_ctx);
            $mk->make( $msvc_ctx, ['install_sw'] );
        }
        return;
    }
    #
    if ( $ctx->is_mingw || $ctx->is_plat('msys') ) {
        my $target  = $ctx->is_arch('x86') ? 'mingw' : 'mingw64';
        my @configs = (
            'Configure',       '--libdir=lib', 'no-tests', $target, ( $ctx->is_shared ? 'shared' : 'no-shared' ),
            "--prefix=$stage", "--openssldir=$stage",
            ( $ctx->option('md2')             ? ('enable-md2') : () ),
            ( $ctx->option('multi-threading') ? 'threads'      : 'no-threads' )
        );
        my $cflags = ( $ctx->is_debug ? '-O0 -g' : '-O3' ) . ( $ctx->cflags ? ' ' . join( ' ', $ctx->cflags ) : '' );
        $ctx->set_env( 'CFLAGS', $cflags );
        make_path( File::Spec->catdir( $ctx->src_dir, 'fuzz' ) ) if $ctx->is_shared;
        $ctx->run_src( $^X, @configs );
        $mk->build($ctx);
        $mk->make( $ctx, ['install_sw'] );
        return;
    }
    #
    if ( $ctx->is_bsd ) {
        my $cflags = ( $ctx->is_debug ? '-O0 -g' : '-O3' ) . ( $ctx->cflags ? ' ' . join( ' ', $ctx->cflags ) : '' );
        $ctx->set_env( 'CFLAGS', $cflags );
        my @configs = (
            "--openssldir=$stage", '--libdir=lib', "--prefix=$stage",
            ( $ctx->is_shared                 ? 'shared'       : 'no-shared' ),
            ( $ctx->is_debug                  ? ('--debug')    : () ),
            ( $ctx->option('md2')             ? ('enable-md2') : () ),
            ( $ctx->option('multi-threading') ? 'threads'      : 'no-threads' )
        );
        my $sh = $ctx->find_tool('sh') // '/bin/sh';
        $ctx->run_src( $sh, './config', @configs );
        $mk->build( $ctx, { CFLAGS => $cflags } );
        $mk->make( $ctx, ['install_sw'] );
        if ( $ctx->is_shared ) {
            unlink $_ for bsd_glob( File::Spec->catfile( $ctx->stage_dir, 'lib', '*.a' ) );
        }
        return;
    }

    # macOS, Linux, cross, Android, iOS, Wasm
    my $target_arch
        = $ctx->is_arch('x64') ? 'x86_64' :
        $ctx->is_arch('x86')   ? 'x86' :
        $ctx->is_arch('a64')   ? 'aarch64' :
        $ctx->is_arch('a32')   ? 'armv4' :
        'generic32';
    my $target_plat = 'linux';
    if ( $ctx->is_plat('macosx') ) {
        $target_plat = 'darwin64';
        $target_arch = $ctx->is_arch('a64') ? 'arm64-cc' : 'x86_64-cc';
    }
    elsif ( $ctx->is_plat('iphoneos') ) {
        $target_plat = $ctx->is_arch( 'a64', 'x64' ) ? 'ios64' : 'ios';
        $target_arch = 'cross';
    }
    my $target = "$target_plat-$target_arch";
    #
    my @configs = (
        $target, ( $ctx->is_shared ? 'shared' : 'no-shared' ),
        'no-tests', '--libdir=lib', "--openssldir=$stage", "--prefix=$stage",
        ( $ctx->option('md2')             ? ('enable-md2')  : () ),
        ( $ctx->option('multi-threading') ? 'threads'       : 'no-threads' ),
        ( $ctx->is_wasm                   ? ('no-afalgeng') : () )
    );
    #
    my $cflags = ( $ctx->is_debug ? '-O0 -g' : '-O3' ) . ( $ctx->cflags ? ' ' . join( ' ', $ctx->cflags ) : '' );
    $ctx->set_env( 'CFLAGS', $cflags );
    $ctx->run_src( $^X, './Configure', @configs );
    $ctx->replace_in_file( 'Makefile', 'bat.exe', 'bat', plain => true ) if $ctx->host_abi->is_windows && $ctx->is_wasm;
    #
    $mk->build( $ctx, { CFLAGS => $cflags } );
    $mk->make( $ctx, ['install_sw'] );
    if ( $ctx->is_shared ) {
        unlink $_ for bsd_glob( File::Spec->catfile( $ctx->stage_dir, 'lib', '*.a' ) );
    }
};
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'SSL_new', includes => 'openssl/ssl.h' ) or die "SSL_new link test failed\n";
};
