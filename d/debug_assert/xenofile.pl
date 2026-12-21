use xenofile;
#
name 'debug_assert';
kind 'header_only';
homepage 'http://foonathan.net/blog/2016/09/16/assertions.html';
description 'Simple, flexible and modular assertion macro.';
license 'zlib';
#
add_urls 'https://github.com/foonathan/debug_assert/archive/refs/tags/$(version).tar.gz', 'https://github.com/foonathan/debug_assert.git';
#
add_version 'v1.3.4' => '6d8749eaa6b571b6b53e2355ed0e916a83842cd623ce7e5f65b521ec71b70454';
#
add_tool_deps 'cmake';
#
on_install sub ($ctx) {
    $ctx->cmake_install;
};
on_test sub ($ctx) {
    $ctx->check_cxxsnippets(
        <<~'CPP',
            #include <debug_assert.hpp>
            #include <iostream>

            struct module_a : debug_assert::default_handler, debug_assert::set_level<1> {};

            int main() {
                int x = 1;
                DEBUG_ASSERT(&x, module_a{});
                DEBUG_ASSERT(2 + 2 == 4, module_a{}, debug_assert::level<2>{});
                return 0;
            }
            CPP
        cxxflags => '-std=c++11'
    );
};
