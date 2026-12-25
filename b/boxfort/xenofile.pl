use v5.40;
use xenofile;
#
name 'boxfort';
homepage 'https://github.com/Snaipe/BoxFort';
description 'Convenient & cross-platform sandboxing C library';
license 'MIT';
driver 'meson';
#
add_urls 'https://github.com/Snaipe/BoxFort.git';
add_versions '2024.05.02' => '1018a44e63b57e9ffc3b8b68b6c8a8aa8f342d2a';
#
add_configs arena_reopen_shm  => { type => 'bool', default => false, description => 'Reopen shared memory file in worker process' };
add_configs arena_file_backed => { type => 'bool', default => false, description => 'Use a file in tempfs to store the arena' };
#
add_syslinks qw[rt m], when => { plat => 'linux' };
add_tool_deps qw[meson ninja];
#
on_check sub ($ctx) {
    die "boxfort is unsupported on wasm\n" if $ctx->is_plat('wasm');
};
#
on_load sub ($ctx) {
    $ctx->add_defines('BXF_STATIC_LIB') if $ctx->is_static;
};
#
on_install sub ($ctx) {
    my @configs = (
        '-Dsamples=false',
        '-Dtests=false',
        '-Darena_reopen_shm=' .  ( $ctx->option('arena_reopen_shm')  ? 'true' : 'false' ),
        '-Darena_file_backed=' . ( $ctx->option('arena_file_backed') ? 'true' : 'false' )
    );
    $ctx->meson_install( \@configs );
};
#
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'bxf_arena_init', includes => 'boxfort.h' ) or die "bxf_arena_init link test failed\n";
};
