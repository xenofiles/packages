use xenofile;
use File::Spec;
#
name 'libffi';
homepage 'https://sourceware.org/libffi/';
description 'Portable Foreign Function Interface library.';
license 'MIT';
#
add_urls 'https://github.com/libffi/libffi/releases/download/v$(version)/libffi-$(version).tar.gz', 'https://github.com/libffi/libffi.git';
#
add_versions
    '3.4.8' => 'bc9842a18898bfacb0ed1252c4febcc7e78fa139fd27fdc7a3e30d9d9356119b',
    '3.4.7' => '138607dee268bdecf374adf9144c00e839e38541f75f24a1fcf18b78fda48b2d',
    '3.2.1' => 'd06ebb8e1d9a22d19e38d63fdb83954253f39bedc5d46232a05645685722ca37',
    '3.3'   => '72fba7922703ddfa7a028d513ac15a85c8d54c8d67f55fa5a4802885dc652056',
    '3.4.2' => '540fb721619a6aba3bdeef7d940d8e9e0e6d2c193595bc243241b77ff9e93620',
    '3.4.4' => 'd66c56ad259a82cf2a9dfc408b32bf5da52371500b84745f7fb8b645712df676',
    '3.4.6' => 'b0dea9df23c863a7a50e825440f3ebffabd65df1497108e5d437747843895a4e';
#
add_extsources 'apt::libffi-dev', 'pacman::libffi', when => { plat => 'linux' };
add_extsources 'brew::libffi', when => { plat => 'macosx' };
#
add_tool_deps 'xmake', when => sub ($ctx) { $ctx->is_msvc || $ctx->is_plat(qw[iphoneos android]) || $ctx->is_cross };
#
on_load sub ($ctx) {
    if ( $ctx->is_windows && $ctx->is_static ) {
        $ctx->add_defines('FFI_STATIC_BUILD');
    }
    if ( $ctx->is_plat(qw[macosx linux bsd mingw]) && $ctx->version =~ /\A#/ ) {
        $ctx->add_requires_tool(qw[autoconf automake libtool]);
    }
};
#
on_install sub ($ctx) {
    if ( $ctx->is_plat(qw[macosx linux bsd mingw]) ) {

        if ( $ctx->is_plat('netbsd') && $ctx->is_arch('a64') ) {
            my $n = $ctx->replace_in_file( 'src/aarch64/ffi.c', qr/ffi_data_to_code_pointer\s*\(\s*tramp\s*\)/, 'codeloc' );
            die "Expected to patch ffi_data_to_code_pointer in src/aarch64/ffi.c (matched $n)\n" unless $n;
        }

        # https://github.com/libffi/libffi/issues/127
        my @cfg = qw[--disable-silent-rules --disable-dependency-tracking --disable-multi-os-directory];
        push @cfg, '--enable-debug' if $ctx->is_debug;
        $ctx->autotools_install( \@cfg );
        #
        if ( $ctx->version !~ /\A#/ && Xeno::Version::compare( $ctx->version, '3.2.1' ) <= 0 ) {
            $ctx->add_include_dirs( File::Spec->catdir( $ctx->stage_dir, 'lib', 'libffi-' . $ctx->version, 'include' ) );
        }
        return;
    }

    # MSVC Windows, iOS, Android, cross (requires port/xmake.lua from xmake-repo)
    $ctx->replace_in_file( 'fficonfig.h.in', qr/# *undef ([^\r\n]+)\r?\n/, "\${define \$1}\n" );
    $ctx->copy_port;
    $ctx->run_driver( 'xmake', [ '--vers=' . $ctx->version ] );
};
#
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'ffi_closure_alloc', includes => 'ffi.h' ) or die "ffi_closure_alloc link test failed\n";
};
