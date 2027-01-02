use Encode;
use File::Spec;
use Xeno::Util;
use Xeno::Version;
use xenofile;
#
name 'zydis';
homepage 'https://zydis.re';
description 'Fast and lightweight x86/x86-64 disassembler and code generation library';
license 'MIT';
#
add_urls 'https://github.com/zyantific/zydis/archive/refs/tags/$(version).tar.gz', alias => 'archive';
add_urls 'https://github.com/zyantific/zydis.git', alias => 'github', submodules => false;
#
add_versions
    'archive:v4.1.1' => '45c6d4d499a1cc80780f7834747c637509777c01dca1e98c5e7c0bfaccdb1514',
    'archive:v4.1.0' => '31f23de8abb4cc2efa0fd0e827bbabcaa0f3d00fcaed8598e05295ba7b3806ad',
    'archive:v4.0.0' => '14e991fd97b021e15c77a4726a0ae8a4196d6521ab505acb5c51fc2f9be9530a',
    'archive:v3.2.1' => '349a2d27270e54499b427051dd45f7b6064811b615588414b096cdeeaeb730ad';
#
add_patches 'v3.2.1', 'patches/v3.2.1/cmake.patch', '8464810921f507206b8c21618a20de0f5b96cbef7656ebc549079f941f8718fc';
#
add_configs 'tools',     description => 'Build tools.',                                default => false, type => 'bool';
add_configs 'decoder',   description => 'Enable instruction decoding functionality',   default => true,  type => 'bool';
add_configs 'encoder',   description => 'Enable instruction encoding functionality',   default => true,  type => 'bool';
add_configs 'formatter', description => 'Enable instruction formatting functionality', default => true,  type => 'bool';
add_configs 'avx512',    description => 'Enable support for AVX-512 instructions',     default => true,  type => 'bool';
add_configs 'knc',       description => 'Enable support for KNC instructions',         default => true,  type => 'bool';
add_configs 'segment',   description => 'Enable instruction segment API',              default => true,  type => 'bool';
#
add_tool_deps 'cmake';
#
on_check sub ($ctx) {
    die "zydis does not support wasm or iphoneos\n" if $ctx->is_plat( 'wasm', 'iphoneos' );
};
#
on_load sub ($ctx) {
    my %zycore_c_vers = ( 'v4.1.1' => 'v1.5.2', 'v4.1.0' => 'v1.5.0', 'v4.0.0' => 'v1.4.0', 'v3.2.1' => 'v1.1.0' );
    my $zycore_ver    = defined( $ctx->version ) ? $zycore_c_vers{ $ctx->version } : undef;
    $ctx->add_requires( defined $zycore_ver ? "zycore-c\@$zycore_ver" : 'zycore-c' );
    #
    if ( $ctx->is_android ) {
        $ctx->add_patches( '4.0.0', 'patches/v4.0.0/cmake.patch', '061b2286e8e96178294f8b25e0c570bf65f8739848ea1de57dd36be710001da4' );
        $ctx->add_patches( '4.1.0', 'patches/v4.1.0/cmake.patch', '68f0b5d8e043503f26be441cf2f920a215cf1eb1b59205933c3653468f3ccd94' );
    }
    #
    $ctx->add_defines('ZYDIS_STATIC_BUILD') unless $ctx->is_shared;
};
#
on_install sub ($ctx) {
    my $ver = $ctx->version;
    if ( defined $ver && $ver ne '' ) {
        if ( $ctx->is_mingw && Xeno::Version::compare( $ver, '3.2.1' ) >= 0 && Xeno::Version::compare( $ver, '4.1.0' ) <= 0 ) {
            my $rc_path = File::Spec->catfile( $ctx->src_dir, 'resources', 'VersionInfo.rc' );
            if ( -f $rc_path ) {
                my $txt = Encode::decode( 'UTF-16LE', Xeno::Util::read_bytes($rc_path) );
                $txt =~ s/\A\x{FEFF}//;
                Xeno::Util::write_text( $rc_path, $txt );
            }
        }
        elsif ( $ctx->is_darwin ) {
            if ( Xeno::Version::compare( $ver, '3.2.1' ) == 0 ) {
                $ctx->replace_in_file( 'include/Zydis/ShortString.h', '#pragma pack(push, 1)', '', plain => true );
                $ctx->replace_in_file( 'include/Zydis/ShortString.h', '#pragma pack(pop)',     '', plain => true );
            }
            elsif ( Xeno::Version::compare( $ver, '4.0.0' ) == 0 ) {
                $ctx->replace_in_file( 'include/Zydis/ShortString.h', '#   pragma pack(push, 1)', '', plain => true );
                $ctx->replace_in_file( 'include/Zydis/ShortString.h', '#   pragma pack(pop)',     '', plain => true );
            }
        }
        #
        if ( Xeno::Version::compare( $ver, '4.1.0' ) >= 0 ) {
            $ctx->replace_in_file( 'CMakeLists.txt', 'set(ZYDIS_ROOT_PROJECT ON)', '', plain => true );
        }
    }
    #
    my @configs = (
        '-DZYDIS_BUILD_EXAMPLES=OFF', '-DZYDIS_BUILD_TESTS=OFF',
        '-DZYAN_SYSTEM_ZYCORE=ON', '-DCMAKE_BUILD_TYPE=' . ( $ctx->is_debug ? 'Debug' : 'Release' ),
        '-DZYDIS_BUILD_SHARED_LIB=' . ( $ctx->is_shared ? 'ON' : 'OFF' ), '-DZYDIS_BUILD_TOOLS=' . ( $ctx->option('tools') ? 'ON' : 'OFF' )
    );
    #
    for my $feat (qw[DECODER ENCODER FORMATTER AVX512 KNC SEGMENT]) {
        if ( $ctx->option( lc $feat ) ) {
            push @configs, "-DZYDIS_FEATURE_$feat=ON";
        }
        else {
            push @configs, "-DZYDIS_FEATURE_$feat=OFF";
            $ctx->add_defines("ZYDIS_DISABLE_$feat");
        }
    }
    #
    $ctx->cmake_install( \@configs );
};
#
on_test sub ($ctx) {
    die "ZydisDecoderInit test failed\n" unless $ctx->has_cfuncs( 'ZydisDecoderInit', includes => 'Zydis/Zydis.h' );
};
