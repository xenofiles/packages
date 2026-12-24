use lib '../../../Xeno.pm/lib';
use xenofile;
use File::Glob qw[bsd_glob];
use File::Spec;
#
name 'openssl';
homepage 'https://www.openssl.org/';
description 'A robust, commercial-grade, and full-featured toolkit for TLS and SSL.';
license 'Apache-2.0';
#
add_urls 'https://github.com/openssl/openssl/archive/refs/tags/OpenSSL_$(version).zip',
    excludes => ['*/fuzz/*'],
    version  => sub ( $ver, $ctx ) {
    return $ver =~ s/\A(\d+)\.(\d+)\.(\d+)-?([A-Za-z]*)\z/${1}_${2}_${3}${4}/r;
    };
#
add_versions
    '1.1.1-w' => 'c543d84c06e909bfa862d5256f6d9dad502352a580b1193ae262874e4be4d7f7',
    '1.1.1-t' => '9422774f3ce0f9cb4db5d862efbf43b4fcc096b37b4ac7157e7c5172113a8a22',
    '1.1.1-s' => 'aa76dc0488bc67f5c964d085e37a0f5f452e45c68967816a336fa00f537f5cc5',
    '1.1.1-r' => '20af2fac5dff04e71c2f2d6729ee84befbea741e3aaeba18a1a541e04f3f1997',
    '1.1.1-q' => 'df86e6adcff1c91a85cef139dd061ea40b7e49005e8be16522cf4864bfcf5eb8',
    '1.1.1-p' => '7fe975ffe91d8343ebd021059eeea3c6b1d236c3826b3a08ef59fcbe75069f5b',
    '1.1.1-o' => '1cd761790cf576e7f45c17798c47064f0f6756d4fcdbc1e657b0a4d9c60f3a52',
    '1.1.1-n' => '614d69141fd622bc3db2adf7c824eaa19c7e532937b2cd7144b850d692f9f150',
    '1.1.1-m' => 'dab2287910427d82674618d512ba2571401539ca6ed12ab3c3143a0db9fad542',
    '1.1.1-l' => '23d8908e82b63af754018256a4eb02f13965f10067969f6a63f497960c11dbeb',
    '1.1.1-k' => '255c038f5861616f67b527434475d226f5fe00522fbd21fafd3df32019edd202',
    '1.1.1-h' => '0a976b769bdb26470971a184f5263d0c3256152d5671ed7287cf17acc4698afc',
    '1.1.0-l' => 'a305d4af4b442ad61ba3d7e82905d09bfbd80424e132e10df4899d064aa47ce2',
    '1.0.2-u' => '493f8b34574d0cf8598adbdec33c84b8a06f0617787c3710d20827c01291c09c',
    '1.0.0'   => '9b67e5ad1a4234c1170ada75b66321e914da4f3ebaeaef6b28400173aaa6b378';
#
add_patches '1.1.1-t', 'patches/1.1.1t.diff', sha256 => '8009edde46e5577213212ec68f8a40451ceb514fddd892240b1465213b7d2d11';
add_patches '1.1.1-q', 'patches/1.1.1q.diff', sha256 => 'cfe6929f9db2719e695be0b61f8c38fe8132544c5c58ca8d07383bfa6c675b7b';
add_patches '1.1.1-p', 'patches/1.1.1p.diff', sha256 => 'f102fed5867e143ae3ace1febd0b2725358c614c86328e68022f1ea21491b42c';
#
add_extsources 'apt::libssl-dev', when => { plat => 'linux' };
add_syslinks qw[ws2_32 user32 crypt32 advapi32], when => { plat => [qw(windows mingw)] };
add_syslinks qw[pthread dl], when => sub ($ctx) { $ctx->is_linux || $ctx->is_cross };
#
on_load sub ($ctx) {
    if ( $ctx->is_windows ) {
        $ctx->add_requires_tool('nasm');
        $ctx->add_links(qw[libssl libcrypto]);
    }
    else {
        $ctx->add_links(qw[ssl crypto]);
    }
};
on_install sub ($ctx) {
    require Xeno::Tool::Make;
    my $stage   = $ctx->stage_dir =~ s{\\}{/}gr;
    my @configs = ( "--prefix=$stage", "--openssldir=$stage", ( $ctx->is_shared ? 'shared' : 'no-shared' ) );
    unshift @configs, 'no-tests' if Xeno::Version::compare( $ctx->version, '1.1.0' ) > 0;
    push @configs, '--debug' if $ctx->is_debug;
    #
    if ( $ctx->is_msvc ) {
        my $target = $ctx->is_arch('x86') ? 'VC-WIN32' : $ctx->is_arch('a64') ? 'VC-WIN64-ARM' : $ctx->is_arch('a32') ? 'VC-WIN32-ARM' : 'VC-WIN64A';
        my $msvc_ctx = $ctx->_with_msvc_env();
        $msvc_ctx->run_src( $^X, 'Configure', $target, @configs );
        my $mk = Xeno::Tool::Make->new;
        $mk->build($msvc_ctx);
        $mk->make( $msvc_ctx, ['install_sw'] );
        return;
    }
    #
    my $use_configure = $ctx->is_cross || $ctx->is_mingw;
    if ($use_configure) {
        my $target
            = $ctx->is_mingw ? ( $ctx->is_arch('x86') ? 'mingw'             : 'mingw64' ) :
            $ctx->is_apple   ? ( $ctx->is_arch('a64') ? 'darwin64-arm64-cc' : 'darwin64-x86_64-cc' ) :
            $ctx->is_bsd     ? ( 'BSD-' . ( $ctx->is_arch('x64') ? 'x86_64' : $ctx->is_arch('a64') ? 'aarch64' : 'generic64' ) ) :
            ( 'linux-' . ( $ctx->is_arch('x64') ? 'x86_64' : $ctx->is_arch('a64') ? 'aarch64' : 'generic32' ) );
        unshift @configs, $target;
        $ctx->run_src( $^X, './Configure', @configs );
    }
    else {
        my $sh = $ctx->find_tool('sh') // '/bin/sh';
        $ctx->run_src( $sh, './config', @configs );
    }
    my $mk = Xeno::Tool::Make->new;
    $mk->build($ctx);
    $mk->make( $ctx, ['install_sw'] );
    if ( $ctx->is_shared ) {
        for my $a ( bsd_glob( File::Spec->catfile( $ctx->stage_dir, 'lib', '*.a' ) ) ) {
            next if $a =~ /\.dll\.a\z/i;
            unlink $a;
        }
    }
};
on_test sub ($ctx) {
    $ctx->check_csnippets(
        <<~'C'
            #include <openssl/ssl.h>
            int main(void) {
                SSL_library_init();
                SSL_load_error_strings();
                SSL_CTX *ctx = SSL_CTX_new(SSLv23_client_method());
                if (!ctx) return 1;
                SSL *ssl = SSL_new(ctx);
                if (!ssl) { SSL_CTX_free(ctx); return 1; }
                SSL_free(ssl);
                SSL_CTX_free(ctx);
                return 0;
            }
            C
    );
};
