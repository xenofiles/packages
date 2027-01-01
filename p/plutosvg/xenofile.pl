use File::Copy ();
use File::Spec ();
use xenofile;
#
name 'plutosvg';
homepage 'https://github.com/sammycage/plutosvg';
description 'Tiny SVG rendering library in C';
license 'MIT';
#
add_urls 'https://github.com/sammycage/plutosvg/archive/refs/tags/$(version).tar.gz', 'https://github.com/sammycage/plutosvg.git';
#
add_versions
    'v0.0.8' => '49d5cfe772d3aa10cd4879f2f6e189f5083c08e4c8ea01bf3d5b87c97dfca7d2',
    'v0.0.7' => '78561b571ac224030cdc450ca2986b4de915c2ba7616004a6d71a379bffd15f3',
    'v0.0.6' => '01f8aee511bd587a602a166642a96522cc9522efd1e38c2d00e4fbc0aa22d7a0',
    'v0.0.5' => 'b82fa5e361d841a8c1c3471060d9b87148169d5401592c23be5084cfb3b825b5',
    'v0.0.4' => '1fd07a15f701a045afa8cb3d2709709180b0d27edbb8f366322c74084684d215',
    'v0.0.3' => 'ff44d903aa5faf751624ce797e42375e1f71381b532642b162a7c4e220e9cb97',
    'v0.0.2' => '92f9e74d5b50f485c73192791e3f755023d1573e3e009adf8c7f837e4b318e82';
#
add_tool_deps 'cmake';
add_deps 'plutovg';
#
add_includedirs 'include', 'include/plutosvg';
#
on_load sub ($ctx) {
    $ctx->add_defines('PLUTOSVG_BUILD_STATIC') unless $ctx->is_shared;
};
#
on_install sub ($ctx) {
    $ctx->replace_in_file( 'CMakeLists.txt', 'FetchContent_MakeAvailable(plutovg)', 'find_package(plutovg)', plain => true );
    #
    my @configs = (
        '-DPLUTOSVG_BUILD_EXAMPLES=OFF',
        '-DCMAKE_BUILD_TYPE=' .  ( $ctx->is_debug  ? 'Debug' : 'Release' ),
        '-DBUILD_SHARED_LIBS=' . ( $ctx->is_shared ? 'ON'    : 'OFF' )
    );
    $ctx->cmake_install( \@configs );
    #
    if ( $ctx->is_windows && $ctx->is_debug ) {
        my $pdb = File::Spec->catfile( $ctx->build_dir, 'plutosvg.pdb' );
        my $dir = File::Spec->catdir( $ctx->stage_dir, ( $ctx->is_shared ? 'bin' : 'lib' ) );
        File::Copy::copy( $pdb, File::Spec->catfile( $dir, 'plutosvg.pdb' ) ) if -f $pdb && -d $dir;
    }
};
#
on_test sub ($ctx) {
    die "plutosvg_document_load_from_file test failed\n"
        unless $ctx->has_cfuncs( 'plutosvg_document_load_from_file', includes => 'plutosvg/plutosvg.h' );
};
