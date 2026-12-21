use xenofile;
#
name 'libgit2cpp';
homepage 'https://github.com/AndreyG/libgit2cpp';
description 'C++ wrapper for libgit2';
#
add_urls 'https://github.com/AndreyG/libgit2cpp.git';
add_version '2024.06.09' =>
    { git_url => 'https://github.com/AndreyG/libgit2cpp.git', ref => 'e9651575e388d7e5832ff64955b2f3304bac33db', submodules => false };
#
add_configs boost => { type => 'bool', default => false, description => 'Use boost' };
#
add_tool_deps 'cmake';
add_tool_deps 'pkgconf',    when => sub ($ctx) { $ctx->is_subhost('windows') };
add_tool_deps 'pkg-config', when => sub ($ctx) { !$ctx->is_subhost('windows') };
add_deps 'libgit2';
#
on_load sub ($ctx) {
    if ( $ctx->is_windows || $ctx->is_mingw ) {
        $ctx->config_set( shared => false );
    }
    $ctx->add_requires('boost') if $ctx->option('boost');
};
on_install sub ($ctx) {
    $ctx->replace_in_file( 'CMakeLists.txt', 'STATIC', '', plain => true );
    my @configs = ( '-DBUNDLE_LIBGIT2=OFF', '-DBUILD_LIBGIT2CPP_EXAMPLES=OFF', '-DUSE_BOOST=' . ( $ctx->option('boost') ? 'ON' : 'OFF' ) );
    $ctx->cmake_install( \@configs );
};
on_test sub ($ctx) {
    $ctx->check_cxxsnippets(
        <<~'CPP',
            #include <git2cpp/repo.h>
            int main() {
                const char *dir = ".";
                git::Repository repo{dir};
                (void)repo.index();
                return 0;
            }
            CPP
        cxxflags => '-std=c++17'
    );
};
