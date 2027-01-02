use xenofile;
#
name 'libsdl3_image';
homepage 'https://github.com/libsdl-org/SDL_image';
description 'Image decoding for many popular formats for Simple Directmedia Layer.';
license 'zlib';
#
add_extsources 'pacman::sdl3-image',     when => { plat => 'mingw', subhost => 'msys' };
add_extsources 'apt::libsdl3-image-dev', when => { plat => 'linux' };
add_extsources 'brew::sdl3_image',       when => { plat => 'macosx' };
#
add_urls
    archive => [
    'https://www.libsdl.org/projects/SDL_image/release/SDL3_image-$(version).zip',
    'https://github.com/libsdl-org/SDL_image/releases/download/release-$(version)/SDL3_image-$(version).zip'
    ],
    github => 'https://github.com/libsdl-org/SDL_image.git';
#
add_versions 'archive:3.4.0' => '158d89a217afc9869d85dcef58800ea90626fa0c96c588979055cb34f567bd7f';
add_versions 'archive:3.2.0' => '144715a6afae430adc275fd3ab0e3e96177a2752cc10a49ca78511b1e665964e';
#
add_versions 'github:3.4.0' => 'release-3.4.0';
add_versions 'github:3.2.0' => 'release-3.2.0';
#
add_frameworks 'CoreFoundation', 'CoreGraphics', 'ImageIO', 'CoreServices', when => { plat => [ 'macosx', 'iphoneos' ] };
#
add_tool_deps 'cmake';
#
on_load sub ($ctx) {
    $ctx->add_requires( 'libsdl3', configs => { shared => $ctx->is_shared } );
};
#
on_install sub ($ctx) {
    my @configs = (
        '-DSDLIMAGE_SAMPLES=OFF',                                         '-DSDLIMAGE_TESTS=OFF',
        '-DSDLIMAGE_VENDORED=OFF',                                        '-DSDLIMAGE_DEPS_SHARED=OFF',
        '-DCMAKE_BUILD_TYPE=' . ( $ctx->is_debug ? 'Debug' : 'Release' ), '-DBUILD_SHARED_LIBS=' . ( $ctx->is_shared ? 'ON' : 'OFF' )
    );

    # On Windows with MSVC, use built-in STB image decoders for PNG/JPG/TIF/WEBP unless deps were declared
    if ( $ctx->is_windows && $ctx->is_msvc ) {
        push @configs, '-DSDLIMAGE_BACKEND_STB=ON', '-DSDLIMAGE_BACKEND_WIC=OFF', '-DSDLIMAGE_TIF=OFF', '-DSDLIMAGE_WEBP=OFF';
    }
    $ctx->cmake_install( \@configs );
};
on_test sub ($ctx) {
    die "IMG_Version test failed\n" unless $ctx->has_cfuncs( 'IMG_Version', includes => 'SDL3_image/SDL_image.h' );
};
