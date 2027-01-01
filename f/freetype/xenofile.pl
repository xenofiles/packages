use File::Spec    ();
use Xeno::Version ();
use xenofile;
#
name 'freetype';
homepage 'https://www.freetype.org';
description 'A freely available software library to render fonts.';
license 'BSD';    # FreeType License (FTL) is a BSD-style license
#
add_urls 'https://downloads.sourceforge.net/project/freetype/freetype2/$(version)/freetype-$(version).tar.gz',
    'https://download.savannah.gnu.org/releases/freetype/freetype-$(version).tar.gz', alias => 'archive';
add_urls 'https://gitlab.freedesktop.org/freetype/freetype.git', 'https://github.com/freetype/freetype.git', alias => 'git';
#
add_versions
    'archive:2.14.1' => '174d9e53402e1bf9ec7277e22ec199ba3e55a6be2c0740cb18c0ee9850fc8c34',
    'archive:2.13.3' => '5c3a8e78f7b24c20b25b54ee575d6daa40007a5f4eea2845861c3409b3021747',
    'archive:2.13.1' => '0b109c59914f25b4411a8de2a506fdd18fa8457eb86eca6c7b15c19110a92fa5',
    'archive:2.13.0' => 'a7aca0e532a276ea8d85bd31149f0a74c33d19c8d287116ef8f5f8357b4f1f80',
    'archive:2.12.1' => 'efe71fd4b8246f1b0b1b9bfca13cfff1c9ad85930340c27df469733bbb620938',
    'archive:2.11.1' => 'f8db94d307e9c54961b39a1cc799a67d46681480696ed72ecf78d4473770f09b',
    'archive:2.11.0' => 'a45c6b403413abd5706f3582f04c8339d26397c4304b78fa552f2215df64101f',
    'archive:2.10.4' => '5eab795ebb23ac77001cfb68b7d4d50b5d6c7469247b0b01b2c953269f658dac',
    'archive:2.9.1'  => 'ec391504e55498adceb30baceebd147a6e963f636eb617424bcfc47a169898ce';
#
add_versions 'git:2.14.1' => 'VER-2-14-1';
add_versions 'git:2.13.3' => 'VER-2-13-3';
add_versions 'git:2.13.1' => 'VER-2-13-1';
add_versions 'git:2.13.0' => 'VER-2-13-0';
add_versions 'git:2.12.1' => 'VER-2-12-1';
add_versions 'git:2.12.0' => 'VER-2-12-0';
add_versions 'git:2.11.1' => 'VER-2-11-1';
add_versions 'git:2.11.0' => 'VER-2-11-0';
add_versions 'git:2.10.4' => 'VER-2-10-4';
add_versions 'git:2.9.1'  => 'VER-2-9-1';
#
add_patches '2.11.0', 'patches/2.11.0/writing_system.patch', '3172cf1e50501fc7455d9bb04ef4d5bb35b9712bb635f217f90ae6b2f7532eef';
#
add_extsources 'pkgconfig::freetype2', when => sub ($ctx) { !$ctx->is_subhost('windows') };
add_extsources 'pacman::freetype',     when => { plat => 'mingw', subhost => 'msys' };
add_extsources 'pacman::freetype2',    'apt::libfreetype-dev', when => { plat => 'linux' };
add_extsources 'brew::freetype',       when => { plat => 'macosx' };
#
add_configs 'bzip2',    description => 'Support bzip2 compressed fonts',                          default => false, type => 'bool';
add_configs 'png',      description => 'Support PNG compressed OpenType embedded bitmaps',        default => false, type => 'bool';
add_configs 'woff2',    description => 'Use Brotli library to support decompressing WOFF2 fonts', default => false, type => 'bool';
add_configs 'zlib',     description => 'Support reading gzip-compressed font files',              default => true,  type => 'bool';
add_configs 'harfbuzz', description => 'Support harfbuzz',                                        default => false, type => 'bool';
add_configs 'shared',
    description => 'Build shared library.',
    default     => false,
    type        => 'bool',
    readonly    => true,
    when        => { plat => 'wasm' };
#
add_tool_deps 'cmake';
add_tool_deps 'pkgconf', when => { plat => [ 'windows', 'mingw' ], subhost => 'windows' };
#
add_includedirs 'include/freetype2';
#
on_load sub ($ctx) {
    $ctx->add_requires('bzip2')                                        if $ctx->option('bzip2');
    $ctx->add_requires('zlib')                                         if $ctx->option('zlib');
    $ctx->add_requires('libpng')                                       if $ctx->option('png');
    $ctx->add_requires('brotli')                                       if $ctx->option('woff2');
    $ctx->add_requires( 'harfbuzz', configs => { freetype => false } ) if $ctx->option('harfbuzz');
};
#
on_install sub ($ctx) {
    my @configs = (
        '-DCMAKE_INSTALL_LIBDIR=lib',
        '-DCMAKE_BUILD_TYPE=' .  ( $ctx->is_debug  ? 'Debug' : 'Release' ),
        '-DBUILD_SHARED_LIBS=' . ( $ctx->is_shared ? 'ON'    : 'OFF' )
    );
    my $is_ge_2_11_1 = Xeno::Version::compare( $ctx->version, '2.11.1' ) >= 0;
    #
    my $add_dep = sub (%opt) {
        if ( $ctx->option( $opt{conf} ) ) {
            push @configs, ( $is_ge_2_11_1 ? "-DFT_REQUIRE_$opt{cmakewith}=ON" : "-DFT_WITH_$opt{cmakewith}=ON" );
            my $lib = $ctx->dep( $opt{pkg} // $opt{conf} );
            if ( defined $lib && !$lib->is_system ) {
                my @inc = $lib->include_dirs;
                if (@inc) {
                    my @inc_confs
                        = ref( $opt{cmakeinclude} ) eq 'ARRAY' ? $opt{cmakeinclude}->@* : ( $opt{cmakeinclude} // "$opt{cmakewith}_INCLUDE_DIRS" );
                    push @configs, "-D$_=" . join( ';', @inc ) for @inc_confs;
                }

                # Exclude .dll files (see xmake-repo PR #8155)
                my @libfiles = grep { !/\.dll\z/i } ( $lib->static_libs, $lib->shared_libs );
                if (@libfiles) {
                    my @lib_confs = ref( $opt{cmakelib} ) eq 'ARRAY' ? $opt{cmakelib}->@* : ( $opt{cmakelib} // "$opt{cmakewith}_LIBRARIES" );
                    push @configs, "-D$_=" . join( ';', @libfiles ) for @lib_confs;
                }
            }
        }
        else {
            my $disable = $opt{cmakedisable} // $opt{cmakewith};
            push @configs, ( $is_ge_2_11_1 ? "-DFT_DISABLE_$opt{cmakewith}=ON" : "-DCMAKE_DISABLE_FIND_PACKAGE_$disable=ON" );
        }
    };
    #
    $add_dep->(
        conf         => 'bzip2',
        cmakewith    => 'BZIP2',
        cmakedisable => 'BZip2',
        cmakeinclude => 'BZIP2_INCLUDE_DIR',
        cmakelib     => [ 'BZIP2_LIBRARIES', 'BZIP2_LIBRARY' ]
    );
    $add_dep->( conf => 'png', pkg => 'libpng', cmakewith => 'PNG', cmakeinclude => 'PNG_PNG_INCLUDE_DIR', cmakelib => 'PNG_LIBRARY' );
    $add_dep->(
        conf         => 'woff2',
        pkg          => 'brotli',
        cmakewith    => 'BROTLI',
        cmakedisable => 'BrotliDec',
        cmakeinclude => 'BROTLIDEC_INCLUDE_DIRS',
        cmakelib     => 'BROTLIDEC_LIBRARIES'
    );
    $add_dep->( conf => 'zlib', cmakewith => 'ZLIB', cmakeinclude => 'ZLIB_INCLUDE_DIR', cmakelib => 'ZLIB_LIBRARY' );
    $add_dep->(
        conf         => 'harfbuzz',
        pkg          => 'harfbuzz',
        cmakewith    => 'HARFBUZZ',
        cmakedisable => 'HarfBuzz',
        cmakeinclude => 'HarfBuzz_INCLUDE_DIR',
        cmakelib     => 'HarfBuzz_LIBRARY'
    );
    #
    $ctx->cmake_install( \@configs );
    #
    if ( $ctx->is_windows && $ctx->is_debug ) {
        my $pc_file = File::Spec->catfile( $ctx->stage_dir, 'lib', 'pkgconfig', 'freetype2.pc' );
        $ctx->replace_in_file( $pc_file, qr/-lfreetype(\r?\n)/, '-lfreetyped$1' ) if -f $pc_file;
    }
};
#
on_test sub ($ctx) {
    die "FT_Init_FreeType test failed\n" unless $ctx->has_cfuncs( 'FT_Init_FreeType', includes => [ 'ft2build.h', 'freetype/freetype.h' ] );
};
