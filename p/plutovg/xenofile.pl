use File::Copy;
use File::Spec;
use Xeno::Util;
use xenofile;
#
name 'plutovg';
homepage 'https://github.com/sammycage/plutovg';
description 'Tiny 2D vector graphics library in C';
license 'MIT';
#
add_urls 'https://github.com/sammycage/plutovg/archive/refs/tags/$(version).tar.gz', alias => 'archive';
add_urls 'https://github.com/sammycage/plutovg.git',                                 alias => 'github';
#
add_versions
    'archive:v1.3.3'  => '2b0d17a6e016f47b86f9c00e2cb82600041b1ea1f7d2a00c2d46ae542cbfed3c',
    'archive:v1.3.2'  => '7bd4e79ce18b1d47517e7e91fbb7cf19d4f01942804a519bc7c0bf32b6325dd5',
    'archive:v1.3.1'  => 'bea672eb96ee36c2cbeb911b9bac66dfe989b3ad9a9943101e00aeb2df2aefdb',
    'archive:v1.3.0'  => '4b08587d782f6858e6cb815b455fd7238f45190a57094857a3123883ecb595eb',
    'archive:v1.1.0'  => '8aa9860519c407890668c29998e8bb88896ef6a2e6d7ce5ac1e57f18d79e1525',
    'archive:v1.0.0'  => 'd4a8015aee9eefc29b01e6dabfd3d4b371ae12f9d5e9be09798deb77a528a794',
    'archive:v0.0.13' => 'f49d62709d6bf1808ddc9b8f71e22a755484f75c7bbb0fb368f7fb2ffc7cf645',
    'archive:v0.0.12' => 'b26b01f4540259784955d224a6adf91f4cff5f38fb64f6098984bf91df8fbd8f',
    'archive:v0.0.9'  => '462a07ef38ecb2c3ed4404a675a7ed9b65002b5c9065b8b7fd6e4b808eef0fbd',
    'archive:v0.0.8'  => '090dd5d38e04e0900bf6843b2b38ce7108cab815c1b5496c934af65c51965618',
    'archive:v0.0.7'  => '31e264b6f451a0d18335d1596817c2b7f58e2fc6efeb63aac0ff9a7fbfc07c00',
    'archive:v0.0.6'  => '3be0e0d94ade3e739f60ac075c88c2e40d84a0ac05fc3ff8c7c97d0749e9a82b';

# 40-char git commit SHA-1 in upstream xmake-repo
add_versions 'github:v0.0.1' => '32b8f3501e3964f288f277a607fa87b512466651';
#
add_tool_deps 'cmake';
#
add_syslinks 'stdthreads', 'pthread', when => { plat => 'bsd' };
#
add_includedirs 'include', 'include/plutovg';
#
on_load sub ($ctx) {
    $ctx->add_defines('PLUTOVG_BUILD_STATIC') unless $ctx->is_shared;
};
#
on_install sub ($ctx) {
    Xeno::Util::write_text(
        File::Spec->catfile( $ctx->src_dir, 'cmake', 'plutovgConfig.cmake.in' ), <<~'CMAKE'
        @PACKAGE_INIT@

        include(CMakeFindDependencyMacro)
        find_dependency(Threads)

        include("${CMAKE_CURRENT_LIST_DIR}/plutovgTargets.cmake")
        CMAKE
    );
    #
    my @configs = (
        '-DPLUTOVG_BUILD_EXAMPLES=OFF',
        '-DCMAKE_BUILD_TYPE=' .  ( $ctx->is_debug  ? 'Debug' : 'Release' ),
        '-DBUILD_SHARED_LIBS=' . ( $ctx->is_shared ? 'ON'    : 'OFF' )
    );
    $ctx->cmake_install( \@configs );
    #
    if ( $ctx->is_windows && $ctx->is_debug ) {
        my $pdb = File::Spec->catfile( $ctx->build_dir, 'plutovg.pdb' );
        my $dir = File::Spec->catdir( $ctx->stage_dir, ( $ctx->is_shared ? 'bin' : 'lib' ) );
        File::Copy::copy( $pdb, File::Spec->catfile( $dir, 'plutovg.pdb' ) ) if -f $pdb && -d $dir;
    }
};
#
on_test sub ($ctx) {
    die "plutovg_surface_create test failed\n" unless $ctx->has_cfuncs( 'plutovg_surface_create', includes => 'plutovg/plutovg.h' );
};
