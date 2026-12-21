use xenofile;
use File::Spec;
#
name 'p11-kit';
homepage 'https://p11-glue.github.io/p11-glue/p11-kit.html';
description 'Provides a way to load and enumerate PKCS#11 modules.';
license 'BSD-3-Clause';
#
add_urls 'https://github.com/p11-glue/p11-kit/releases/download/$(version)/p11-kit-$(version).tar.xz', 'https://github.com/p11-glue/p11-kit.git';
#
add_versions
    '0.26.5'  => 'f2cc09111e44bf3fea58f023180b33acea90aa82d042d6fbb623fbc5ba033bb7',
    '0.26.4'  => '89c3ffb10e076ee036e14732bf6547a1e1c4fb48699a5dee7ceb5ce4f7c0c462',
    '0.26.2'  => '09fd9f44da4813a3141e73d5e7cf7008e5660d0405f13d56c15e1da9dcecf828',
    '0.26.1'  => '4769f81483a28040cce1dac09a99599f787a8e0dc239a3089d4b0f676b7c4561',
    '0.25.10' => 'a62a137a966fb3a9bbfa670b4422161e369ddea216be51425e3be0ab2096e408',
    '0.25.9'  => '98a96f6602a70206f8073deb5e894b1c8efd76ef53c629ab88815d58273f2561',
    '0.25.8'  => '2fd4073ee2a47edafaae2c8affa2bcca64e0697f8881f68f580801ef43cab0ce',
    '0.25.5'  => '04d0a86450cdb1be018f26af6699857171a188ac6d5b8c90786a60854e1198e5';
#
add_extsources 'pacman::p11-kit',    when => { plat => 'mingw', subhost => 'msys' };
add_extsources 'pacman::libp11-kit', 'apt::libp11-kit-dev', when => { plat => 'linux' };
add_extsources 'brew::p11-kit',      when => { plat => 'macosx' };
#
add_tool_deps 'meson', 'ninja';
add_deps qw[libffi libtasn1];
#
on_load sub ($ctx) {
    if ( $ctx->is_cross ) {
        $ctx->add_requires_tool('libtasn1');
    }
    else {
        $ctx->add_env( PATH => 'bin' );
    }
};
on_check sub ($ctx) {
    die "p11-kit does not support MSVC Windows or wasm\n" unless $ctx->is_plat(qw[linux mingw macosx iphoneos bsd]) || $ctx->is_cross;
};
on_install sub ($ctx) {
    my @configs = qw[
        -Dsystemd=disabled
        -Dbash_completion=disabled
        -Dman=false
        -Dnls=false
        -Dtest=false
    ];
    $ctx->meson_install( \@configs );
    $ctx->add_include_dirs( File::Spec->catdir( $ctx->stage_dir, 'include', 'p11-kit-1' ) );
};
on_test sub ($ctx) {
    $ctx->check_csnippets(
        <<~'C'
            #include <p11-kit/p11-kit.h>
            int main(void) {
                CK_FUNCTION_LIST_PTR_PTR modules = 0;
                p11_kit_modules_finalize(modules);
                p11_kit_modules_release(modules);
                return 0;
            }
            C
    );
};
