use xenofile;
#
name 'libsdl3_ttf';
homepage 'https://github.com/libsdl-org/SDL_ttf/';
description 'Simple DirectMedia Layer text rendering library';
license 'zlib';
#
add_extsources 'pacman::sdl3-ttf', when => { plat => 'mingw', subhost => 'msys' };
add_extsources 'pacman::sdl3_ttf', 'apt::libsdl3-ttf-dev', when => { plat => 'linux' };
add_extsources 'brew::sdl3_ttf',   when => { plat => 'macosx' };
#
add_urls 'https://www.libsdl.org/projects/SDL_ttf/release/SDL3_ttf-$(version).zip',
    'https://github.com/libsdl-org/SDL_ttf/releases/download/release-$(version)/SDL3_ttf-$(version).zip', alias => 'archive';
add_urls 'https://github.com/libsdl-org/SDL_ttf.git', alias => 'github', submodules => false;
#
add_versions 'archive:3.2.2' => 'd38c2078630e015777aafa1a1ce627df4323114a920c313274346c372ba0d19d';
add_versions 'archive:3.2.0' => 'ea75fa02ab328cccdff8bf36d2ec891e445e94fa301cd0ef34c662e24d30b704';
#
add_versions 'github:3.2.2' => 'release-3.2.2';
add_versions 'github:3.2.0' => 'release-3.2.0';
#
add_tool_deps 'cmake';
add_deps 'freetype';
#
add_configs 'harfbuzz', description => 'Use harfbuzz to improve text shaping', default => false, type => 'bool';
add_configs 'plutosvg', description => 'Use plutosvg for color emoji support', default => false, type => 'bool';
add_configs 'shared',
    description => 'Build shared library.',
    default     => false,
    type        => 'bool',
    readonly    => true,
    when        => { plat => 'wasm' };
#
set_policy 'platform.longpaths', true, when => { subhost => 'windows' };
#
on_check sub ($ctx) {
    if ( $ctx->is_android && $ctx->option('harfbuzz') ) {
        my $ndk = $ctx->ndk_version;
        if ( defined $ndk && $ndk =~ /(\d+)/ ) {
            die "package(libsdl3_ttf) dep(harfbuzz) require ndk version > 22\n" unless $1 > 22;
        }
    }
};
#
on_load sub ($ctx) {

    # libsdl3_ttf 3.2.0 requires libsdl3 >= 3.2.6
    $ctx->add_requires( 'libsdl3@>=3.2.6', configs => { shared => $ctx->is_shared } );
    $ctx->add_requires('harfbuzz')              if $ctx->option('harfbuzz');
    $ctx->add_requires( 'plutosvg', 'plutovg' ) if $ctx->option('plutosvg');
};
#
on_install sub ($ctx) {
    my @configs = (
        '-DSDLTTF_SAMPLES=OFF',
        '-DSDLTTF_VENDORED=OFF',
        '-DCMAKE_BUILD_TYPE=' .  ( $ctx->is_debug           ? 'Debug' : 'Release' ),
        '-DBUILD_SHARED_LIBS=' . ( $ctx->is_shared          ? 'ON'    : 'OFF' ),
        '-DSDLTTF_HARFBUZZ=' .   ( $ctx->option('harfbuzz') ? 'ON'    : 'OFF' ),
        '-DSDLTTF_PLUTOSVG=' .   ( $ctx->option('plutosvg') ? 'ON'    : 'OFF' )
    );
    #
    if ( my $freetype = $ctx->dep('freetype') ) {
        my @inc = $freetype->include_dirs;
        push @configs, '-DFREETYPE_INCLUDE_DIRS=' . join( ';', @inc ) if @inc;
        my @ft_libs = ( $freetype->static_libs, $freetype->shared_libs );
        push @configs, '-DFREETYPE_LIBRARY=' . $ft_libs[0] if @ft_libs;
        my $ft_shared = exists $freetype->options->{shared} ? !!$freetype->options->{shared} : ( scalar( $freetype->shared_libs ) > 0 );
        if ( !$ft_shared ) {
            my @dep_libfiles = map { ( $_->static_libs, $_->shared_libs ) } $ctx->library_deps('freetype');
            if (@dep_libfiles) {
                my $libraries = join( ' ', map {s{\\}{/}gr} @dep_libfiles );
                $ctx->replace_in_file(
                    'CMakeLists.txt',
                    'target_link_libraries(${sdl3_ttf_target_name} PRIVATE Freetype::Freetype)',
                    "target_link_libraries(\${sdl3_ttf_target_name} PRIVATE Freetype::Freetype $libraries)",
                    plain => true
                );
            }
        }
    }
    #
    $ctx->cmake_install( \@configs );
};
#
on_test sub ($ctx) {
    die "TTF_Init test failed\n" unless $ctx->has_cfuncs( 'TTF_Init', includes => 'SDL3_ttf/SDL_ttf.h' );
};
