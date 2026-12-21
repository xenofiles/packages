use lib '..\..\..\Merge\Xeno.pm\lib', '/mnt/e/Merge/Xeno.pm/lib';
use xenofile;
use File::Spec;
#
name 'aravis';
homepage 'https://github.com/AravisProject/aravis';
description 'A vision library for genicam based cameras';
license 'LGPL-2.1';
#
add_urls
    default => 'https://github.com/AravisProject/aravis.git',
    release => 'https://github.com/AravisProject/aravis/releases/download/$(version)/aravis-$(version).tar.xz',
    github  => 'https://github.com/AravisProject/aravis/archive/refs/tags/$(version).tar.gz';
#
add_version 'release:0.8.33' => '3c4409a12ea70bba4de25e5b08c777112de854bc801896594f2cb6f8c2bd6fbc';
add_version 'github:0.8.33'  => 'd70b125666b23ca4c0f8986fa0786a3d2b9efb7a56b558b703083cdfaa793f4e';
#
add_configs gst_plugin    => { type => 'bool', default => false, description => 'Build GStreamer plugin' };
add_configs usb           => { type => 'bool', default => false, description => 'Enable USB support' };
add_configs packet_socket => { type => 'bool', default => false, description => 'Enable packet socket support' };
add_configs introspection => { type => 'bool', default => false, description => 'Enable introspection support' };
#
add_syslinks qw[ws2_32 iphlpapi],     when => { plat => 'windows' };
add_syslinks qw[dl pthread m resolv], when => { plat => [qw(linux bsd)] };
#
add_tool_deps 'meson',      'ninja';
add_tool_deps 'pkgconf',    when => sub ($ctx) { $ctx->host_abi->is_windows };
add_tool_deps 'pkg-config', when => sub ($ctx) { !$ctx->host_abi->is_windows };
#
add_deps qw[glib libxml2 zlib];
add_deps 'gstreamer', when => '+gst_plugin';
add_deps 'libusb',    when => '+usb';
#
on_check sub ($ctx) {
    die "aravis only supports native builds on windows, macosx, or linux\n" if $ctx->is_cross || !$ctx->is_plat(qw[windows macosx linux]);
};
on_install sub ($ctx) {
    if ( my $libusb = $ctx->dep('libusb') ) {
        if ( $libusb->source ne 'system' ) {
            $ctx->replace_in_file( 'meson.build', 'libusb-1.0', 'libusb', plain => true );
        }
    }
    my @configs = (
        '-Dviewer=disabled',
        '-Dtests=false',
        '-Dgst-plugin=' .    ( $ctx->option('gst_plugin')    ? 'enabled' : 'disabled' ),
        '-Dusb=' .           ( $ctx->option('usb')           ? 'enabled' : 'disabled' ),
        '-Dpacket-socket=' . ( $ctx->option('packet_socket') ? 'enabled' : 'disabled' ),
        '-Dintrospection=' . ( $ctx->option('introspection') ? 'enabled' : 'disabled' )
    );
    $ctx->meson_install( \@configs );
    my ( $maj, $min ) = split /\./, $ctx->version;
    $ctx->add_include_dirs( File::Spec->catdir( $ctx->stage_dir, 'include' ), File::Spec->catdir( $ctx->stage_dir, 'include', "aravis-$maj.$min" ) );
};
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'arv_get_n_interfaces', includes => 'arv.h' ) or die "arv_get_n_interfaces link test failed\n";
};
