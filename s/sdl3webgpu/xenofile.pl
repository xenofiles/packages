use File::Copy;
use File::Spec;
use Xeno::Util;
use xenofile;
#
name 'sdl3webgpu';
homepage 'https://github.com/eliemichel/sdl3webgpu';
description 'An extension for the SDL3 library for using WebGPU native.';
license 'MIT';

# Version 1.0.0 is too old for current wgpu-native; pin a newer commit.
add_urls 'https://github.com/eliemichel/sdl3webgpu.git', alias => 'github';
add_versions 'github:2025.05.01' => '4fa9d70935e41c075f664b231ee10a64262a8ac7';
#
add_tool_deps 'cmake';
add_deps 'wgpu-native', 'libsdl3';
#
add_frameworks 'CoreVideo', 'IOKit', 'QuartzCore', 'Cocoa', when => { plat => 'macosx' };
add_frameworks 'CoreVideo', 'IOKit', 'QuartzCore', 'UIKit', when => { plat => 'iphoneos' };
#
on_check sub ($ctx) {
    my $ok
        = ( $ctx->is_plat('windows') && $ctx->is_arch(qw[x64 x86]) ) ||
        ( $ctx->is_plat('linux') && $ctx->is_arch('x64') ) ||
        ( $ctx->is_plat('macosx') && $ctx->is_arch(qw[x64 a64]) );
    die "sdl3webgpu does not support " . $ctx->os . '|' . $ctx->arch . "\n" unless $ok;
};
#
on_install sub ($ctx) {
    my $src_file = 'sdl3webgpu.c';
    if ( $ctx->is_apple ) {
        my $c = File::Spec->catfile( $ctx->src_dir, 'sdl3webgpu.c' );
        my $m = File::Spec->catfile( $ctx->src_dir, 'sdl3webgpu.m' );
        if ( -f $c && !-f $m ) {
            File::Copy::move( $c, $m ) or die "Failed to move '$c' to '$m': $!\n";
        }
        $src_file = 'sdl3webgpu.m';
    }
    #
    my @inc_dirs = map {s{\\}{/}gr} map { $_->include_dirs } $ctx->deps;
    my @lib_dirs = map {s{\\}{/}gr} map { $_->lib_dirs } $ctx->deps;
    my @libs     = map { $_->libs } $ctx->deps;
    my $inc_str  = join( ' ', map {qq{"$_"}} Xeno::Util::dedup_first(@inc_dirs) );
    my $ldir_str = join( ' ', map {qq{"$_"}} Xeno::Util::dedup_first(@lib_dirs) );
    my $lib_str  = join( ' ', Xeno::Util::dedup_last(@libs) );
    #
    Xeno::Util::write_text(
        File::Spec->catfile( $ctx->src_dir, 'CMakeLists.txt' ), <<~"CMAKE"
        cmake_minimum_required(VERSION 3.16)
        project(sdl3webgpu LANGUAGES C@{[ $ctx->is_apple ? ' OBJC' : '' ]})
        set(CMAKE_C_STANDARD 11)
        add_library(sdl3webgpu $src_file)
        target_include_directories(sdl3webgpu PUBLIC
            \$<BUILD_INTERFACE:\${CMAKE_CURRENT_SOURCE_DIR}>
            \$<INSTALL_INTERFACE:include>
            $inc_str
        )
        target_link_directories(sdl3webgpu PUBLIC $ldir_str)
        target_link_libraries(sdl3webgpu PUBLIC $lib_str)
        if(APPLE)
            target_compile_options(sdl3webgpu PRIVATE -fno-objc-arc)
            if(IOS)
                target_link_libraries(sdl3webgpu PUBLIC "-framework CoreVideo" "-framework IOKit" "-framework QuartzCore" "-framework UIKit")
            else()
                target_link_libraries(sdl3webgpu PUBLIC "-framework CoreVideo" "-framework IOKit" "-framework QuartzCore" "-framework Cocoa")
            endif()
        endif()
        if(WIN32 AND BUILD_SHARED_LIBS)
            set_target_properties(sdl3webgpu PROPERTIES WINDOWS_EXPORT_ALL_SYMBOLS ON)
        endif()
        install(TARGETS sdl3webgpu RUNTIME DESTINATION bin LIBRARY DESTINATION lib ARCHIVE DESTINATION lib)
        install(FILES sdl3webgpu.h DESTINATION include)
        CMAKE
    );
    #
    my @configs = ( '-DCMAKE_BUILD_TYPE=' . ( $ctx->is_debug ? 'Debug' : 'Release' ), '-DBUILD_SHARED_LIBS=' . ( $ctx->is_shared ? 'ON' : 'OFF' ) );
    $ctx->cmake_install( \@configs );
};
#
on_test sub ($ctx) {
    die "SDL_GetWGPUSurface test failed\n" unless $ctx->has_cfuncs( 'SDL_GetWGPUSurface', includes => 'sdl3webgpu.h' );
};
