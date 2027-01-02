use File::Spec;
use Xeno::Util;
use xenofile;
#
name 'serial';
homepage 'http://wjwwood.github.io/serial';
description 'Cross-platform, Serial Port library written in C++';
license 'MIT';
#
add_urls 'https://github.com/wjwwood/serial.git', alias => 'github';
add_versions 'github:2022.3.9' => '69e0372cf0d3796e84ce9a09aff1d74496f68720';
#
add_tool_deps 'cmake';
#
add_syslinks 'advapi32', 'setupapi', when => { plat => [ 'windows', 'mingw' ] };
add_syslinks 'rt',       'pthread',  when => { plat => 'linux' };
add_frameworks 'IOKit', 'Foundation', when => { plat => 'macosx' };
#
on_check sub ($ctx) {
    die "serial does not support " . $ctx->os . "\n" unless $ctx->is_plat(qw[windows linux macosx mingw wasm]) || $ctx->is_cross;
};
#
on_install sub ($ctx) {
    Xeno::Util::write_text(
        File::Spec->catfile( $ctx->src_dir, 'CMakeLists.txt' ), <<~'CMAKE'
        cmake_minimum_required(VERSION 3.16)
        project(serial CXX)
        set(SERIAL_SRCS src/serial.cc)
        if(WIN32)
            list(APPEND SERIAL_SRCS src/impl/win.cc src/impl/list_ports/list_ports_win.cc)
        elseif(APPLE)
            list(APPEND SERIAL_SRCS src/impl/unix.cc src/impl/list_ports/list_ports_osx.cc)
        else()
            list(APPEND SERIAL_SRCS src/impl/unix.cc src/impl/list_ports/list_ports_linux.cc)
        endif()
        add_library(serial ${SERIAL_SRCS})
        target_include_directories(serial PUBLIC
            $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
            $<INSTALL_INTERFACE:include>
        )
        if(WIN32)
            target_link_libraries(serial PUBLIC advapi32 setupapi)
            if(BUILD_SHARED_LIBS)
                set_target_properties(serial PROPERTIES WINDOWS_EXPORT_ALL_SYMBOLS ON)
            endif()
        elseif(APPLE)
            target_link_libraries(serial PUBLIC "-framework IOKit" "-framework Foundation")
        elseif(CMAKE_SYSTEM_NAME STREQUAL "Linux")
            target_link_libraries(serial PUBLIC rt pthread)
        endif()
        install(TARGETS serial RUNTIME DESTINATION bin LIBRARY DESTINATION lib ARCHIVE DESTINATION lib)
        install(DIRECTORY include/serial DESTINATION include)
        CMAKE
    );
    #
    my @configs = ( '-DCMAKE_BUILD_TYPE=' . ( $ctx->is_debug ? 'Debug' : 'Release' ), '-DBUILD_SHARED_LIBS=' . ( $ctx->is_shared ? 'ON' : 'OFF' ) );
    $ctx->cmake_install( \@configs );
};
#
on_test sub ($ctx) {
    die "serial C++ snippet test failed\n" unless $ctx->check_cxxsnippets(
        <<~'CPP', includes => 'serial/serial.h'
        void test() {
            serial::list_ports();
        }
        CPP
    );
};
