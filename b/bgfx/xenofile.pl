use v5.40;
use File::Spec;
use xenofile;
#
name 'bgfx';
homepage 'https://bkaradzic.github.io/bgfx/';
description 'Cross-platform, graphics API agnostic rendering library';
license 'BSD-2-Clause';
#
my %RESOURCES = (
    '7816' => { bx => '51f25ba638b9cb35eb2ac078f842a4bed0746d56', bimg => '8355d36befc90c1db82fca8e54f38bfb7eeb3530' },
    '8203' => { bx => 'b9501348c596b68e5e655a8308df5c55f61ecd80', bimg => '663f724186e26caf46494e389ed82409106205fb' },
    '8674' => { bx => '67dfdf34f642a4a807b75eb600f82f4f04027963', bimg => '964a5b85483cdf59a30dc006e9bd8bbdde6cb2be' },
    '8752' => { bx => '0ec634e8fdf8c810f9911c686a8158088ae25379', bimg => '61a7e9ebe7e33c821cf80b0542dcf23088446f5b' },
    '9392' => { bx => '43bfe2940275ef7fa5bc362814883d5252715122', bimg => '3b4baab0128ac499c5c3bc37202781bf54084049' }
);
add_urls 'https://github.com/bkaradzic/bgfx.git';
add_versions
    '7816' => '5ecddbf4d51e2dda2a56ae8cafef4810e3a45d87',
    '8203' => '484a5f0c25b53584a6b7fce0702a6bb580072d81',
    '8674' => 'f42134876038027667ef7e47c9a612dca1051ef2',
    '8752' => '61c770b0f5f57cf10547107974099e604358bf69',
    '9392' => '34deeda1094ade66bc48215d3a276e7cce547c0c';
#
add_syslinks qw[user32 gdi32 psapi], when => { plat => 'windows' };
add_syslinks qw[GL pthread dl],      when => { plat => 'linux' };
add_frameworks qw[Metal QuartzCore Cocoa IOKit VideoToolbox CoreMedia CoreVideo],                 when => { plat => 'macosx' };
add_frameworks qw[OpenGLES CoreGraphics Metal QuartzCore UIKit VideoToolbox CoreMedia CoreVideo], when => { plat => 'iphoneos' };
add_tool_deps 'genie';
#
on_check sub ($ctx) {
    die "bgfx is unsupported on " . $ctx->plat . "\n" unless $ctx->is_msvc || $ctx->is_plat(qw[macosx linux iphoneos]);
    die "bgfx 9392 is unsupported on linux arm\n" if $ctx->version eq '9392' && $ctx->is_linux && $ctx->is_arch(qw[a32 a64]);
};
#
on_load sub ($ctx) {
    $ctx->add_requires('libx11') if $ctx->is_linux;
    my $suffix = $ctx->is_debug ? 'Debug' : 'Release';
    $ctx->add_links( map { $_ . $suffix } qw[bgfx bimg bx] );
    $ctx->add_defines( 'BX_CONFIG_DEBUG=' . ( $ctx->is_debug ? 1 : 0 ) );
    if ( $ctx->is_windows ) {
        $ctx->add_include_dirs( 'include', 'include/compat/msvc' );
        $ctx->add_cxxflags('/Zc:__cplusplus') if $ctx->is_msvc;
    }
    $ctx->add_pathenv( PATH => 'bin' );
};
#
on_download sub ($ctx) {
    require Xeno::Fetch;
    my $f   = Xeno::Fetch->new;
    my $ver = $ctx->version;
    $f->checkout_git( 'https://github.com/bkaradzic/bgfx.git', $ctx->src_dir, ref => $ctx->source->{ref} );
    my $res = $RESOURCES{$ver} // die "Missing bx/bimg resource commits for bgfx $ver\n";
    $f->checkout_git( 'https://github.com/bkaradzic/bx.git',   File::Spec->catdir( $ctx->src_dir, 'bx' ),   ref => $res->{bx} );
    $f->checkout_git( 'https://github.com/bkaradzic/bimg.git', File::Spec->catdir( $ctx->src_dir, 'bimg' ), ref => $res->{bimg} );
};
#
on_install sub ($ctx) {
    my $bxdir   = File::Spec->catdir( $ctx->src_dir,   'bx' );
    my $bimgdir = File::Spec->catdir( $ctx->src_dir,   'bimg' );
    my $inc_dst = File::Spec->catdir( $ctx->stage_dir, 'include' );
    Xeno::Util::copy_tree( File::Spec->catdir( $ctx->src_dir, 'include', 'bgfx' ), File::Spec->catdir( $inc_dst, 'bgfx' ) );
    Xeno::Util::copy_tree( File::Spec->catdir( $bxdir,   'include' ), $inc_dst );
    Xeno::Util::copy_tree( File::Spec->catdir( $bimgdir, 'include' ), $inc_dst );
    $ctx->set_env( 'BX_DIR',   $bxdir );
    $ctx->set_env( 'BIMG_DIR', $bimgdir );
    my $genie = $ctx->tool_bin('genie') // ( $ctx->is_windows ? 'genie.exe' : 'genie' );
    my @args;
    push @args, '--with-tools'      if $ctx->is_plat(qw[windows macosx linux]);
    push @args, '--with-shared-lib' if $ctx->is_shared;
    my $mode = $ctx->is_debug ? 'Debug' : 'Release';
    my ( $target, $cfg_dir, $cfg_arg );

    if ( $ctx->is_apple ) {
        $target  = $ctx->is_plat('iphoneos') ? 'ios-arm64' : ( $ctx->is_arch('x64') ? 'osx-x64' : 'osx-arm64' );
        $cfg_dir = ".build/projects/gmake-$target";
        $cfg_arg = 'config=' . lc($mode);
        push @args, "--gcc=$target", ( $ctx->is_plat('macosx') ? ('--with-macos=15.0') : () );
    }
    else {
        $target  = 'linux' . ( $ctx->is_arch('x64') ? '64' : '32' ) . '_gcc';
        $cfg_dir = '.build/projects/gmake-linux';
        $cfg_arg = 'config=' . lc($mode) . ( $ctx->is_arch('x64') ? '64' : '32' );
        push @args, '--gcc=linux-gcc';
    }
    push @args, 'gmake', '-j' . $ctx->jobs;
    if ( Xeno::Version::compare( $ctx->version, '9392' ) >= 0 && $ctx->is_apple ) {
        $ctx->replace_in_file(
            '3rdparty/dawn/src/tint/lang/core/ir/transform/multiplanar_external_texture.cc',
            'using MultiplanarTexture = tint::transform::multiplanar::MultiplanarTexture;',
            "template <class... Ts>\noverloaded(Ts...) -> overloaded<Ts...>;\nusing MultiplanarTexture = tint::transform::multiplanar::MultiplanarTexture;",
            plain => true
        );
    }
    $ctx->run_src( $genie, @args );
    $cfg_dir = '.build/projects/gmake-linux-gcc' if $ctx->is_linux && -d File::Spec->catdir( $ctx->src_dir, '.build/projects/gmake-linux-gcc' );
    require Xeno::Tool::Make;
    Xeno::Tool::Make->new->build( $ctx, [ '-C', $cfg_dir, $cfg_arg ] );
    my $bin_out = File::Spec->catdir( $ctx->src_dir,   '.build', $target, 'bin' );
    my $lib_dst = File::Spec->catdir( $ctx->stage_dir, 'lib' );
    my $bin_dst = File::Spec->catdir( $ctx->stage_dir, 'bin' );
    File::Path::make_path( $lib_dst, $bin_dst );

    if ( opendir my $dh, $bin_out ) {
        for my $f ( sort readdir $dh ) {
            my $p = File::Spec->catfile( $bin_out, $f );
            next unless -f $p;
            if ( $f =~ /\.(?:a|so(?:\..*)?|dylib)\z/ ) {
                File::Copy::copy( $p, File::Spec->catfile( $lib_dst, $f ) ) unless $f =~ /example/;
            }
            elsif ( $f !~ /\./ ) {
                File::Copy::copy( $p, File::Spec->catfile( $bin_dst, $f ) );
                chmod 0755, File::Spec->catfile( $bin_dst, $f );
            }
        }
        closedir $dh;
    }
};
#
on_test sub ($ctx) {
    my $ok = eval {
        $ctx->check_cxxsnippets( "#include <bgfx/bgfx.h>\nint main(void) { bgfx::Init init; bgfx::init(init); return 0; }\n",
            cxxflags => ['-std=c++17'] );
    } || eval { $ctx->check_cxxsnippets( "#include <bgfx/bgfx.h>\nint main(void) { bgfx::init(); return 0; }\n", cxxflags => ['-std=c++17'] ); };
    die "bgfx test failed\n" unless $ok;
};
