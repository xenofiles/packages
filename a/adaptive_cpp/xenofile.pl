use lib '..\..\..\..\Merge\Xeno.pm\lib', '/mnt/e/Merge/Xeno.pm/lib';
use xenofile;
use File::Basename qw[dirname];
use File::Glob     qw[bsd_glob];
use File::Spec;
#
name 'adaptive_cpp';
homepage 'https://github.com/AdaptiveCpp/AdaptiveCpp';
description 'AdaptiveCpp (formerly hipSYCL) - an independent, multi-target implementation of SYCL and C++ standard parallelism for CPUs and GPUs';
license 'BSD-2-Clause';
#
add_urls 'https://github.com/AdaptiveCpp/AdaptiveCpp/archive/refs/tags/v$(version).tar.gz';
add_version '25.10.0' => '334b16ebff373bd2841f83332c2ae9a45ec192f2cf964d5fdfe94e1140776059';
#
add_patches '25.10.0', 'patches/25.10.0/use-xrepo-opencl-headers.patch', sha256 => 'c7a646f4bd8d8b740f8f06dc9f09a296850183e71c2d11195dd1f80209ce36bc';
#
add_configs cuda   => { type => 'bool', default => false, description => 'Enable the CUDA backend. Requires a CUDA toolkit on the system.' };
add_configs rocm   => { type => 'bool', default => false, description => 'Enable the ROCm/HIP backend. Requires a ROCm installation on the system.' };
add_configs opencl => { type => 'bool', default => false, description => 'Enable the OpenCL backend.' };
#
add_tool_deps 'cmake', 'python@^3.0';
add_deps 'llvm@21.1.0[+clang,+lld,+openmp,-compiler-rt,-libcxx,-libcxxabi,-libunwind]', private => true;
add_deps 'libffi';
#
on_check sub ($ctx) {
    die "adaptive_cpp only supports linux\n" unless $ctx->is_linux;
};
#
on_load sub ($ctx) {
    if ( $ctx->option('opencl') ) {
        $ctx->add_requires(qw[opencl opencl-headers opencl-clhpp]);
    }
    $ctx->add_links(qw[acpp-rt acpp-common]);
    $ctx->add_env( PATH => 'bin' );
};
#
on_install sub ($ctx) {
    my $llvm        = $ctx->dep('llvm') // die "Missing llvm dependency\n";
    my $llvm_prefix = $llvm->prefix;
    my $clangxx     = File::Spec->catfile( $llvm_prefix, 'bin', 'clang++' );
    die "llvm dependency does not contain clang++!\n" unless -f $clangxx;
    #
    my @configs = (
        '-DACPP_COMPILER_FEATURE_PROFILE=full',
        '-DACPP_EXPERIMENTAL_LLVM=ON',
        '-DWITH_LEVEL_ZERO_BACKEND=OFF',
        '-DWITH_CUDA_BACKEND=' .   ( $ctx->option('cuda')   ? 'ON' : 'OFF' ),
        '-DWITH_ROCM_BACKEND=' .   ( $ctx->option('rocm')   ? 'ON' : 'OFF' ),
        '-DWITH_OPENCL_BACKEND=' . ( $ctx->option('opencl') ? 'ON' : 'OFF' ),
        '-DACPP_CONFIG_FILE_GLOBAL_INSTALLATION=OFF',
        '-DLLVM_DIR=' . File::Spec->catdir( $llvm_prefix, 'lib', 'cmake', 'llvm' )
    );
    #
    if ( $ctx->option('opencl') ) {
        push @configs, '-DOpenCL_ROOT=' . $ctx->dep('opencl')->prefix,
            '-DACPP_OCL_HEADERS_INCLUDE_DIR=' . ( $ctx->dep('opencl-headers')->include_dirs )[0],
            '-DACPP_OCL_CLHPP_INCLUDE_DIR=' . ( $ctx->dep('opencl-clhpp')->include_dirs )[0];
    }
    if ( $ctx->option('rocm') ) {
        push @configs, '-DROCM_PATH=' . ( $ENV{ROCM_PATH} || '/opt/rocm' );
    }
    #
    $ctx->cmake_install( \@configs );
    #
    my @llvm_libdirs = ( File::Spec->catdir( $llvm_prefix, 'lib' ) );
    for my $libomp ( sort bsd_glob( File::Spec->catfile( $llvm_prefix, 'lib', '*', 'libomp.so' ) ) ) {
        unshift @llvm_libdirs, dirname($libomp);
    }
    my $rpaths  = join ' ', map {"-Wl,-rpath,$_"} @llvm_libdirs;
    my $corecfg = File::Spec->catfile( $ctx->stage_dir, 'etc', 'AdaptiveCpp', 'acpp-core.json' );
    if ( -f $corecfg ) {
        my $txt = Xeno::Util::read_text($corecfg);
        $txt =~ s/"default-cpu-cxx"\s*:\s*"[^"]*"/"default-cpu-cxx" : "$clangxx"/g;
        $txt =~ s/"default-omp-link-line"\s*:\s*"[^"]*"/"default-omp-link-line" : "-fopenmp $rpaths"/g;
        $txt =~ s/"default-sequential-link-line"\s*:\s*"[^"]*"/"default-sequential-link-line" : "$rpaths"/g;
        Xeno::Util::write_text( $corecfg, $txt );
    }
    #
    $ctx->add_include_dirs( File::Spec->catdir( $ctx->stage_dir, 'include', 'AdaptiveCpp' ) );
    $ctx->add_lib_dirs( File::Spec->catdir( $ctx->stage_dir, 'lib' ) );
};
#
on_test sub ($ctx) {
    my $acpp = File::Spec->catfile( $ctx->stage_dir, 'bin', 'acpp' );
    die "acpp driver not installed!\n" unless -f $acpp;
    $ctx->run( 'python3', $acpp, '--version' );
    $ctx->check_cxxsnippets(
        <<~'CPP',
            #include <sycl/sycl.hpp>
            int main() {
                sycl::queue q;
                return 0;
            }
            CPP
        cxxflags => '-std=c++17'
    );
};
