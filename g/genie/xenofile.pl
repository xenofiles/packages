use v5.40;
use File::Basename qw[basename];
use File::Spec;
use xenofile;
#
name 'genie';
kind 'binary';
homepage 'https://github.com/bkaradzic/GENie';
description 'GENie - Project generator tool';
license 'BSD-3-Clause';
#
add_urls 'https://github.com/bkaradzic/GENie.git';
add_versions
    '1160' => 'f9bd455a8439dbcb807816c0be9e4aedf5991bc3',
    '1165' => '5461c5ab94d0365c40031fef8f459b9c21b4d37a',
    '1170' => '22cc907a4351db46c55f73e6aa901f1b2f0c52ad',
    '1204' => '5c323f617444db5d77881108c665a1538546b74e';
#
add_configs debug => { type => 'bool', default => false, readonly => true, description => 'Enable debug scripts.' };
add_tool_deps 'cmake';
#
on_check sub ($ctx) {
    die "genie is unsupported on " . $ctx->plat . "\n" unless $ctx->is_plat(qw[windows msys mingw cygwin macosx linux bsd]);
};
#
on_install sub ($ctx) {
    my ($lua_dir) = grep { -d $_ && basename($_) =~ /\Alua-\d+\.\d+\.\d+\z/ } glob( File::Spec->catdir( $ctx->src_dir, 'src', 'host', '*' ) );
    die "lua directory not found under src/host/\n" unless defined $lua_dir;
    my $lua_src = 'src/host/' . basename($lua_dir) . '/src';
    my $cmake   = <<"CMAKE";
cmake_minimum_required(VERSION 3.15)
project(genie LANGUAGES C)

file(GLOB GENIE_HOST_SRCS "src/host/*.c")
file(GLOB GENIE_LUA_SRCS  "$lua_src/*.c")
list(FILTER GENIE_LUA_SRCS EXCLUDE REGEX "/(lua|luac)\\\\.c\$")

add_executable(genie \${GENIE_HOST_SRCS} \${GENIE_LUA_SRCS})
target_include_directories(genie PRIVATE "$lua_src")
target_compile_definitions(genie PRIVATE LUA_COMPAT_MODULE)

if(WIN32)
    target_link_libraries(genie PRIVATE ole32)
elseif(APPLE)
    target_compile_definitions(genie PRIVATE LUA_USE_MACOSX)
    target_link_libraries(genie PRIVATE "-framework CoreServices")
elseif(CMAKE_SYSTEM_NAME STREQUAL "Linux")
    target_compile_definitions(genie PRIVATE LUA_USE_POSIX LUA_USE_DLOPEN _FILE_OFFSET_BITS=64)
    target_link_libraries(genie PRIVATE dl m)
else()
    target_compile_definitions(genie PRIVATE LUA_USE_POSIX LUA_USE_DLOPEN)
    target_link_libraries(genie PRIVATE m)
endif()

install(TARGETS genie RUNTIME DESTINATION bin)
CMAKE
    Xeno::Util::write_bytes( File::Spec->catfile( $ctx->src_dir, 'CMakeLists.txt' ), $cmake );
    $ctx->cmake_install();
};
#
on_test sub ($ctx) {
    my $bin = $ctx->tool_bin('genie') // File::Spec->catfile( $ctx->stage_dir, 'bin', $ctx->is_windows ? 'genie.exe' : 'genie' );
    my ( $out, $rc ) = Xeno::Util::capture_cmd( $bin, '--version' );
    die "genie --version failed\n" unless ( $out // '' ) =~ /GENie - Project generator tool/;
};
