use lib '..\..\..\..\Merge\Xeno.pm\lib', '/mnt/e/Merge/Xeno.pm/lib';
use xenofile;
use File::Spec;
#
name 'glib';
homepage 'https://docs.gtk.org/glib/';
description 'Low-level core library that forms the basis for projects such as GTK+ and GNOME.';
license 'LGPL-2.1';
git_url 'https://gitlab.gnome.org/GNOME/glib.git';
#
add_urls home => {
    url      => 'https://download.gnome.org/sources/glib/$(version).tar.xz',
    excludes => ['*/COPYING'],
    version  => sub ( $ver, $ctx ) {
        my ( $maj, $min ) = split /\./, $ver;
        return "$maj.$min/glib-$ver";
    }
    },
    gitlab => 'https://gitlab.gnome.org/GNOME/glib/-/archive/$(version)/glib-$(version).tar.gz';
#
add_version 'home:2.71.0' => '926816526f6e4bba9af726970ff87be7dac0b70d5805050c6207b7bb17ea4fca';
add_version 'home:2.78.1' => '915bc3d0f8507d650ead3832e2f8fb670fce59aac4d7754a7dab6f1e6fed78b2';
add_version 'home:2.85.0' => '97cfb0466ae41fca4fa2a57a15440bee15b54ae76a12fb3cbff11df947240e48';
add_version 'home:2.88.1' => '51ab804c56f6eab3e5045c774d1290ac5e4c923d4f9a3d8e33123bee45c1840e';
add_version 'home:2.89.1' => '74447129c31afe141810f995626e8b99ab677413dae76ee3cf5a9cc6e75a486e';
add_version 'home:2.89.2' => '894fd527e305041f7723071297d79a78af4719dbd0d8fb77f6b1a85c9f5475b9';
#
add_patches '2.71.0', 'patches/2.71.0/macosx.patch', sha256 => 'a0c928643e40f3a3dfdce52950486c7f5e6f6e9cfbd76b20c7c5b43de51d6399';
#
add_extsources 'pacman::glib2',       when => { plat => 'mingw', subhost => 'msys' };
add_extsources 'apt::libglib2.0-dev', 'pacman::glib2', when => { plat => 'linux' };
add_extsources 'brew::glib',          when => { plat => 'macosx' };
add_extsources 'pkgconfig::glib-2.0', when => sub ($ctx) { !$ctx->is_subhost('windows') };
#
add_syslinks qw[user32 shell32 ole32 ws2_32 shlwapi iphlpapi dnsapi uuid], when => { plat => [qw(windows mingw)] };
add_syslinks 'resolv',                                                     when => { plat => 'macosx' };
add_frameworks qw[AppKit Foundation CoreServices CoreFoundation], when => { plat => 'macosx' };
add_syslinks qw[pthread dl resolv], when => sub ($ctx) { $ctx->is_linux || $ctx->is_cross };
add_syslinks 'pthread',             when => { plat => 'bsd' };
#
add_tool_deps 'meson',      'ninja';
add_tool_deps 'pkgconf',    when => sub ($ctx) { $ctx->is_subhost('windows') };
add_tool_deps 'pkg-config', when => sub ($ctx) { !$ctx->is_subhost('windows') };
#
add_deps qw[libffi zlib];
add_deps qw[libiconv libelf],  when => sub ($ctx) { $ctx->is_linux || $ctx->is_cross };
add_deps qw[libiconv libintl], when => { plat => 'macosx' };
add_deps 'libintl',            when => { plat => [qw(windows mingw bsd)] };
#
on_fetch sub ( $ctx, $opt ) {
    return undef unless $ctx->is_plat(qw[macosx linux bsd]);
    require Xeno::Probe;
    my $probe = Xeno::Probe->new( target_abi => $ctx->abi, host_abi => $ctx->host_abi );
    my @receipts;
    for my $pc (qw[gio-2.0 gobject-2.0 gthread-2.0 gmodule-2.0 glib-2.0]) {
        my $r = $probe->probe_pkgconfig($pc) // next;
        push @receipts, $r;
    }
    return undef unless @receipts;
    my $combined = @receipts > 1 ? $receipts[0]->combine( @receipts[ 1 .. $#receipts ] ) : $receipts[0];
    return {
        version      => $combined->version,
        prefix       => $combined->prefix,
        include_dirs => [ $combined->include_dirs ],
        lib_dirs     => [ $combined->lib_dirs ],
        libs         => [ $combined->libs ],
        shared_libs  => [ $combined->shared_libs ],
        static_libs  => [ $combined->static_libs ]
    };
};
#
on_load sub ($ctx) {
    if ( $ctx->version =~ /\A#/ || Xeno::Version::compare( $ctx->version, '2.74.0' ) >= 0 ) {
        $ctx->add_requires('pcre2');
    }
    else {
        $ctx->add_requires('pcre');
    }
    $ctx->add_env( PATH => 'bin' );
};
#
on_install sub ($ctx) {
    $ctx->replace_in_file( 'meson.build',     qr/subdir\('tests'\)/,   '' );
    $ctx->replace_in_file( 'meson.build',     qr/subdir\('fuzzing'\)/, '' );
    $ctx->replace_in_file( 'gio/meson.build', qr/subdir\('tests'\)/,   '' );
    $ctx->replace_in_file( 'meson.build',     q{glib_conf.set('HAVE_SELINUX', selinux_dep.found())}, '', plain => true );
    if ( $ctx->is_windows ) {
        $ctx->replace_in_file( 'meson.build', qr/dependency\('libffi',/, q{dependency('libffi', modules: ['libffi::ffi'],} );
    }
    #
    my @configs = (
        '-Dbsymbolic_functions=false',
        '-Ddtrace=false',
        '-Dman=false',
        '-Dgtk_doc=false',
        '-Dtests=false',
        '-Dinstalled_tests=false',
        '-Dsystemtap=false',
        '-Dselinux=disabled',
        '-Dlibmount=disabled',
        '-Dsysprof=disabled',
        '-Dintrospection=disabled',
        '-Dglib_debug=' . ( $ctx->is_debug ? 'enabled' : 'disabled' ),
        '-Dgio_module_dir=' . File::Spec->catdir( $ctx->stage_dir, 'lib', 'gio', 'modules' )
    );
    if ( $ctx->is_plat('macosx') && $ctx->version !~ /\A#/ && Xeno::Version::compare( $ctx->version, '2.61.0' ) <= 0 ) {
        push @configs, '-Diconv=native';
    }
    elsif ( $ctx->is_windows && $ctx->version !~ /\A#/ && Xeno::Version::compare( $ctx->version, '2.74.0' ) <= 0 ) {
        push @configs, '-Diconv=external';
    }
    if ( $ctx->is_bsd ) {
        push @configs, '-Dxattr=false', '-Db_lundef=false';
    }
    #
    $ctx->meson_install( \@configs );
    #
    my $add_to_pc = sub ( $pcpath, $field, $value ) {
        return unless -f $pcpath;
        my $content = Xeno::Util::read_text($pcpath);
        if ( index( $content, "$field:" ) >= 0 ) {
            $content =~ s/(\Q$field:\E [^\n]*)/$1 $value/;
        }
        else {
            $content =~ s/(Cflags:)/$field: $value\n$1/;
        }
        Xeno::Util::write_text( $pcpath, $content );
    };
    #
    my $pc_dir = File::Spec->catdir( $ctx->stage_dir, 'lib', 'pkgconfig' );
    my @pcs    = qw[glib-2.0.pc gio-2.0.pc gobject-2.0.pc gthread-2.0.pc gmodule-no-export-2.0.pc girepository-2.0.pc];
    for my $depname (qw[libintl libiconv]) {
        my $d = $ctx->dep($depname) // next;
        next if $d->source eq 'system';
        $add_to_pc->( File::Spec->catfile( $pc_dir, $_ ), 'Requires', $depname ) for @pcs;
    }
    #
    $ctx->add_include_dirs( File::Spec->catdir( $ctx->stage_dir, 'include', 'glib-2.0' ),
        File::Spec->catdir( $ctx->stage_dir, 'lib', 'glib-2.0', 'include' ) );
    $ctx->add_links(qw[gio-2.0 gobject-2.0 gthread-2.0 gmodule-2.0 glib-2.0]);
};
#
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'g_list_append', includes => 'glib.h' ) or die "g_list_append link test failed\n";
};
