use v5.40;
use File::Spec;
use xenofile;
#
name 'cppfront';
kind 'toolchain';
homepage 'https://github.com/hsutter/cppfront';
description 'A personal experimental C++ Syntax 2 -> Syntax 1 compiler';
#
add_urls 'https://github.com/hsutter/cppfront/archive/refs/tags/$(version).tar.gz', 'https://github.com/hsutter/cppfront.git';
add_versions
    'v0.8.1' => 'aff7c8106c1022d74dcd2e66452f8e7cbafeeecb61679f7116a383a1100cc4b5',
    'v0.8.0' => '7fb573599960bc0a46a71ed103ff97adbf938d4a0df754dc952a44fdcacfc571',
    'v0.7.4' => '028f44cc0cad26b51829e4abf7c5aedf8a31f852ab5dfbad54bb232f0a1d7447',
    'v0.7.2' => 'fb44c6a65fa19b185ddf385dd3bfea05afe0bc8260382b7a8e3c75b3c9004cd6',
    'v0.7.0' => 'd4ffb37d19a2b7c054d005cf4687439577ef2f3d93b340a342704e064cd1d047';
#
add_tool_deps 'cmake';
#
on_fetch sub ( $ctx, $opt ) {
    my $bin = $ctx->find_tool('cppfront') // return undef;
    return { bin_dirs => [ File::Basename::dirname($bin) ] };
};
#
on_check sub ($ctx) {
    $ctx->check_cxxsnippets( "#include <compare>\nint main(void) { std::compare_three_way{}; return 0; }\n", cxxflags => ['-std=c++20'] ) or
        die "cppfront requires at least C++20\n";
};
#
on_install sub ($ctx) {
    my $cmake = <<~'CMAKE';
        cmake_minimum_required(VERSION 3.15)
        project(cppfront LANGUAGES CXX)
        set(CMAKE_CXX_STANDARD 20)
        set(CMAKE_CXX_STANDARD_REQUIRED ON)
        file(GLOB CPPFRONT_SRCS "source/*.cpp")
        add_executable(cppfront ${CPPFRONT_SRCS})
        target_include_directories(cppfront PRIVATE include)
        install(TARGETS cppfront RUNTIME DESTINATION bin)
        install(DIRECTORY include/ DESTINATION include)
        CMAKE
    Xeno::Util::write_bytes( File::Spec->catfile( $ctx->src_dir, 'CMakeLists.txt' ), $cmake );
    $ctx->cmake_install();
};
#
on_test sub ($ctx) {
    my $cpp2 = File::Spec->catfile( $ctx->build_dir, 'main.cpp2' );
    my $cpp  = File::Spec->catfile( $ctx->build_dir, 'main.cpp' );
    Xeno::Util::write_bytes( $cpp2, <<~'CPP2' );
        main: () -> int =
            println("Hello world!\n");

        println: (msg: _) -> int = {
            std::cout << "msg: " << msg;
            return 0;
        }
        CPP2
    $ctx->run( 'cppfront', '-o', $cpp, $cpp2 );
};
