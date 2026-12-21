use xenofile;
use File::Copy qw[copy];
use File::Path qw[make_path];
use File::Spec;
#
name 'ca-certificates';
kind 'header_only';
homepage 'https://mkcert.org/';
description "Mozilla's carefully curated collection of Root Certificates for validating SSL/TLS hosts.";
#
add_urls 'https://github.com/xmake-mirror/xmake-cacert/archive/refs/tags/$(version).zip';
add_versions
    '20211118' => '5d8b1f11d5c746d5af425063ba1f4acee4b18c681e7df2050f1b81cef079c227',
    '20220604' => 'a56ded4677055bbf05d94c32bddd76b22a134cab764e1ed8da8e3c080ca80ca6',
    '20230306' => 'f9228e16c17b411de9d592e43242b4405568daad029380b2db7e3e4227d5a6a6',
    '20240207' => '8f533c3791c6d3249eddb181ae4ff06b20facdefba1f514d9fed03f48ffc4c09',
    '20250131' => 'd54be45156b2ad034f2ce582f85baefa157ab23142e8c2b75a1379d97cd16186';
#
on_install sub ($ctx) {
    make_path( $ctx->stage_dir );
    my $dst = File::Spec->catfile( $ctx->stage_dir, 'cacert.pem' );
    copy( File::Spec->catfile( $ctx->src_dir, 'cacert.pem' ), $dst ) or die "Failed to copy cacert.pem: $!\n";
    $ctx->set_receipt_env( SSL_CERT_DIR => $ctx->stage_dir, SSL_CERT_FILE => $dst );
};
on_test sub ($ctx) {
    my $pem = File::Spec->catfile( $ctx->stage_dir, 'cacert.pem' );
    die "Missing cacert.pem\n" unless -f $pem;
};
