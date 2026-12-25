use v5.40;
use File::Spec;
use xenofile;
#
name 'gdk-pixbuf';
homepage 'https://docs.gtk.org/gdk-pixbuf/';
description 'GdkPixbuf image loading and manipulation library';
license 'LGPL-2.1';
driver 'meson';
#
add_urls
    home     => 'https://download.gnome.org/sources/gdk-pixbuf/$(version).tar.xz',
    excludes => ['*/tests/*'],
    version  => sub ( $ver, $ctx ) {
    my ( $maj, $min ) = split /\./, $ver;
    return "$maj.$min/gdk-pixbuf-$ver";
    };
add_urls 'https://gitlab.gnome.org/GNOME/gdk-pixbuf/-/archive/$(version)/gdk-pixbuf-$(version).tar.gz',
    'https://gitlab.gnome.org/GNOME/gdk-pixbuf.git';
#
add_versions 'home:2.42.10' => 'ee9b6c75d13ba096907a2e3c6b27b61bcd17f5c7ebeab5a5b439d2f2e39fe44b';
#
add_configs
    gio_sniffing => { type => 'bool', default => true, description => 'Perform file type detection using GIO' },
    when         => { plat => 'linux' };
#
add_extsources 'pacman::gdk-pixbuf2', 'apt::libgdk-pixbuf-2.0-dev', when => { plat => 'linux' };
add_extsources 'brew::gdk-pixbuf', when => { plat => 'macosx' };
#
add_syslinks qw[iphlpapi dnsapi], when => { plat => 'windows' };
add_syslinks 'resolv',            when => { plat => 'macosx' };
add_frameworks qw[Foundation CoreFoundation AppKit], when => { plat => 'macosx' };
#
add_tool_deps qw[meson ninja pkg-config];
add_deps qw[libpng libjpeg-turbo glib];
#
on_load sub ($ctx) {
    $ctx->add_requires( 'libtiff', opts => ( $ctx->is_shared ? { shared => true } : {} ) );
    $ctx->add_requires('shared-mime-info') if $ctx->is_linux && $ctx->option('gio_sniffing');
    $ctx->add_requires('libintl') unless $ctx->is_linux;
    $ctx->add_include_dirs( 'include', 'include/gdk-pixbuf-2.0' );
    $ctx->add_pathenv( PATH => 'bin' );
};
#
on_install sub ($ctx) {
    $ctx->replace_in_file( 'meson.build', qr/subdir\('tests'\)/,        '' );
    $ctx->replace_in_file( 'meson.build', qr/subdir\('fuzzing'\)/,      '' );
    $ctx->replace_in_file( 'meson.build', qr/subdir\('docs'\)/,         '' );
    $ctx->replace_in_file( 'meson.build', qr/shared_mime_dep,\s*\r?\n/, '' );
    unless ( $ctx->is_linux ) {
        $ctx->replace_in_file( 'meson.build', "cc.find_library('intl', required: false)", "dependency('libintl')", plain => true );
    }
    my @configs = qw[
        -Dman=false
        -Dgtk_doc=false
        -Dpng=enabled
        -Dtiff=enabled
        -Djpeg=enabled
        -Dnative_windows_loaders=false
        -Dbuiltin_loaders=all
        -Drelocatable=true
        -Dintrospection=disabled
        -Dtests=false
        -Dinstalled_tests=false
        -Ddocs=false
    ];

    if ( $ctx->is_linux && $ctx->option('gio_sniffing') ) {
        push @configs, '-Dgio_sniffing=true';
        if ( my $smi = $ctx->dep('shared-mime-info') ) {
            $ctx->prepend_env_path( 'PKG_CONFIG_PATH', File::Spec->catdir( $smi->prefix, 'share', 'pkgconfig' ) );
        }
    }
    else {
        push @configs, '-Dgio_sniffing=false';
    }
    $ctx->meson_install( \@configs );
};
#
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'gdk_pixbuf_get_type', includes => 'gdk-pixbuf/gdk-pixbuf.h' ) or die "gdk_pixbuf_get_type link test failed\n";
};
