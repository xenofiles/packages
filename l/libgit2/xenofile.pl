use xenofile;
use File::Find ();
use File::Glob qw[bsd_glob];
use File::Spec ();
#
name 'libgit2';
homepage 'https://libgit2.org/';
description 'A cross-platform, linkable library implementation of Git that you can use in your application.';
license 'GPL-2.0-only';
#
add_urls 'https://github.com/libgit2/libgit2/archive/refs/tags/$(version).tar.gz', 'https://github.com/libgit2/libgit2.git';
#
add_versions
    'v1.9.7' => '1a4fbe7589e814777ae76b64734ad80f4ecad22cd33a22682a2aaea4ae5375e7',
    'v1.9.6' => 'a88a42a4ea9bdab7aa8686eead3bf7d9c6dd74529caca16ab22eaa92433d31d9',
    'v1.9.4' => '824b73bd13647800fe4b566a1008ae77fea0e3e3424edab632fcfd8c0b14ba8b',
    'v1.9.3' => 'd532172d7ab24d2a25944e2434212d63ee85f3650e97b5f7579e7f201a78ad64',
    'v1.9.2' => '6f097c82fc06ece4f40539fb17e9d41baf1a5a2fc26b1b8562d21b89bc355fe6',
    'v1.9.1' => '14cab3014b2b7ad75970ff4548e83615f74d719afe00aa479b4a889c1e13fc00',
    'v1.9.0' => '75b27d4d6df44bd34e2f70663cfd998f5ec41e680e1e593238bbe517a84c7ed2',
    'v1.8.4' => '49d0fc50ab931816f6bfc1ac68f8d74b760450eebdb5374e803ee36550f26774',
    'v1.8.2' => '184699f0d9773f96eeeb5cb245ba2304400f5b74671f313240410f594c566a28',
    'v1.8.1' => '8c1eaf0cf07cba0e9021920bfba9502140220786ed5d8a8ec6c7ad9174522f8e',
    'v1.8.0' => '9e1d6a880d59026b675456fbb1593c724c68d73c34c0d214d6eb848e9bbd8ae4',
    'v1.7.1' => '17d2b292f21be3892b704dddff29327b3564f96099a1c53b00edc23160c71327',
    'v1.3.0' => '192eeff84596ff09efb6b01835a066f2df7cd7985e0991c79595688e6b36444e';
#
add_configs ssh   => { type => 'bool', default => false, description => 'Enable SSH support' };
add_configs tools => { type => 'bool', default => false, description => 'Build tools' };
add_configs https => {
    type        => 'enum',
    values      => [qw(winhttp openssl3 mbedtls)],
    default     => sub ($ctx) { ( $ctx->is_windows || $ctx->is_mingw ) ? 'winhttp' : 'openssl3' },
    description => 'Select crypto backend.'
};
#
add_syslinks qw[pthread dl],                                          when => { plat => [qw(linux bsd)] };
add_syslinks qw[ole32 rpcrt4 winhttp ws2_32 user32 crypt32 advapi32], when => { plat => [qw(windows mingw)] };
add_frameworks qw[CoreFoundation Security], when => { plat => [qw(macosx iphoneos)] };
add_syslinks qw[iconv z], when => { plat => [qw(macosx iphoneos)] };
#
add_tool_deps 'cmake';
add_tool_deps 'pkgconf', when => sub ($ctx) { $ctx->is_subhost('windows') };
#
add_deps qw[pcre2 llhttp];
add_deps 'zlib', when => sub ($ctx) { !$ctx->is_plat(qw[macosx iphoneos]) };
#
on_check sub ($ctx) {
    my $vsr = lc( $ctx->option('vs_runtime') // $ctx->option('runtimes') // '' );
    if ( $ctx->is_windows && $ctx->is_arch('x86') && ( $vsr eq 'md' || $vsr eq 'mdd' ) && $ctx->is_shared ) {
        die "libgit2 does not support x86 + MD/MDd + shared on Windows\n";
    }
};
on_load sub ($ctx) {
    my $https = $ctx->option('https');
    $ctx->add_requires($https) if $https ne 'winhttp';
    #
    if ( $ctx->option('ssh') ) {
        my $backend = $https eq 'winhttp' ? 'wincng' : $https;
        $ctx->add_requires( 'libssh2', opts => { backend => $backend } );
    }
};
on_install sub ($ctx) {
    if ( $ctx->is_android ) {
        my $src_sub = File::Spec->catdir( $ctx->src_dir, 'src' );
        File::Find::find(
            {   no_chdir => 1,
                wanted   => sub {
                    return unless -f $_ && $_ =~ m{[\\/]CMakeLists\.txt\z};
                    $ctx->replace_in_file( $_, 'C_STANDARD 90', 'C_STANDARD 99', plain => true );
                }
            },
            $src_sub
        ) if -d $src_sub;
    }
    elsif ( $ctx->is_msvc ) {
        $ctx->replace_in_file( 'cmake/DefaultCFlags.cmake', $_,    '', plain => true ) for ( '/D_DEBUG', '/MTd', '/MT', '/MDd', '/MD' );
        $ctx->replace_in_file( 'CMakeLists.txt',            '/GL', '', plain => true );
        if ( $ctx->version eq 'v1.7.1' || $ctx->version eq '1.7.1' ) {
            $ctx->replace_in_file( 'cmake/DefaultCFlags.cmake', '/GL', '', plain => true );
        }
    }
    my $https = $ctx->option('https');
    if ( $https ne 'winhttp' ) {
        if ( $ctx->is_plat(qw[windows mingw msys]) ) {
            $ctx->replace_in_file( 'cmake/SelectHTTPSBackend.cmake', 'elseif(WIN32)', 'elseif(0)', plain => true );
        }
        if ( $https eq 'mbedtls' ) {
            my @links = ( '${MBEDTLS_LIBRARY}', '${MBEDX509_LIBRARY}', '${MBEDCRYPTO_LIBRARY}' );
            push @links, qw[ws2_32 advapi32 bcrypt] if $ctx->is_plat(qw[windows mingw msys]);
            $ctx->replace_in_file(
                'cmake/FindmbedTLS.cmake',
                '"-L${MBEDTLS_LIBRARY_DIR} -l${MBEDTLS_LIBRARY_FILE} -l${MBEDX509_LIBRARY_FILE} -l${MBEDCRYPTO_LIBRARY_FILE}"',
                join( ' ', @links ),
                plain => true
            );
        }
    }
    my @configs = (
        '-DBUILD_TESTS=OFF', '-DBUILD_CLAR=OFF', '-DBUILD_EXAMPLES=OFF', '-DBUILD_FUZZERS=OFF', '-DREGEX_BACKEND=pcre2', '-DUSE_HTTP_PARSER=llhttp',
        '-DUSE_GSSAPI=OFF',
        '-DUSE_SSH=' .   ( $ctx->option('ssh')   ? 'ON' : 'OFF' ),
        '-DBUILD_CLI=' . ( $ctx->option('tools') ? 'ON' : 'OFF' )
    );
    #
    my %opt;
    if ( $ctx->is_linux && $https eq 'openssl3' ) {
        $opt{cxflags} = ['-DOPENSSL_API_COMPAT=0x10100000L'];
    }
    if ( $ctx->is_wasm ) {
        $opt{cxflags} = ['-Wno-incompatible-pointer-types'];
    }
    if ( $ctx->is_mingw ) {
        if ( my $dlltool = $ctx->find_tool('dlltool') // $ctx->find_tool( $ctx->abi->gnu_triple . '-dlltool' ) ) {
            push @configs, "-DDLLTOOL=$dlltool";
        }
    }
    #
    $ctx->cmake_install( \@configs, %opt );
};
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'git_repository_init', includes => 'git2.h' ) or die "git_repository_init link test failed\n";
};
