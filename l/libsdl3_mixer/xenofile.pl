use xenofile;
#
name 'libsdl3_mixer';
homepage 'https://github.com/libsdl-org/SDL_mixer';
description 'An audio mixer that supports various file formats for Simple Directmedia Layer.';
license 'zlib';
#
add_extsources 'pacman::sdl3-mixer', when => { plat => 'mingw', subhost => 'msys' };
add_extsources 'pacman::sdl3_mixer', 'apt::libsdl3-mixer-dev', when => { plat => 'linux' };
add_extsources 'brew::sdl3_mixer',   when => { plat => 'macosx' };
#
add_urls
    archive => [
    'https://www.libsdl.org/projects/SDL_mixer/release/SDL3_mixer-$(version).zip',
    'https://github.com/libsdl-org/SDL_mixer/releases/download/release-$(version)/SDL3_mixer-$(version).zip'
    ],
    github => { url => 'https://github.com/libsdl-org/SDL_mixer.git', submodules => false };
#
add_versions 'archive:3.2.4' => 'bbf0173861d5ee66555605435d4f423261d228649cb03dcb6cf3d24063683625';
add_versions 'archive:3.2.2' => '09bb145c399231390b37024aeeeba82c0a105471184a231a5ce3993747ca9308';
#
add_versions 'github:3.2.4' => 'release-3.2.4';
add_versions 'github:3.2.2' => 'release-3.2.2';
#
add_tool_deps 'cmake';
#
on_load sub ($ctx) {
    $ctx->add_requires( 'libsdl3', configs => { shared => $ctx->is_shared } );
};
#
on_install sub ($ctx) {
    my @configs = (
        '-DSDLMIXER_TESTS=OFF',                                           '-DSDLMIXER_EXAMPLES=OFF',
        '-DSDLMIXER_VENDORED=OFF',                                        '-DSDLMIXER_DEPS_SHARED=OFF',
        '-DCMAKE_BUILD_TYPE=' . ( $ctx->is_debug ? 'Debug' : 'Release' ), '-DBUILD_SHARED_LIBS=' . ( $ctx->is_shared ? 'ON' : 'OFF' )
    );
    $ctx->cmake_install( \@configs );
};
#
on_test sub ($ctx) {
    die "MIX_Version test failed\n" unless $ctx->has_cfuncs( 'MIX_Version', includes => 'SDL3_mixer/SDL_mixer.h' );
};
