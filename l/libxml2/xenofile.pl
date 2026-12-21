use xenofile;
use File::Copy qw[move];
use File::Glob qw[bsd_glob];
use File::Spec ();
#
name 'libxml2';
homepage 'http://xmlsoft.org/';
description 'The XML C parser and toolkit of Gnome.';
license 'MIT';
#
add_urls 'https://gitlab.gnome.org/GNOME/libxml2/-/archive/$(version)/libxml2-$(version).tar.bz2', 'https://gitlab.gnome.org/GNOME/libxml2.git',
    'https://github.com/GNOME/libxml2.git';
#
add_versions
    'v2.14.3' => '9d5805e78055a4507e30944b99fb554f98142f540a092836b01d68ab344fd703',
    'v2.13.4' => 'ba783b43e8b3475cbd2b1ef40474da6a4465105ee9818d76cd3ac7863550afce',
    'v2.13.2' => '5091cf2767c3f7ba08bf59fbe85b01db36ca21abdcb37deea964fcb26a4391fb',
    'v2.12.9' => '3cd02671b20954865f5b3e90f192d8cc4d815b2362c2ff9a0b450b41648dac58',
    'v2.11.9' => 'b9ed243467f82306da608a7a735ed55d90c7aaab0d3c6cf61284c43daa77cfee';
#
my %LIBXML2_CONFIGS = (
    catalog      => [ 'Add the Catalog support',                true ],
    html         => [ 'Add the HTML support',                   true ],
    http         => [ 'Add the HTTP support',                   false ],
    iconv        => [ 'Add ICONV support',                      false ],
    icu          => [ 'Add ICU support',                        false ],
    iso8859x     => [ 'Add ISO8859X support if no iconv',       true ],
    legacy       => [ 'Add deprecated APIs for compatibility',  false ],
    lzma         => [ 'Use liblzma',                            false ],
    modules      => [ 'Add the dynamic modules support',        true ],
    output       => [ 'Add the serialization support',          true ],
    pattern      => [ 'Add the xmlPattern selection interface', true ],
    programs     => [ 'Build programs',                         false ],
    push         => [ 'Add the PUSH parser interfaces',         true ],
    python       => [ 'Build Python bindings',                  false ],
    readline     => [ 'readline support for xmllint shell',     false ],
    regexps      => [ 'Add Regular Expressions support',        true ],
    sax1         => [ 'Add the older SAX1 interface',           true ],
    threads      => [ 'Add multithread support',                true ],
    tls          => [ 'Enable thread-local storage',            false ],
    valid        => [ 'Add the DTD validation support',         true ],
    xpath        => [ 'Add the XPATH support',                  true ],
    zlib         => [ 'Use libz',                               false ],
    c14n         => [ 'Add the Canonicalization support',       true ],
    history      => [ 'history support for xmllint shell',      false ],
    reader       => [ 'Add the xmlReader parsing interface',    true ],
    schemas      => [ 'Add Relax-NG and Schemas support',       true ],
    schematron   => [ 'Add Schematron support',                 true ],
    thread_alloc => [ 'Add per-thread malloc hooks',            false ],
    writer       => [ 'Add the xmlWriter saving interface',     true ],
    xinclude     => [ 'Add the XInclude support',               true ],
    xptr         => [ 'Add the XPointer support',               true ]
);
#
for my $cname ( sort keys %LIBXML2_CONFIGS ) {
    my ( $desc, $def ) = $LIBXML2_CONFIGS{$cname}->@*;
    add_configs $cname => { type => 'bool', default => $def, description => $desc };
}
add_configs tools => { type => 'bool', default => false, description => 'Build tools' };
add_configs all   => { type => 'bool', default => false, description => 'Enable all configs, exclude python' };
#
add_syslinks qw[wsock32 ws2_32 bcrypt], when => { plat => [qw(windows mingw)] };
add_syslinks 'm',                       when => { plat => [qw(linux bsd)] };
#
add_extsources 'pkgconfig::libxml-2.0', 'apt::libxml2-dev', 'pacman::libxml2', when => { plat => 'linux' };
add_tool_deps 'cmake';
#
on_check sub ($ctx) {
    if ( $ctx->version !~ /\A#/ && $ctx->is_plat('iphoneos') ) {
        die "libxml2 release versions are unsupported on iphoneos (try libxml2@#master)\n";
    }
    if ( $ctx->option('python') ) {
        die "libxml2 python interface does not support cross-compilation\n" if $ctx->is_cross;
        die "libxml2 python interface is unsupported on this platform\n" unless $ctx->is_plat(qw[windows linux macosx bsd]);
    }
};
on_load sub ($ctx) {
    if ( $ctx->option('all') ) {
        for my $cname ( keys %LIBXML2_CONFIGS ) {
            $ctx->config_set( $cname => true ) if $cname ne 'python';
        }
    }
    if ( $ctx->option('python') ) {
        $ctx->config_set( iconv => true );
        $ctx->add_requires( 'python@^3.0', private => true );
        $ctx->add_pathenv( PYTHONPATH => 'python' );
        $ctx->mark_as_pathenv('PYTHONPATH');
    }
    $ctx->add_syslinks('pthread') if $ctx->option('threads') && $ctx->is_plat(qw[linux bsd]);
    if ( $ctx->option('tools') ) {
        $ctx->config_set( programs => true );
        $ctx->add_env( PATH => 'bin' );
    }
    $ctx->add_requires('libiconv') if $ctx->option('iconv');
    $ctx->add_requires('icu4c')    if $ctx->option('icu');
    $ctx->add_requires('xz')       if $ctx->option('lzma');
    $ctx->add_requires('zlib')     if $ctx->option('zlib');
    $ctx->add_requires('readline') if $ctx->option('readline') && $ctx->is_plat(qw[linux macosx]);
    #
    if ( ( $ctx->is_windows || $ctx->is_mingw ) && $ctx->is_static ) {
        $ctx->add_defines('LIBXML_STATIC');
    }
};
on_install sub ($ctx) {
    my ( @cxflags, @ldflags );
    if ( $ctx->option('python') ) {
        $ctx->replace_in_file( 'python/libxml.c', 'PyObject *PyInit_libxml2mod',      "PyMODINIT_FUNC\nPyInit_libxml2mod", plain => true );
        $ctx->replace_in_file( 'CMakeLists.txt',  "add_library(\n        LibXml2Mod", 'add_library(LibXml2Mod SHARED',     plain => true );
        if ( $ctx->is_shared && $ctx->host_abi->is_windows ) {
            my $pfile = $ctx->asset_path('patches/patch-libxml.py');
            if ( -f $pfile ) {
                $ctx->replace_in_file( 'python/libxml.py', 'import libxml2mod', Xeno::Util::read_text($pfile), plain => true );
            }
        }
        if ( $ctx->is_plat('macosx') ) {
            $ctx->replace_in_file(
                'CMakeLists.txt',
                'target_link_libraries(LibXml2Mod LibXml2 Python::Python)',
                'target_link_libraries(LibXml2Mod LibXml2)',
                plain => true
            );
            if ( my $py = $ctx->dep('python') ) {
                push @cxflags, map {"-I$_"} $py->include_dirs;
            }
            push @ldflags, '-undefined', 'dynamic_lookup';
        }
    }
    #
    my @configs = ('-DLIBXML2_WITH_TESTS=OFF');
    for my $cname ( sort keys %LIBXML2_CONFIGS ) {
        push @configs, '-DLIBXML2_WITH_' . uc($cname) . '=' . ( $ctx->option($cname) ? 'ON' : 'OFF' );
    }
    if ( $ctx->option('python') ) {
        push @configs, '-DLIBXML2_PYTHON_INSTALL_DIR=' . File::Spec->catdir( $ctx->stage_dir, 'python' );
        if ( my $py = $ctx->dep('python') ) {
            push @configs, '-DPython_ROOT_DIR=' . $py->prefix if $py->source ne 'system' && defined $py->prefix;
        }
    }
    if ( my $lzma = $ctx->dep('xz') ) {
        push @cxflags, '-DLZMA_API_STATIC' if defined( $lzma->options->{shared} ) && !$lzma->options->{shared};
    }
    #
    $ctx->cmake_install( \@configs, ( @cxflags ? ( cxflags => \@cxflags ) : () ), ( @ldflags ? ( ldflags => \@ldflags ) : () ) );
    #
    if ( $ctx->is_windows ) {
        my ($libf) = bsd_glob( File::Spec->catfile( $ctx->stage_dir, 'lib', '*xml2*.lib' ) );
        my $pc = File::Spec->catfile( $ctx->stage_dir, 'lib', 'pkgconfig', 'libxml-2.0.pc' );
        if ( defined($libf) && -f $pc ) {
            ( my $stem = $libf ) =~ s{\A.*[\\/]}{};
            $stem =~ s/\.lib\z//i;
            $ctx->replace_in_file( $pc, '-lxml2', "-l$stem", plain => true );
        }
    }
    elsif ( $ctx->is_plat('macosx') ) {
        my $dylib = File::Spec->catfile( $ctx->stage_dir, 'python', 'libxml2mod.dylib' );
        my $so    = File::Spec->catfile( $ctx->stage_dir, 'python', 'libxml2mod.so' );
        move( $dylib, $so ) if -f $dylib;
    }
    #
    $ctx->add_include_dirs( File::Spec->catdir( $ctx->stage_dir, 'include', 'libxml2' ) );
};
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'xmlInitParser', includes => 'libxml/parser.h' ) or die "xmlInitParser link test failed\n";
    if ( $ctx->option('python') ) {
        my $py = $ctx->is_windows ? 'python' : 'python3';
        $ctx->run( $py, '-c', 'import libxml2' );
    }
};
