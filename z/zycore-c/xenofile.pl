use Encode;
use File::Spec;
use Xeno::Util;
use Xeno::Version;
use xenofile;
#
name 'zycore-c';
homepage 'https://github.com/zyantific/zycore-c';
description 'Internal library providing platform independent types, macros and a fallback for environments without LibC.';
license 'MIT';
#
add_urls 'https://github.com/zyantific/zycore-c/archive/refs/tags/$(version).tar.gz', alias => 'archive';
add_urls 'https://github.com/zyantific/zycore-c.git',                                 alias => 'github';
#
add_versions
    'archive:v1.5.2' => '943f91eb9ab2a8cc01ab9f8b785e769a273502071e0ee8011cdfcaad93947cec',
    'archive:v1.5.0' => '68e287cb6c95a6dede810d1e4fb2aebf7a09473089570a847e9a2b115ff96ff4',
    'archive:v1.4.1' => '8f610917c4254a69ec7e0c63492e9d0be9d18f4bb8fe91a3ff6ebed917d1f0f8',
    'archive:v1.4.0' => 'b5ff45647c59be733e746c3a0d3c8d8a81f9e46f868af88e65b0e581b1171855',
    'archive:v1.3.0' => '547ed2902332b25e5a8eeb97d0fb268cb39c156bb04e70d66c28b25712b60346',
    'archive:v1.2.0' => '6389ecee0c8176de9d61d40f2d3801d2371012ba415dc899665de4949ca4b35d',
    'archive:v1.1.0' => 'b5496779b95206763980aad30db10e36a13a10ebaf2e74574cddf2ca744ad227',
    'archive:v1.0.0' => 'aa93d6da992953693754834c130ce193980b7d7137ea2d41c2c1f618c65e4545';
#
add_tool_deps 'cmake';
#
on_check sub ($ctx) {
    die "zycore-c does not support wasm\n" if $ctx->is_wasm;
};
#
on_install sub ($ctx) {
    my $ver = $ctx->version;
    if ( defined $ver && $ctx->is_mingw && Xeno::Version::compare( $ver, '1.1.0' ) >= 0 && Xeno::Version::compare( $ver, '1.2.0' ) <= 0 ) {
        my $rc_path = File::Spec->catfile( $ctx->src_dir, 'resources', 'VersionInfo.rc' );
        if ( -f $rc_path ) {
            my $txt = Encode::decode( 'UTF-16LE', Xeno::Util::read_bytes($rc_path) );
            $txt =~ s/\A\x{FEFF}//;
            Xeno::Util::write_text( $rc_path, $txt );
        }
    }
    my @configs
        = ( '-DCMAKE_BUILD_TYPE=' . ( $ctx->is_debug ? 'Debug' : 'Release' ), '-DZYCORE_BUILD_SHARED_LIB=' . ( $ctx->is_shared ? 'ON' : 'OFF' ) );
    $ctx->cmake_install( \@configs );
};
#
on_test sub ($ctx) {
    die "zycore-c C++ snippet test failed\n" unless $ctx->check_cxxsnippets(
        <<~'CPP', includes => [ 'Zycore/Comparison.h', 'Zycore/Vector.h' ]
        void test() {
            ZyanVector vector;
            ZyanU16 buffer[32];
            (void)vector;
            (void)buffer;
        }
        CPP
    );
};
