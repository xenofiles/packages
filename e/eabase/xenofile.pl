use xenofile;
use File::Spec ();
#
name 'eabase';
kind 'header_only';
homepage 'https://github.com/electronicarts/EABase';
description 'EABase is a small set of header files that define platform-independent data types and platform feature macros.';
license 'BSD-3-Clause';
#
add_urls
    default => 'https://github.com/electronicarts/EABase/archive/refs/tags/$(version).tar.gz',
    git     => 'https://github.com/electronicarts/EABase.git';
#
add_version '2.09.05' => 'f85b98c96f1976aa013c8d6016c5e37a409633ac3fce843cd4ec0b89c67e6b7a';
add_patches '2.09.05', 'patches/2.09.05/add-arm64-windows.patch', sha256 => 'c140e4587fdb1fc93b16df639da93aac5d331420b86f68363482be31f4bd2bfd';
#
add_version 'git:2.09.12' =>
    { git_url => 'https://github.com/electronicarts/EABase.git', ref => '0699a15efdfd20b6cecf02153bfa5663decb653c', submodules => false };
#
on_check sub ($ctx) {
    die "eabase does not support wasm\n" if $ctx->is_wasm;
};
on_install sub ($ctx) {
    Xeno::Util::copy_tree( File::Spec->catdir( $ctx->src_dir, 'include', 'Common', 'EABase' ),
        File::Spec->catdir( $ctx->stage_dir, 'include', 'EABase' ) );
};
on_test sub ($ctx) {
    $ctx->has_cxxfuncs( 'EA_LIMITS_DIGITS_U(int)', cxxflags => '-std=c++17', includes => 'EABase/eabase.h' ) or
        die "EA_LIMITS_DIGITS_U check failed\n";
};
