use lib '../../../Xeno.pm/lib';
use xenofile;
use File::Glob qw[bsd_glob];
use File::Path qw[make_path];
use File::Spec;
use File::Basename;
use File::Temp qw[tempfile];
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
    '1.1.1w' => 'c543d84c06e909bfa862d5256f6d9dad502352a580b1193ae262874e4be4d7f7',
    '1.1.1t' => '9422774f3ce0f9cb4db5d862efbf43b4fcc096b37b4ac7157e7c5172113a8a22',
    '1.1.1s' => 'aa76dc0488bc67f5c964d085e37a0f5f452e45c68967816a336fa00f537f5cc5',
    '1.1.1r' => '20af2fac5dff04e71c2f2d6729ee84befbea741e3aaeba18a1a541e04f3f1997',
    '1.1.1q' => 'df86e6adcff1c91a85cef139dd061ea40b7e49005e8be16522cf4864bfcf5eb8',
    '1.1.1p' => '7fe975ffe91d8343ebd021059eeea3c6b1d236c3826b3a08ef59fcbe75069f5b',
    '1.1.1o' => '1cd761790cf576e7f45c17798c47064f0f6756d4fcdbc1e657b0a4d9c60f3a52',
    '1.1.1n' => '614d69141fd622bc3db2adf7c824eaa19c7e532937b2cd7144b850d692f9f150',
    '1.1.1m' => 'dab2287910427d82674618d512ba2571401539ca6ed12ab3c3143a0db9fad542',
    '1.1.1l' => '23d8908e82b63af754018256a4eb02f13965f10067969f6a63f497960c11dbeb',
    '1.1.1k' => '255c038f5861616f67b527434475d226f5fe00522fbd21fafd3df32019edd202',
    '1.1.1h' => '0a976b769bdb26470971a184f5263d0c3256152d5671ed7287cf17acc4698afc',
    '1.1.0l' => 'a305d4af4b442ad61ba3d7e82905d09bfbd80424e132e10df4899d064aa47ce2',
    '1.0.2u' => '493f8b34574d0cf8598adbdec33c84b8a06f0617787c3710d20827c01291c09c',
    '1.0.0'  => '9b67e5ad1a4234c1170ada75b66321e914da4f3ebaeaef6b28400173aaa6b378';
#
add_patches '1.1.1t', {
    strip   => 1,
    content => <<~'PATCH'
        diff --git a/crypto/bn/rsa_sup_mul.c b/crypto/bn/rsa_sup_mul.c
        --- a/crypto/bn/rsa_sup_mul.c
        +++ b/crypto/bn/rsa_sup_mul.c
        @@ -109,7 +109,7 @@ static ossl_inline void _mul_limb(limb_t *hi, limb_t *lo, limb_t a, limb_t b)
             *hi = t >> LIMB_BIT_SIZE;
             *lo = (limb_t)t;
         }
        -#elif (BN_BYTES == 8) && (defined _MSC_VER)
        +#elif (BN_BYTES == 8) && (defined _MSC_VER) && (defined(_M_AMD64) || defined(_M_X64))
         /* https://learn.microsoft.com/en-us/cpp/intrinsics/umul128?view=msvc-170 */
         #pragma intrinsic(_umul128)
         static ossl_inline void _mul_limb(limb_t *hi, limb_t *lo, limb_t a, limb_t b)
        PATCH
};
for my $v (qw[1.1.1q 1.1.1p]) {
    add_patches $v, {
        strip   => 1,
        content => <<~'PATCH'
            --- a/test/v3ext.c
            +++ b/test/v3ext.c
            @@ -8,6 +8,7 @@
              */

             #include <stdio.h>
            +#include <string.h>
             #include <openssl/x509.h>
             #include <openssl/x509v3.h>
             #include <openssl/pem.h>
            PATCH
    };
}
#
add_extsources 'apt::libssl-dev', when => { plat => 'linux' };
add_syslinks qw[ws2_32 user32 crypt32 advapi32], when => { plat => [qw(windows mingw)] };
add_syslinks qw[pthread dl],                     when => { plat => 'linux' };
add_syslinks 'pthread',                          when => { plat => 'bsd' };
#
on_fetch sub ( $ctx, $opt ) {
    return undef unless $ctx->is_plat(qw[windows mingw msys]) && $ctx->host_abi->is_windows;
    my $bits = $ctx->is_arch('x86') ? '32' : '64';
    my @paths;
    for my $pf ( grep { defined && $_ ne '' } $ENV{PROGRAMFILES}, 'C:' ) {
        push @paths, File::Spec->catdir( $pf, "OpenSSL-Win$bits" );
    }
    if ( $ctx->host_abi->arch eq $ctx->arch ) {
        for my $pf ( grep { defined && $_ ne '' } $ENV{PROGRAMFILES}, 'C:' ) {
            push @paths, File::Spec->catdir( $pf, 'OpenSSL' );
        }
    }
    for my $root (@paths) {
        my $inc = File::Spec->catdir( $root, 'include' );
        next unless -f File::Spec->catfile( $inc, 'openssl', 'ssl.h' );
        my $ldir = File::Spec->catdir( $root, 'lib' );
        my ( $ssl, $crypto ) = map { File::Spec->catfile( $ldir, "$_.lib" ) } qw[libssl libcrypto];
        next unless -f $ssl && -f $crypto;
        return { prefix => $root, include_dirs => [$inc], lib_dirs => [$ldir], libs => [qw[libssl libcrypto]], static_libs => [ $ssl, $crypto ] };
    }
    return undef;
};
#
on_load sub ($ctx) {
    if ( $ctx->is_msvc ) {
        $ctx->add_requires_tool('nasm');
        $ctx->add_links(qw[libssl libcrypto]);
    }
    else {
        $ctx->add_links(qw[ssl crypto]);
    }
};
#
my sub _patch_configure ($ctx) {
    return if Xeno::Version::compare( $ctx->version, '1.1.0' ) <= 0;

    # Git for Windows Perl lacks Pod::Usage; only used for Configure --help
    $ctx->replace_in_file( 'Configure', 'use Pod::Usage;', '', plain => true );
    $ctx->replace_in_file( 'Configure', qr/pod2usage.*?;/s, '' );

    # Avoid creating literal 'NUL' file on Windows when probing NASM
    $ctx->replace_in_file( 'Configurations/10-main.conf', 'NUL', 'null', plain => true );
    return unless $ctx->is_mingw || $ctx->is_subhost('msys');

    # Avoid overlong make recipes on MSYS/Windows (openssl#12116)
    my $base_conf = File::Spec->catfile( $ctx->src_dir, 'Configurations', '00-base-templates.conf' );
    if ( -f $base_conf ) {
        my $txt = Xeno::Util::read_bytes($base_conf);
        $txt =~ s{(DEFAULTS\s*=>\s*\{.*?)AR\s*=>\s*"\S+"\s*,}{$1AR => "(unused)",}s;
        $txt =~ s{(DEFAULTS\s*=>\s*\{.*?)ARFLAGS\s*=>\s*"\S+"\s*,}{$1ARFLAGS => "(unused)",}s;
        $txt =~ s{(BASE_unix\s*=>\s*\{.*?)ARFLAGS\s*=>\s*"\S+"\s*,}{$1ARFLAGS => "qc",}s;
        Xeno::Util::write_bytes( $base_conf, $txt );
    }
    my $tmpl = File::Spec->catfile( $ctx->src_dir, 'Configurations', 'unix-Makefile.tmpl' );
    if ( -f $tmpl ) {
        my $txt = Xeno::Util::read_bytes($tmpl);
        if ( index( $txt, 'sub fill_lines' ) < 0 ) {
            my $fill = <<~'PERL';
                sub fill_lines {
                    my $item_sep    = shift;
                    my $line_length = shift;
                    my @result;
                    my $resultpos = 0;
                    foreach (@_) {
                        my $fill_line = $result[$resultpos] // '';
                        my $newline   = ( $fill_line eq '' ? '' : $fill_line . $item_sep ) . $_;
                        if ( length($newline) > $line_length ) {
                            if ( $fill_line eq '' ) { $result[ $resultpos++ ] = $newline }
                            else                    { $result[ ++$resultpos ] = $_ }
                        }
                        else {
                            $result[$resultpos] = $newline;
                        }
                    }
                    return @result;
                }
                PERL
            $txt =~ s{(sub\s+dependmagic\s*\{.*?\}\s*)''\s*;}{$1\n$fill'';}s;
        }
        $txt =~ s{(sub\s+libobj2shlib\s*\{.*?)my\s+\$objs\s*[^;]*;}{$1 . q{my $objs = join(" \\\n\t\t", fill_lines(' ', $COLUMNS - 16, @objs));}}se;
        $txt
            =~ s{(sub\s+libobj2shlib\s*\{.*?)my\s+\$deps\s*[^;]*;}{$1 . q{my @fulldeps = (@objs, @defs, @deps); my $fulldeps = join(" \\\n" . ' ' x (length($full) + 2), fill_lines(' ', $COLUMNS - length($full) - 2, @fulldeps));}}se;
        $txt =~ s{(sub\s+libobj2shlib\s*\{.*?)\$target:\s*\$deps}{$1 . q{$target: $fulldeps}}se;
        $txt
            =~ s{(sub\s+obj2lib\s*\{.*?)my\s+\$objs\s*[^;]*;}{$1 . q{my $deps = join(" \\\n" . ' ' x (length($lib) + 2), fill_lines(' ', $COLUMNS - length($lib) - 2, @objs)); my $max_per_call = 250; my @objs_grouped; push @objs_grouped, join(" ", splice @objs, 0, $max_per_call) while @objs; my $fill_lib = join("\n\t", (map { "\$(AR) \$(ARFLAGS) $lib$libext $_" } @objs_grouped));}}se;
        $txt
            =~ s{(sub\s+obj2lib\s*\{.*?)\$lib\$libext:.*?EOF}{$1 . q{$lib$libext: $deps} . "\n\t" . q{\$(RM) $lib$libext} . "\n\t" . q{$fill_lib} . "\n\t" . q{\$(RANLIB) \$\@ || echo Never mind.} . "\nEOF"}se;
        Xeno::Util::write_bytes( $tmpl, $txt );
    }
}
#
my sub _patch_makefile_llvm_rc ($ctx) {
    return unless $ctx->is_mingw;
    my $rc = $ctx->find_tool('llvm-rc') // $ctx->find_tool('rc')    // return;
    my $cc = $ctx->env->{CC}            // $ctx->find_tool('clang') // return;
    my ( $fh, $tmp_c ) = tempfile( SUFFIX => '.c', UNLINK => 1 );
    print {$fh} "int main(void) { return 0; }\n";
    close $fh;
    my ( $out, $exit ) = do {
        local %ENV = %{ $ctx->env };
        my $cmd = qq{"$cc" -v -E "$tmp_c" 2>&1};
        ( scalar qx($cmd), $? >> 8 );
    };
    return unless $exit == 0 && defined $out;
    my ( @inc_dirs, $in_sec );
    for my $line ( split /\r?\n/, $out ) {
        if    ( $line =~ /#include.*search/ ) { $in_sec = 1; next }
        elsif ( $line =~ /End.*search/ )      { $in_sec = 0; next }
        next unless $in_sec;
        $line = trim($line);
        push @inc_dirs, $line if $line ne '';
    }
    my $inc_flags = join( ' ', map {qq{-I "$_"}} @inc_dirs );
    my $mf        = File::Spec->catfile( $ctx->src_dir, 'Makefile' );
    return unless -f $mf;
    my $txt = Xeno::Util::read_bytes($mf);
    $txt =~ s{\$\(RC\)[^\n]*?\$\@\s+(\S+)}{"\$(RC) $inc_flags -FO \$@ $1"}ge;
    $txt =~ s{(\S+)\.res\.o}{$1.res}g;
    Xeno::Util::write_bytes( $mf, $txt );
}
#
on_install sub ($ctx) {
    require Xeno::Tool::Make;
    my $stage = $ctx->stage_dir =~ s{\\}{/}gr;
    $stage =~ s{\A([A-Za-z]):/}{/$1/} if $ctx->is_subhost('msys');
    my @configs = ( "--prefix=$stage", "--openssldir=$stage", ( $ctx->is_shared ? 'shared' : 'no-shared' ) );
    unshift @configs, 'no-tests' if Xeno::Version::compare( $ctx->version, '1.1.0' ) > 0;
    push @configs, '--debug' if $ctx->is_debug;
    #
    _patch_configure($ctx);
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
    push @configs, '-std=gnu11';
    push @configs, 'no-asm' if $ctx->is_plat('openbsd');
    if ( $ctx->is_mingw && $ctx->is_shared ) {
        make_path( File::Spec->catdir( $ctx->src_dir, 'fuzz' ) );
    }
    if ( $ctx->is_mingw && ( $ctx->abi->compiler // '' ) eq 'clang' ) {
        push @configs, '-fuse-ld=lld';
        if ( my $rc = $ctx->find_tool('llvm-rc') // $ctx->find_tool('rc') ) {
            $rc =~ s{\\}{/}g;
            $rc =~ s{\A([A-Za-z]):/}{/$1/} if $ctx->is_subhost('msys');
            $ctx->set_env( 'RC', $rc );
        }
    }
    my $use_configure = $ctx->is_cross || $ctx->is_mingw || $ctx->is_apple || $ctx->is_plat('cygwin');
    if ($use_configure) {
        my $target
            = $ctx->is_plat('iphoneos') ? ( $ctx->is_arch(qw[a64 x64]) ? 'ios64-cross'       : 'ios-cross' ) :
            $ctx->is_plat('cygwin')     ? ( $ctx->is_arch('x86')       ? 'Cygwin-x86'        : 'Cygwin-x86_64' ) :
            $ctx->is_mingw              ? ( $ctx->is_arch('x86')       ? 'mingw'             : 'mingw64' ) :
            $ctx->is_apple              ? ( $ctx->is_arch('a64')       ? 'darwin64-arm64-cc' : 'darwin64-x86_64-cc' ) :
            $ctx->is_bsd ?
            (
            'BSD-' . (
                $ctx->is_arch('x86')     ? 'x86' :
                    $ctx->is_arch('x64') ? 'x86_64' :
                    $ctx->is_arch('a64') ? 'aarch64' :
                    $ctx->is_arch('r64') ? 'riscv64' :
                    'generic64'
                )
            ) :
            (
            'linux-' . (
                $ctx->is_arch('x64')                                   ? 'x86_64' :
                    $ctx->is_arch('x86')                               ? 'x86' :
                    $ctx->is_arch('a64')                               ? 'aarch64' :
                    $ctx->is_arch('a32')                               ? 'armv4' :
                    $ctx->is_arch(qw[r64 ppc64 ppc64le s390x sparc64]) ? 'generic64' :
                    'generic32'
                )
            );
        unshift @configs, $target;
        push @configs, '-DOPENSSL_NO_HEARTBEATS', 'no-threads' if $ctx->is_cross || $ctx->is_plat('android');
        my $cfg_perl = $^X;
        if ( $ctx->is_mingw ) {
            my @cands;
            require Xeno::Capabilities;
            my $caps = Xeno::Capabilities->new( host_abi => $ctx->host_abi, env => $ctx->env );
            if ( my $sh = $ctx->find_tool('sh') // $caps->sh_bin ) {
                my $sdir = File::Basename::dirname($sh);
                push @cands, File::Spec->catfile( $sdir, 'perl.exe' ),
                    File::Spec->catfile( File::Basename::dirname($sdir), 'usr', 'bin', 'perl.exe' );
            }
            for my $pf ( grep { defined && $_ ne '' } $ENV{ProgramFiles}, $ENV{'ProgramFiles(x86)'} ) {
                push @cands, File::Spec->catfile( $pf, 'Git', 'usr', 'bin', 'perl.exe' );
            }
            push @cands, 'C:\\msys64\\usr\\bin\\perl.exe';
            for my $p (@cands) {
                next unless defined $p && -f $p;
                my ( $osname, $rc ) = Xeno::Util::capture_cmd( $p, '-e', 'print $^O' );
                if ( $rc == 0 && ( $osname // '' ) =~ /\A(?:msys|cygwin)\z/ ) {
                    $cfg_perl = Xeno::Util::win_short_path($p) =~ s{\\}{/}gr;
                    last;
                }
            }
        }
        $ctx->run_src( $cfg_perl, './Configure', @configs );
    }
    else {
        my $sh = $ctx->find_tool('sh') // '/bin/sh';
        $ctx->run_src( $sh, './config', @configs );
    }
    #
    _patch_makefile_llvm_rc($ctx) if $ctx->is_mingw && ( $ctx->abi->compiler // '' ) eq 'clang';
    #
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
        <<~'C',
            #include <openssl/ssl.h>
            #include <openssl/evp.h>
            int main(void) {
                SSL_library_init();
                SSL_load_error_strings();
                SSL_CTX *ctx = SSL_CTX_new(SSLv23_client_method());
                if (!ctx) return 1;
                SSL *ssl = SSL_new(ctx);
                if (!ssl) { SSL_CTX_free(ctx); return 1; }
                SSL_free(ssl);
                SSL_CTX_free(ctx);
                unsigned char md[EVP_MAX_MD_SIZE];
                unsigned int md_len = 0;
                if (!EVP_Digest("abc", 3, md, &md_len, EVP_sha224(), NULL)) return 1;
                return 0;
            }
            C
        link => true,
        run  => true
    );
};
