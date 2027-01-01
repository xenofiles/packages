use lib '../../../Xeno.pm/lib';
use v5.40;
use File::Spec;
use xenofile;
use Xeno::Util;
#
name 'libsdl3';
homepage 'https://www.libsdl.org/';
description 'Simple DirectMedia Layer';
license 'zlib';
#
add_extsources 'pacman::SDL3',    when => sub ($ctx) { $ctx->is_mingw && $ctx->is_subhost('msys') };
add_extsources 'pacman::sdl3',    'apt::libsdl3-dev', when => { plat => 'linux' };
add_extsources 'brew::sdl3',      when => { plat => 'macosx' };
add_extsources 'pkgconfig::sdl3', when => { plat => 'cygwin' };
#
add_urls(
    archive => [
        'https://www.libsdl.org/release/SDL3-$(version).zip',
        'https://github.com/libsdl-org/SDL/releases/download/release-$(version)/SDL3-$(version).zip'
    ],
    github => 'https://github.com/libsdl-org/SDL.git'
);
#
for my ( $v, $sha )(
    '3.5.2'  => '0facef0c3e32161e71c14e353ed6367c9e7698e7340880865b400c5619a3a261',    # pre-release for 3.6.x
    '3.4.22' => 'a1835e60125cce9a84ebc6f8cc45895b548d6d4303ff6a35567440b21d3d0fe8',
    '3.4.20' => '9850235fa6c9e99631dbe6f30dd620e4fba2e9c879b551a8c479e505e9e3f617',
    '3.4.16' => '5f399fdfbc040169ef4418a3cb99ccc5a0641681f7ccc1da66eeec3c97fa4076',
    '3.4.12' => '3d4de8967a49c0451e775a0c1e9022092c19fdef41ba38a83fcf031c5a6496e2',
    '3.4.4'  => '6bd4fbb665f77899a488b381c5b6e9681fc57c60b669738f985fea714f3456c5',
    '3.4.2'  => '4954d436c95c42aa258d4eb3fb95f8ecc5d7a3dc411f0f41ac2692d34b9b9e9c',
    '3.4.0'  => '9ac2debb493e0d3e13dbd2729fb91f4bfeb00a0f4dff5e04b73cc9bac276b38d',
    '3.2.28' => '24a30069af514a6c6b773bdc8ccca8b321661b251381acc1daeebf8c8f4a109a',
    '3.2.26' => '739356eef1192fff9d641c320a8f5ef4a10506b8927def4b9ceb764c7e947369',
    '3.2.22' => '3d60068b1e5c83c66bb14c325dfef46f8fcc380735b4591de6f5e7b9738929d1',
    '3.2.16' => '0cc7430fb827c1f843e31b8b26ba7f083b1eeb8f6315a65d3744fd4d25b6c373',
    '3.2.14' => '46a17d3ea71fe2580a7f43ca7da286c5b9106dd761e2fd5533bb113e5d86b633',
    '3.2.10' => '01d9ab20fc071b076be91df5396b464b4ef159e93b2b2addda1cc36750fc1f29',
    '3.2.8'  => '7f8ff5c8246db4145301bc122601a5f8cef25ee2c326eddb3e88668849c61ddf',
    '3.2.6'  => '665e5aa2a613affe099a38d61257ecc5ef4bf38b109d915147aa8b005399d68a',
    '3.2.2'  => '58d8adc7068d38923f918e0bdaa9c4948f93d9ba204fe4de8cc6eaaf77ad6f82',
    '3.2.0'  => 'abe7114fa42edcc8097856787fa5d37f256d97e365b71368b60764fe7c10e4f8'
) {
    add_version "archive:$v" => $sha;
    add_version "github:$v"  => "release-$v";
}
#
add_patches '3.4.0', 'patches/3.4.0/fix-ios.patch', 'feffa146aa825f97fc431f115f3990a7a0ad0214d05a9765f2cfbd3633465bf8';
#
add_configs shared         => { type => 'bool', default => sub ($ctx) { $ctx->abi->is_shared }, description => 'Build shared library' };
add_configs x11            => { type => 'bool', default => true, description => 'Enables X11 support' };
add_configs x11_shared     => { type => 'bool', default => true, description => 'Dynamically load X11 support' };
add_configs wayland        => { type => 'bool', default => undef, description => 'Enables Wayland support' };
add_configs wayland_shared => { type => 'bool', default => true,  description => 'Dynamically load Wayland support' };
add_configs threads        => { type => 'bool', default => false, description => 'Enables pthread support' };
#
add_tool_deps 'cmake';
add_recommends 'egl-headers', 'opengl-headers', when => sub ($ctx) { !$ctx->is_wasm };
#
add_cxflags '-sUSE_SDL=0', when => { plat => 'wasm' };
#
my sub _is_unix_desktop ($ctx) {
    return $ctx->is_plat(qw[linux bsd cygwin]) || ( $ctx->is_cross && !$ctx->is_windows && !$ctx->is_apple && !$ctx->is_android && !$ctx->is_wasm );
}
#
on_check sub ($ctx) { };
#
on_load sub ($ctx) {
    if ( $ctx->is_plat(qw[linux android]) || ( $ctx->is_cross && !$ctx->is_windows && !$ctx->is_apple && !$ctx->is_wasm ) ) {
        if ( !defined( $ctx->option('wayland') ) && !$ctx->is_cross ) {
            $ctx->config_set( 'wayland', true );
        }
    }
    if ( $ctx->is_wasm && $ctx->option('threads') ) {
        $ctx->add_cxflags( '-pthread', '-matomics', '-mbulk-memory' );
        $ctx->add_ldflags('-pthread');
    }
    if ( $ctx->is_windows ) {
        $ctx->add_requires_tool('ninja');
        $ctx->set_policy( 'package.cmake_generator.ninja', true );
    }
    if ( _is_unix_desktop($ctx) && $ctx->option('x11') ) {
        my @deplibs  = qw[libx11 libxrandr libxrender libxinerama libxcursor libxi libxfixes libxext];
        my @dep_opts = $ctx->option('x11_shared') ? ( private => true, configs => { shared => true } ) : ();
        for my $lib (@deplibs) {
            $ctx->add_requires( $lib, @dep_opts );
        }

        # Note: xrepo also lists libxss (XScrnSaver) / xorgproto; use recommends if optional on your distro/xenofilexenofiles
        $ctx->add_recommends( 'libxss', @dep_opts );
    }
    if ( _is_unix_desktop($ctx) && $ctx->option('wayland') ) {
        if ( $ctx->option('wayland_shared') ) {
            $ctx->add_requires( 'wayland', private => true, configs => { shared => true } );
        }
        else {
            $ctx->add_requires('wayland');
        }
    }
    if ( $ctx->is_static ) {
        if ( $ctx->is_plat(qw[windows mingw]) ) {
            $ctx->add_syslinks(qw[user32 gdi32 winmm imm32 ole32 oleaut32 version uuid advapi32 setupapi shell32]);
        }
        elsif ( $ctx->is_plat(qw[linux bsd]) ) {
            $ctx->add_syslinks(qw[pthread dl]);
            $ctx->add_syslinks('usbhid') if $ctx->is_bsd;
        }
        elsif ( $ctx->is_android ) {
            $ctx->add_syslinks(qw[dl log android GLESv1_CM GLESv2 OpenSLES]);
        }
        elsif ( $ctx->is_plat(qw[iphoneos macosx]) ) {
            $ctx->add_frameworks(
                qw[AudioToolbox AVFoundation CoreAudio CoreHaptics CoreMedia CoreVideo Foundation GameController Metal QuartzCore CoreFoundation UniformTypeIdentifiers]
            );
            $ctx->add_syslinks('iconv');
            if ( $ctx->is_plat('macosx') ) {
                $ctx->add_frameworks(qw[Cocoa Carbon ForceFeedback IOKit]);
            }
            else {
                $ctx->add_frameworks(qw[CoreBluetooth CoreGraphics CoreMotion OpenGLES UIKit]);
            }
        }
    }
};
#
on_install sub ($ctx) {
    my @configs = (
        '-DCMAKE_BUILD_TYPE=' . ( $ctx->is_debug ? 'Debug' : 'Release' ), '-DBUILD_SHARED_LIBS=' . ( $ctx->is_shared ? 'ON' : 'OFF' ),
        '-DSDL_TEST_LIBRARY=OFF',                                         '-DSDL_EXAMPLES=OFF'
    );
    if ( _is_unix_desktop($ctx) ) {
        push @configs, '-DSDL_X11=' . ( $ctx->option('x11') ? 'ON' : 'OFF' ), '-DSDL_X11_SHARED=' . ( $ctx->option('x11_shared') ? 'ON' : 'OFF' ),
            '-DSDL_X11_XTEST=OFF', '-DSDL_X11_XSCRNSAVER=OFF', '-DSDL_WAYLAND=' . ( $ctx->option('wayland') ? 'ON' : 'OFF' ),
            '-DSDL_WAYLAND_SHARED=' . ( $ctx->option('wayland_shared') ? 'ON' : 'OFF' );
    }
    if ( $ctx->is_wasm && $ctx->option('threads') ) {
        push @configs, '-DSDL_PTHREADS=ON';
    }
    my @cflags;
    my @packagedeps;
    push @packagedeps, qw[egl-headers opengl-headers] unless $ctx->is_wasm;
    if ( _is_unix_desktop($ctx) ) {
        if ( $ctx->option('x11') ) {
            push @packagedeps, qw[libxcursor libxext libxfixes libxcb libx11 libxrandr libxrender libxi libxss xorgproto];
        }
        if ( $ctx->option('wayland') ) {
            push @packagedeps, 'wayland';
        }
    }
    elsif ( $ctx->is_wasm ) {

        # Emscripten enables USE_SDL by default which conflicts with SDL3 headers
        push @cflags, '-sUSE_SDL=0';
    }
    my @includedirs;
    for my $depname (@packagedeps) {
        my $dep = $ctx->dep($depname) // next;
        push @includedirs, $dep->include_dirs;
    }
    @includedirs = Xeno::Util::dedup_first(@includedirs);
    if (@includedirs) {
        push @configs, '-DCMAKE_INCLUDE_PATH=' . join( ';', @includedirs );
        push @cflags,  map { Xeno::Util::quote_flag("-I$_") } @includedirs;
    }
    if ( $ctx->is_plat('cygwin') ) {
        $ctx->replace_in_file(
            'include/SDL3/SDL_thread.h',                                        'defined(SDL_PLATFORM_WINDOWS)',
            '(defined(SDL_PLATFORM_WINDOWS) && !defined(SDL_PLATFORM_CYGWIN))', plain => true
        );
        $ctx->replace_in_file( 'cmake/macros.cmake', 'if(WIN32 OR OS2)', 'if(WIN32 OR OS2 OR CYGWIN)', plain => true );
        $ctx->replace_in_file(
            'src/video/SDL_egl.c', '#define DEFAULT_OGL_ES "libGLESv1_CM.so"', <<~'C',
                    #define DEFAULT_OGL_ES "libGLESv1_CM.so"
                    #elif defined(SDL_PLATFORM_CYGWIN)
                    #define DEFAULT_OGL "cygGL-1.dll"
                    #define DEFAULT_EGL "cygEGL-1.dll"
                    #define DEFAULT_OGL_ES2 "cygGLESv2-2.dll"
                    #define DEFAULT_OGL_ES_PVR "cygGLES_CM-1.dll"
                    #define DEFAULT_OGL_ES "cygGLESv1_CM-1.dll"
                    C
            plain => true
        );
        $ctx->replace_in_file(
            'src/video/x11/SDL_x11opengl.c', '#define DEFAULT_OPENGL "/opt/X11/lib/libGL.1.dylib"', <<~'C',
                    #define DEFAULT_OPENGL "/opt/X11/lib/libGL.1.dylib"
                    #elif defined(SDL_PLATFORM_CYGWIN)
                    #define DEFAULT_OPENGL "cygGL-1.dll"
                    C
            plain => true
        );
        push @configs, '-DSDL_ALSA=OFF', '-DSDL_HIDAPI=OFF';
    }
    $ctx->cmake_install( \@configs, ( @cflags ? ( cflags => \@cflags ) : () ) );
};
#
on_test sub ($ctx) {
    $ctx->check_cxxsnippets(
        <<'CPP',
#include <SDL3/SDL.h>
int main(int argc, char **argv) {
    SDL_Init(0);
    SDL_Quit();
    return 0;
}
CPP
        link => 1
    );
};
