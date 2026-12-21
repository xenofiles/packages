use xenofile;
#
name 'libtasn1';
homepage 'https://www.gnu.org/software/libtasn1/';
description 'Libtasn1 is the ASN.1 library used by GnuTLS, p11-kit and some other packages.';
license 'LGPL-2.1';
#
add_urls 'https://ftpmirror.gnu.org/gnu/libtasn1/libtasn1-$(version).tar.gz', 'https://ftp.gnu.org/gnu/libtasn1/libtasn1-$(version).tar.gz';
#
add_versions
    '4.15.0' => 'dd77509fe8f5304deafbca654dc7f0ea57f5841f41ba530cff9a5bf71382739e',
    '4.19.0' => '1613f0ac1cf484d6ec0ce3b8c06d56263cc7242f1c23b30d82d23de345a63f7a',
    '4.20.0' => '92e0e3bd4c02d4aeee76036b2ddd83f0c732ba4cda5cb71d583272b23587a76c';
#
on_check sub ($ctx) {
    die "libtasn1 does not support windows or wasm\n" if $ctx->is_windows || $ctx->is_wasm;
};
on_load sub ($ctx) {
    $ctx->add_env( PATH => 'bin' ) unless $ctx->is_cross;
};
on_install sub ($ctx) {
    if ( $ctx->host_abi->is_windows ) {
        $ctx->replace_in_file(
            'configure',
            q{LIBTOOL='$(SHELL) $(top_builddir)/libtool'},
            q{LIBTOOL='"$(SHELL)" $(top_builddir)/libtool'},
            plain => true
        );
    }
    $ctx->autotools_install( [ '--disable-doc', '--disable-dependency-tracking' ] );
};
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'asn1_create_element', includes => 'libtasn1.h' ) or die "asn1_create_element link test failed\n";
};
