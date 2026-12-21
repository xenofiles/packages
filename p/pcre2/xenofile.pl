use xenofile;
use File::Spec ();
#
name 'pcre2';
homepage 'https://www.pcre.org/';
description 'A Perl Compatible Regular Expressions Library';
license 'BSD-3-Clause';
#
add_urls 'https://github.com/PCRE2Project/pcre2/releases/download/pcre2-$(version)/pcre2-$(version).tar.gz',
    'https://github.com/PCRE2Project/pcre2.git';
#
add_versions
    '10.50' => '6b82c13aec938cc8187e31d067277160ebd2262524c3ecd2dbf392511d623e4d',
    '10.49' => '929f0b20e62879252a15886b06c89f1edef61a363cbd5826fb041080a5e557ae',
    '10.47' => 'c08ae2388ef333e8403e670ad70c0a11f1eed021fd88308d7e02f596fcd9dc16',
    '10.44' => '86b9cb0aa3bcb7994faa88018292bc704cdbb708e785f7c74352ff6ea7d3175b',
    '10.43' => '889d16be5abb8d05400b33c25e151638b8d4bac0e2d9c76e9d6923118ae8a34e',
    '10.42' => 'c33b418e3b936ee3153de2c61cc638e7e4fe3156022a5c77d0711bcbb9d64f1f',
    '10.40' => 'ded42661cab30ada2e72ebff9e725e745b4b16ce831993635136f2ef86177724',
    '10.39' => '0781bd2536ef5279b1943471fdcdbd9961a2845e1d2c9ad849b9bd98ba1a9bd4';
#
add_configs jit => { type => 'bool', default => sub ($ctx) { !$ctx->is_wasm }, description => 'Enable jit.' };
add_configs bitwidth => { type => 'string', default => '8', description => 'Set the code unit widths to build, separated by comma (8,16,32).' };
#
add_tool_deps 'cmake';
#
my sub _pcre2_widths ($ctx) {
    my $raw    = $ctx->option('bitwidth') // '8';
    my @widths = grep { $_ ne '' } split /,/, $raw;
    my %ok     = map  { $_ => true } qw[8 16 32];
    for my $w (@widths) {
        die "Invalid pcre2 bitwidth '$w' (expected 8, 16, or 32)\n" unless $ok{$w};
    }
    return @widths;
}
on_load sub ($ctx) {
    my @widths = _pcre2_widths($ctx);
    my $suffix = '';
    $suffix .= 'd' if $ctx->is_windows && $ctx->is_debug;
    $suffix .= '-static' if $ctx->is_windows && $ctx->is_static && $ctx->version !~ /\A#/ && Xeno::Version::compare( $ctx->version, '10.50' ) >= 0;
    #
    $ctx->add_links( "pcre2-posix$suffix", map {"pcre2-$_$suffix"} @widths );
    $ctx->add_defines( 'PCRE2_CODE_UNIT_WIDTH=' . ( @widths == 1 ? $widths[0] : 0 ) );
    $ctx->add_defines('PCRE2_STATIC') if $ctx->is_static;
};
on_install sub ($ctx) {
    if ( $ctx->version =~ /\A#/ || Xeno::Version::compare( $ctx->version, '10.21' ) < 0 ) {
        $ctx->replace_in_file(
            'CMakeLists.txt',
            'SET(CMAKE_C_FLAGS -I${PROJECT_SOURCE_DIR}/src)',
            'SET(CMAKE_C_FLAGS "${CMAKE_C_FLAGS} -I${PROJECT_SOURCE_DIR}/src")',
            plain => true
        );
    }
    $ctx->replace_in_file( 'CMakeLists.txt', qr/OUTPUT_NAME pcre2-(\w+)-static/, 'OUTPUT_NAME pcre2-$1' );
    #
    my @widths = _pcre2_widths($ctx);
    my %has_w  = map { $_ => true } @widths;
    my $pic    = $ctx->option('pic');
    #
    my @configs = (
        '-DPCRE2_BUILD_TESTS=OFF',
        '-DPCRE2_BUILD_PCRE2GREP=OFF',
        '-DBUILD_STATIC_LIBS=' . ( $ctx->is_shared            ? 'OFF' : 'ON' ),
        '-DBUILD_SHARED_LIBS=' . ( $ctx->is_shared            ? 'ON'  : 'OFF' ),
        '-DPCRE2_SUPPORT_JIT=' . ( $ctx->option('jit')        ? 'ON'  : 'OFF' ),
        '-DPCRE2_STATIC_PIC=' .  ( ( !defined($pic) || $pic ) ? 'ON'  : 'OFF' )
    );
    push @configs, '-DPCRE2_BUILD_PCRE2_8=OFF' unless $has_w{8};
    push @configs, "-DPCRE2_BUILD_PCRE2_$_=ON" for @widths;
    #
    if ( $ctx->is_debug ) {
        push @configs, '-DPCRE2_DEBUG=ON', '-DINSTALL_MSVC_PDB=ON';
    }
    if ( $ctx->is_windows ) {
        my $vsr = lc( $ctx->option('vs_runtime') // $ctx->option('runtimes') // '' );
        push @configs, '-DPCRE2_STATIC_RUNTIME=' . ( ( $vsr eq 'mt' || $vsr eq 'mtd' ) ? 'ON' : 'OFF' );
    }
    #
    $ctx->cmake_install( \@configs );
    #
    my @defs = ( 'PCRE2_CODE_UNIT_WIDTH=' . ( @widths == 1 ? $widths[0] : 0 ) );
    push @defs, 'PCRE2_STATIC' if $ctx->is_static;
    my $cflags_line = 'Cflags: -I${includedir} ' . join( ' ', map {"-D$_"} @defs );
    my $pc_dir      = File::Spec->catdir( $ctx->stage_dir, 'lib', 'pkgconfig' );
    #
    for my $wid (@widths) {
        my $pc = File::Spec->catfile( $pc_dir, "libpcre2-$wid.pc" );
        $ctx->replace_in_file( $pc, 'Cflags: -I${includedir}', $cflags_line, plain => true ) if -f $pc;
    }
    my $posix_pc = File::Spec->catfile( $pc_dir, 'libpcre2-posix.pc' );
    if ( -f $posix_pc && $has_w{8} ) {
        $ctx->replace_in_file( $posix_pc, 'Cflags: -I${includedir}', $cflags_line, plain => true );
    }
};
on_test sub ($ctx) {
    my @widths = _pcre2_widths($ctx);
    if ( @widths == 1 ) {
        $ctx->has_cfuncs( 'pcre2_compile', includes => 'pcre2.h' ) or die "pcre2_compile link test failed\n";
    }
    for my $wid (@widths) {
        $ctx->has_cfuncs( "pcre2_compile_$wid", includes => 'pcre2.h' ) or die "pcre2_compile_$wid link test failed\n";
    }
};
