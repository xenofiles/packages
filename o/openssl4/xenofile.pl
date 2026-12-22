use xenofile;
use File::Glob qw[bsd_glob];
use File::Spec ();
#
name 'openssl4';
homepage 'https://www.openssl.org/';
description 'A robust, commercial-grade, and full-featured toolkit for TLS and SSL.';
license 'Apache-2.0';
#
add_urls 'https://github.com/openssl/openssl/archive/refs/tags/openssl-$(version).zip';
add_version '4.0.3' => 'e24c35ad40ce1affe615c3c41f0e1e3054435f554578579f7f5a9fe1cb166685';
#
add_configs md2               => { type => 'bool', default => false, description => 'Enable MD2 support.' };
add_configs 'multi-threading' => { type => 'bool', default => true,  description => 'Enable multi-threading support.' };
add_configs fips =>
    { type => 'bool', default => sub ($ctx) { !$ctx->is_wasm }, description => 'Build the FIPS provider (not a FIPS certification).' };
add_configs openssldir       => { type => 'string', default => undef, description => 'OpenSSL configuration directory (defaults to <prefix>/ssl).' };
add_configs target           => { type => 'string', default => undef, description => 'Override the built-in OpenSSL Configure target.' };
add_configs extra_build_opts => { type => 'string', default => undef, description => 'Additional comma-separated OpenSSL Configure options.' };
add_configs jom              => { type => 'bool',   default => true, description => 'Try using jom to compile in parallel on Windows.' };
#
add_syslinks qw[ws2_32 user32 crypt32 advapi32 bcrypt], when => { plat => [qw(windows mingw msys)] };
add_syslinks 'dl',                                      when => sub ($ctx) { $ctx->is_linux || $ctx->is_bsd || $ctx->is_cross };
add_syslinks 'rt',                                      when => { plat => 'linux' };
#
on_load sub ($ctx) {
    $ctx->config_set( shared => false ) if $ctx->is_wasm;
    if ( $ctx->is_windows ) {
        $ctx->add_requires_tool('nasm') if $ctx->is_arch( 'x86', 'x64' );
        $ctx->add_links(qw[libssl libcrypto]);
    }
    else {
        $ctx->add_links(qw[ssl crypto]);
    }
    if ( ( $ctx->is_linux || $ctx->is_bsd || $ctx->is_cross ) && $ctx->option('multi-threading') ) {
        $ctx->add_syslinks('pthread');
    }
    $ctx->add_env( PATH            => 'bin' );
    $ctx->add_env( OPENSSL_MODULES => 'lib/ossl-modules' );
};
#
my sub _openssl4_configs ($ctx) {
    my $stage      = $ctx->stage_dir                                =~ s{\\}{/}gr;
    my $openssldir = ( $ctx->option('openssldir') // "$stage/ssl" ) =~ s{\\}{/}gr;
    my @cfg        = (
        ( $ctx->is_shared      ? 'shared'      : 'no-shared' ), ( $ctx->is_debug                  ? '--debug' : '--release' ),
        ( $ctx->option('fips') ? 'enable-fips' : 'no-fips' ),   ( $ctx->option('multi-threading') ? 'threads' : 'no-threads' ),
        "--prefix=$stage", "--openssldir=$openssldir",
        '--libdir=lib',    'no-docs',
        'no-tests',        'no-unit-test'
    );
    push @cfg, 'enable-md2' if $ctx->option('md2');
    #
    if ( $ctx->is_windows ) {
        my $vsr = lc( $ctx->option('vs_runtime') // $ctx->option('runtimes') // '' );
        push @cfg, 'enable-static-vcruntime' if $vsr eq 'mt' || $vsr eq 'mtd';
    }
    elsif ( !$ctx->is_mingw && !$ctx->is_plat('msys') ) {
        my $pic = $ctx->option('pic');
        push @cfg, ( $ctx->is_shared || !defined($pic) || $pic ) ? '-fPIC' : 'no-pic';
    }
    #
    my $extra = $ctx->option('extra_build_opts');
    if ( defined($extra) && $extra ne '' ) {
        for my $tok ( split /,/, $extra ) {
            $tok = trim($tok);
            push @cfg, $tok if $tok ne '';
        }
    }
    return @cfg;
}
on_install sub ($ctx) {
    require Xeno::Tool::Make;
    my $mk = Xeno::Tool::Make->new;
    #
    if ( $ctx->is_android && -f File::Spec->catfile( $ctx->src_dir, 'Configurations', '15-android.conf' ) ) {
        $ctx->replace_in_file(
            'Configurations/15-android.conf',
            '$ndk = canonpath($ndk);',
            "\$ndk = canonpath(\$ndk);\n            \$ndk =~ s|\\\\|/|g;",
            plain => true
        );
        $ctx->replace_in_file(
            'Configurations/15-android.conf',
            'if (which("clang") =~ m|^$ndk/.*/prebuilt/([^/]+)/|) {',
            "my \$which_clang = which(\"clang\") // \"\";\n            \$which_clang =~ s|\\\\|/|g;\n            if (\$which_clang =~ m|/toolchains/llvm/prebuilt/([^/]+)/|) {",
            plain => true
        );
        $ctx->replace_in_file(
            'Configurations/15-android.conf',
            'if (which("llvm-ar") =~ m|^$ndk/.*/prebuilt/([^/]+)/|) {',
            "my \$which_ar = which(\"llvm-ar\") // \"\";\n            \$which_ar =~ s|\\\\|/|g;\n            if (\$which_ar =~ m|/toolchains/llvm/prebuilt/([^/]+)/| || \$which_clang =~ m|/toolchains/llvm/prebuilt/([^/]+)/|) {",
            plain => true
        );
    }
    #
    if ( $ctx->is_msvc ) {
        my $msvc_ctx    = $ctx->_with_msvc_env();
        my $is_clang_cl = ( ( $ctx->abi->compiler // '' ) =~ /clang/i ) || ( ( $ctx->env->{CC} // '' ) =~ /clang-cl/i );
        my $target
            = $ctx->is_arch('x86') ? 'VC-WIN32' :
            $ctx->is_arch('a64')   ? ( $is_clang_cl ? 'VC-CLANG-WIN64-CLANGASM-ARM' : 'VC-WIN64-CLANGASM-ARM' ) :
            $ctx->is_arch('a32')   ? 'VC-WIN32-ARM' :
            'VC-WIN64A';
        my @configs = ( 'Configure', _openssl4_configs($ctx), ( $ctx->option('target') || $target ) );
        my $jom     = $ctx->option('jom') ? $ctx->find_tool('jom') : undef;
        push @configs, 'no-makedepend' if defined $jom;
        push @configs, '/FS';
        #
        if ( !$ctx->is_debug ) {
            $ctx->replace_in_file( 'Configurations/10-main.conf',         '/debug', '',                                          plain => true );
            $ctx->replace_in_file( 'Configurations/10-main.conf',         '/Zi',    '',                                          plain => true );
            $ctx->replace_in_file( 'Configurations/50-masm.conf',         '/Zi',    '',                                          plain => true );
            $ctx->replace_in_file( 'Configurations/50-win-clang-cl.conf', '/Zi',    '',                                          plain => true );
            $ctx->replace_in_file( 'util/copy.pl', 'if (-d $dest)',                 "if (! -e \$_) { next; }\n\tif (-d \$dest)", plain => true );
        }
        #
        $msvc_ctx->run_src( $^X, @configs );
        if ( defined $jom ) {
            $msvc_ctx->run_src( $jom, '-j' . $ctx->jobs );
            $msvc_ctx->run_src( $jom, 'install', '/J1' );
        }
        else {
            $mk->build($msvc_ctx);
            $mk->make( $msvc_ctx, ['install'] );
        }
        unlink $_ for bsd_glob( File::Spec->catfile( $ctx->stage_dir, 'lib', '*.pdb' ) );
        return;
    }
    if ( $ctx->is_mingw || $ctx->is_plat('msys') ) {
        my $target  = $ctx->is_arch('a64') ? 'mingwarm64' : $ctx->is_arch('x86') ? 'mingw' : 'mingw64';
        my @configs = ( 'Configure', ( $ctx->option('target') || $target ), _openssl4_configs($ctx) );
        my $cflags  = ( $ctx->is_debug ? '-O0 -g' : '-O3' ) . ( $ctx->cflags ? ' ' . join( ' ', $ctx->cflags ) : '' );
        $ctx->set_env( 'CFLAGS', $cflags );
        $ctx->run_src( $^X, @configs );
        $mk->build($ctx);
        $mk->make( $ctx, [ 'install', '-j1' ] );
        return;
    }
    #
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
    elsif ( $ctx->is_bsd ) {
        $target_plat = 'BSD';
    }
    elsif ( $ctx->is_plat('iphoneos') ) {
        $target_plat = $ctx->is_arch( 'a64', 'x64' ) ? 'ios64' : 'ios';
        $target_arch = 'xcrun';
    }
    my $target  = $ctx->option('target') || "$target_plat-$target_arch";
    my @configs = ( $target, _openssl4_configs($ctx) );
    my $cflags  = ( $ctx->is_debug ? '-O0 -g' : '-O3' ) . ( $ctx->cflags ? ' ' . join( ' ', $ctx->cflags ) : '' );
    $ctx->set_env( 'CFLAGS', $cflags );
    if ( $ctx->is_apple && $ctx->is_shared ) {
        $ctx->set_env( 'LDFLAGS', join( ' ', grep { $_ ne '' } ( $ctx->ldflags, '-Wl,-headerpad_max_install_names' ) ) );
    }
    #
    $ctx->run_src( $^X, './Configure', @configs );
    $ctx->replace_in_file( 'Makefile', 'bat.exe', 'bat', plain => true ) if $ctx->host_abi->is_windows && $ctx->is_wasm;
    #
    $mk->build($ctx);
    $mk->make( $ctx, [ 'install', '-j1' ] );
    if ( $ctx->is_shared ) {
        unlink $_ for bsd_glob( File::Spec->catfile( $ctx->stage_dir, 'lib', '*.a' ) );
    }
};
on_test sub ($ctx) {
    $ctx->check_csnippets(
        <<~'C'
            #include <openssl/ssl.h>
            #if OPENSSL_VERSION_MAJOR != 4
            #error Expected OpenSSL 4
            #endif
            int main(void) {
                SSL_CTX *ctx = SSL_CTX_new(TLS_method());
                SSL *ssl = SSL_new(ctx);
                SSL_free(ssl);
                SSL_CTX_free(ctx);
                return 0;
            }
            C
    );
};
