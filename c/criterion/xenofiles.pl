use xenofile;
use File::Path qw[remove_tree];
use File::Spec;
#
name 'criterion';
homepage 'https://github.com/Snaipe/Criterion';
description 'A cross-platform C and C++ unit testing framework for the 21st century';
license 'MIT';
#
add_urls 'https://github.com/Snaipe/Criterion/archive/refs/tags/$(version).tar.gz', 'https://github.com/Snaipe/Criterion.git';
#
add_versions
    'v2.4.3' => '6d924ee5eeaaaed7762ab968f560b9ff543fc3473aa949bf53ac56a2a1a9416c',
    'v2.4.2' => '83e1a39c8c519fbef0d64057dc61c8100b3a5741595788c9f094bba2eeeef0df';
#
add_configs i18n => { type => 'bool', default => false, description => 'Enable i18n' };
#
add_syslinks qw[ws2_32 mswsock], when => { plat => [qw(windows mingw)] };
add_syslinks qw[m pthread rt],   when => { plat => [qw(linux bsd)] };
#
add_tool_deps 'meson',      'ninja', 'python@^3.0';
add_tool_deps 'pkgconf',    when => sub ($ctx) { $ctx->is_subhost('windows') };
add_tool_deps 'pkg-config', when => sub ($ctx) { !$ctx->is_subhost('windows') };
#
add_deps qw[debugbreak klib libffi nanopb nanomsg libgit2 pcre2 llhttp];
add_deps 'wingetopt', when => sub ($ctx) { $ctx->is_subhost('windows') && !$ctx->is_android };
add_deps 'openssl3',  when => sub ($ctx) { !$ctx->is_windows           && !$ctx->is_mingw };
#
on_check sub ($ctx) {
    die "criterion does not support wasm\n" if $ctx->is_wasm;
};
on_load sub ($ctx) {
    if ( $ctx->is_bsd && $ctx->is_shared ) {
        $ctx->add_requires('boxfort[+shared]');
    }
    else {
        $ctx->add_requires('boxfort');
    }
};
on_install sub ($ctx) {
    my $subproj = File::Spec->catdir( $ctx->src_dir, 'subprojects' );
    remove_tree($subproj) if -d $subproj;

    # Inlined from xmake-repo patch.lua
    $ctx->replace_in_file( 'src/meson.build', 'libcriterion = both_libraries',              'libcriterion = library', plain => true );
    $ctx->replace_in_file( 'meson.build',     "git = find_program('git', required: false)", '',                       plain => true );
    $ctx->replace_in_file( 'meson.build',     'if git.found() and is_git_repo',             'if false',               plain => true );
    $ctx->replace_in_file(
        'meson.build',
        "nanopb = dependency('nanopb', required: get_option('wrap_mode') == 'nofallback', method: 'cmake',",
        "nanopb = dependency('nanopb', method: 'pkg-config')",
        plain => true
    );
    $ctx->replace_in_file( 'meson.build', "modules: ['nanopb::protobuf-nanopb-static'])", '', plain => true );
    $ctx->replace_in_file(
        'meson.build',
        "libgit2 = dependency('libgit2', required: get_option('wrap_mode') == 'nofallback')",
        "libgit2 = dependency('libgit2', method: 'pkg-config')",
        plain => true
    );
    #
    if ( $ctx->is_windows || $ctx->is_mingw ) {
        $ctx->replace_in_file( 'src/compat/path.c', 'defined (HAVE_GETCWD)',              '0', plain => true );
        $ctx->replace_in_file( 'src/compat/path.c', 'defined (HAVE_GETCURRENTDIRECTORY)', '1', plain => true );
        if ( $ctx->is_static ) {
            if ( $ctx->is_mingw ) {
                $ctx->replace_in_file(
                    'include/criterion/internal/common.h',
                    'CR_ATTRIBUTE(dllimport)',
                    '__attribute__((visibility("default")))',
                    plain => true
                );
            }
            else {
                $ctx->replace_in_file( 'include/criterion/internal/common.h', '__declspec(dllimport)', '', plain => true );
            }
        }
        $ctx->replace_in_file( 'src/entry/params.c', '#ifdef HAVE_ISATTY', '#if 0',    plain => true );
        $ctx->replace_in_file( 'src/entry/params.c', 'opts[]',             'opts[28]', plain => true );
    }
    else {
        $ctx->replace_in_file( 'src/compat/path.c', 'defined (HAVE_GETCWD)',              '1', plain => true );
        $ctx->replace_in_file( 'src/compat/path.c', 'defined (HAVE_GETCURRENTDIRECTORY)', '0', plain => true );
    }
    #
    if ( $ctx->is_android ) {
        $ctx->replace_in_file( 'src/mutex.h',         '# define tls',                  '# define THREAD_LOCAL',                  plain => true );
        $ctx->replace_in_file( 'src/compat/strtok.c', 'static tls Type *state = NULL', 'static THREAD_LOCAL Type *state = NULL', plain => true );
    }
    #
    my $py = $ctx->tool_bin('python') // ( $ctx->is_windows ? 'python' : 'python3' );
    $ctx->run( $py, '-m', 'pip', 'install', 'protobuf==5.29.3', 'nanopb==0.4.9.1' );
    #
    my %opt;
    $opt{cflags}  = ['-Wno-error=incompatible-function-pointer-types'] if $ctx->is_bsd;
    $opt{cxflags} = ['/utf-8']                                         if $ctx->is_msvc;
    #
    my @configs = ( '-Dtests=false', '-Dsamples=false', '-Dc_std=c11', '-Di18n=' . ( $ctx->option('i18n') ? 'enabled' : 'disabled' ) );
    $ctx->meson_install( \@configs, %opt );
};
on_test sub ($ctx) {
    $ctx->has_cfuncs( 'criterion_handle_args', includes => 'criterion/criterion.h' ) or die "criterion_handle_args link test failed\n";
};
