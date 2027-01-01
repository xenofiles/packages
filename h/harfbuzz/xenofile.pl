use xenofile;
#
name 'harfbuzz';
homepage 'https://harfbuzz.github.io/';
description 'HarfBuzz is a text shaping library.';
license 'MIT';
#
add_urls 'https://github.com/harfbuzz/harfbuzz/archive/refs/tags/$(version).tar.gz', excludes => [ '**/README', '**/test' ];
add_urls 'https://github.com/harfbuzz/harfbuzz.git';
#
add_versions
    '15.2.0' => '4e0a74d85b38a5ade5e4556e00d07fbfb9fa6b0ef24816949d46518fea89e2df',
    '15.0.0' => 'fe4b8bad7afbbae75d61b2095c267c98f4ed04fe4a117680130ed253d2732efe',
    '13.1.1' => '8497968914f415d633c7ff885f58862667c40b79d2f04031951a5d04e91d1090',
    '11.3.3' => '5563e1eeea7399c37dc7f0f92a89bbc79d8741bbdd134d22d2885ddb95944314',
    '11.2.1' => '057d5754c3ac0c499bbf4d729d52acf134c7bb4ba8868ba22e84ae96bc272816',
    '10.4.0' => '0d25a3f74af4e8744700ac19050af5a80ae330378a5802a5cd71e523bb6fda1f',
    '10.3.0' => '39cd3df7217f2477cf31f3c9d3a002e4d5ef0ba6822151e82ea6b46e42ea1cb2',
    '10.2.0' => '11749926914fd488e08e744538f19329332487a6243eec39ef3c63efa154a578',
    '10.1.0' => 'c758fdce8587641b00403ee0df2cd5d30cbea7803d43c65fddd76224f7b49b88',
    '10.0.1' => 'e7358ea86fe10fb9261931af6f010d4358dac64f7074420ca9bc94aae2bdd542',
    '9.0.0'  => 'b7e481b109d19aefdba31e9f5888aa0cdfbe7608fed9a43494c060ce1f8a34d2',
    '8.5.0'  => '7ad8e4e23ce776efb6a322f653978b3eb763128fd56a90252775edb9fd327956',
    '8.4.0'  => '9f1ca089813b05944ad1ce8c7e018213026d35dc9bab480a21eb876838396556',
    '8.3.0'  => '6a093165442348d99f3307480ea87ed83bdabaf642cdd9548cff6b329e93bfac',
    '8.1.1'  => 'b16e6bc0fc7e6a218583f40c7d201771f2e3072f85ef6e9217b36c1dc6b2aa25',
    '8.1.0'  => '8d544f1b74797b7b4d88f586e3b9202528b3e8c17968d28b7cdde02041bff5a0',
    '8.0.1'  => 'd54ca67b6a0bf732b66a343566446d7f93df2bb850133f886c0082fb618a06b2',
    '8.0.0'  => 'a8e8ec6f0befce0bd5345dd741d2f88534685a798002e343a38b7f9b2e00c884',
    '7.3.0'  => '7cefc6cc161e9d5c88210dafc43bc733ca3e383fd3dd4f1e6178f81bd41cfaae',
    '6.0.0'  => '6d753948587db3c7c3ba8cc4f8e6bf83f5c448d2591a9f7ec306467f3a4fe4fa',
    '5.3.1'  => '77c8c903f4539b050a6d3a5be79705c7ccf7b1cb66d68152a651486e261edbd2',
    '4.4.1'  => '1a95b091a40546a211b6f38a65ccd0950fa5be38d95c77b5c4fa245130b418e1',
    '3.1.1'  => '5283c7f5f1f06ddb5e2e88319f6946ea37d2eb3a574e0f73f6000de8f9aa34e6',
    '3.0.0'  => '55f7e36671b8c5569b6438f80efed2fd663298f785ad2819e115b35b5587ef69',
    '2.9.0'  => 'bf5d5bad69ee44ff1dd08800c58cb433e9b3bf4dad5d7c6f1dec5d1cf0249d04',
    '2.8.1'  => 'b3f17394c5bccee456172b2b30ddec0bb87e9c5df38b4559a973d14ccd04509d';
#
add_configs 'icu',      description => 'Enable ICU library unicode functions.', default => false, type => 'bool';
add_configs 'freetype', description => 'Enable freetype interop helpers.',      default => true,  type => 'bool';
add_configs 'glib',     description => 'Enable glib unicode functions.',        default => false, type => 'bool';
add_configs 'shared',
    description => 'Build shared library.',
    default     => false,
    type        => 'bool',
    readonly    => true,
    when        => { plat => 'wasm' };
#
add_tool_deps 'meson', 'ninja';
#
add_includedirs 'include', 'include/harfbuzz';
#
add_syslinks 'm', when => { plat => [ 'linux', 'bsd' ] };
add_frameworks 'CoreText', 'CoreFoundation', 'CoreGraphics', when => { plat => 'macosx' };
#
on_check sub ($ctx) {
    if ( $ctx->is_android ) {
        my $ndk = $ctx->ndk_version;
        if ( defined $ndk && $ndk =~ /(\d+)/ ) {
            die "package(harfbuzz) require ndk version > 22\n" unless $1 > 22;
        }
    }
};
#
add_tool_deps 'meson', 'ninja', 'pkg-config';
#
add_tool_deps 'meson', 'ninja', 'pkg-config';
on_load sub ($ctx) {
    $ctx->add_requires('icu4c')    if $ctx->option('icu');
    $ctx->add_requires('freetype') if $ctx->option('freetype');
    $ctx->add_requires('glib')     if $ctx->option('glib');
};
#
on_install sub ($ctx) {
    my @configs = ( '-Dtests=disabled', '-Ddocs=disabled', '-Dbenchmark=disabled', '-Dcairo=disabled' );
    if ( $ctx->is_darwin ) {
        push @configs, '-Dcoretext=enabled';
    }
    elsif ( $ctx->is_plat( 'iphoneos', 'wasm' ) ) {
        push @configs, '-Dgpu=disabled';
    }
    push @configs, '-Dicu=' .      ( $ctx->option('icu')      ? 'enabled' : 'disabled' );
    push @configs, '-Dfreetype=' . ( $ctx->option('freetype') ? 'enabled' : 'disabled' );
    push @configs, '-Dglib=' .     ( $ctx->option('glib')     ? 'enabled' : 'disabled' );
    push @configs, '-Dgobject=' .  ( $ctx->option('glib')     ? 'enabled' : 'disabled' );
    #
    my $cxx = $ctx->env->{CXX} // $ctx->abi->compiler // '';
    if ( $cxx =~ /(?:^|[\\\/])(?:gcc|g\+\+|gxx|clang|clang\+\+|clangxx)(?:\.exe)?$/i ) {

        # HarfBuzz uses the C linker to avoid a libstdc++ runtime dependency.
        $ctx->add_cxxflags( '-U_GLIBCXX_ASSERTIONS', '-D_GLIBCXX_NO_ASSERTIONS' );
    }

    # pkg-config on MSYS2 only accepts POSIX paths and ':' separators.
    if ( $ctx->is_plat( 'windows', 'mingw' ) && $ctx->is_subhost('msys') && defined $ctx->env->{PKG_CONFIG_PATH} ) {
        my @msys_paths = map {
            my $p = s{\\}{/}gr;
            $p =~ s{\A([A-Za-z]):/}{'/' . lc($1) . '/'}e;
            $p;
        } grep { $_ ne '' } split /;/, $ctx->env->{PKG_CONFIG_PATH};
        $ctx->set_env( 'PKG_CONFIG_PATH', join( ':', @msys_paths ) ) if @msys_paths;
    }
    #
    $ctx->meson_install( \@configs );
};
#
on_test sub ($ctx) {
    die "hb_buffer_add_utf8 test failed\n" unless $ctx->has_cfuncs( 'hb_buffer_add_utf8', includes => 'hb.h' );
};
