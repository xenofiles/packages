use xenofile;
#
name 'shaderwriter';
homepage 'https://github.com/DragonJoker/ShaderWriter';
description 'Library used to write shaders from C++, and export them in either GLSL, HLSL or SPIR-V.';
#
add_urls 'https://github.com/DragonJoker/ShaderWriter.git', alias => 'github';
add_versions 'github:0.1'   => 'a5ef99ff141693ef28cee0e464500888cabc65ad';
add_versions 'github:1.0'   => '7d506b6864edb5f357ed8993512f5a3618a4ddc1';
add_versions 'github:1.1'   => 'e7ddabe2b9ec6279951f4dcfe6a803d42d0e9052';
add_versions 'github:2.0'   => '9e7488290713f88149038ef56fdc4034c3a1dd7f';
add_versions 'github:2.1'   => 'eec963d7c0d9a88741ed357bcc931a8de763ddb7';
add_versions 'github:2.2'   => 'eec963d7c0d9a88741ed357bcc931a8de763ddb7';
add_versions 'github:2.3'   => '8e7769ddf4b008b0c7de3140126fcfb30607879e';
add_versions 'github:2.4'   => 'ec31f19f88fe15af476b48da7499aac9d4089a8f';
add_versions 'github:2.5'   => '4b456bb6f36103936f4862edff397af943a40621';
add_versions 'github:2.6'   => 'ab06f63bb941ac60437120e3221c024555a2bcaa';
add_versions 'github:2.6.1' => '047ca8f5a2d2ad2fa569bd53a8325939a9d17f6c';
add_versions 'github:2.7'   => 'c8af31d7589c729c450c8d08f56677bd2d355cfb';

# MinGW GCC cannot compile ShaderWriter as shared DLLs due to dllimport on defaulted inline destructors
add_configs 'shared',
    description => 'Build shared library.',
    default     => false,
    type        => 'bool',
    readonly    => true,
    when        => { plat => 'mingw' };
add_tool_deps 'cmake';
add_links 'sdwShaderWriter', 'sdwCompilerHlsl', 'sdwCompilerGlsl', 'sdwCompilerSpirV', 'sdwShaderAST';
on_check sub ($ctx) {
    die "shaderwriter only supports windows, macosx, or linux\n" unless $ctx->is_plat(qw[windows macosx linux mingw]);
};
on_load sub ($ctx) {
    if ( !$ctx->is_shared || $ctx->is_windows ) {
        $ctx->add_defines( 'SDW_STATIC', 'SDAST_STATIC' );
    }
};
on_install sub ($ctx) {
    my $static_sdw = ( !$ctx->is_shared || $ctx->is_mingw ) ? 'ON' : 'OFF';
    my @configs    = (
        '-DSDW_BUILD_TESTS=OFF',                                          '-DSDW_BUILD_EXPORTERS=ON',
        "-DSDW_BUILD_STATIC_SDW=$static_sdw",                             '-DSDW_GENERATE_SOURCE=OFF',
        '-DSDW_BUILD_VULKAN_LAYER=OFF',                                   '-DSDW_UNITY_BUILD=ON',
        '-DPROJECTS_USE_PRECOMPILED_HEADERS=OFF',                         '-DPROJECTS_ALLOW_DEBUG_INSTALL_HEADERS=ON',
        '-DCMAKE_BUILD_TYPE=' . ( $ctx->is_debug ? 'Debug' : 'Release' ), '-DBUILD_SHARED_LIBS=' . ( $ctx->is_shared ? 'ON' : 'OFF' )
    );

    # GCC 13+ on MinGW trips on dllimport attributes on inline members
    if ( $ctx->is_mingw ) {
        $ctx->add_cxxflags( '-Wno-attributes', '-Wno-ignored-attributes' );
    }
    $ctx->cmake_install( \@configs );
};
on_test sub ($ctx) {
    my @extra_defs = ( !$ctx->is_shared || $ctx->is_windows ) ? ( defines => [ 'SDW_STATIC', 'SDAST_STATIC' ] ) : ();
    die "shaderwriter C++ snippet test failed\n"
        unless $ctx->check_cxxsnippets(
        'static void test() { sdw::ComputeWriter writer; (void)writer; }',
        cxxflags => '-std=c++20 -fconcepts',
        includes =>
            [ 'CompilerGlsl/compileGlsl.hpp', 'CompilerSpirV/compileSpirV.hpp', 'ShaderWriter/Intrinsics/Intrinsics.hpp', 'ShaderWriter/Source.hpp' ],
        @extra_defs
        );
};
