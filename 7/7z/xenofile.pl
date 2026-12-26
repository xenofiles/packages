use lib '../../../Xeno.pm/lib';
use v5.40;
use File::Copy qw[copy];
use File::Path qw[make_path];
use File::Spec ();
use xenofile;
use Xeno::Util ();
name '7z';
kind 'binary';
homepage 'https://www.7-zip.org/';
description 'A file archiver with a high compression ratio.';
license 'LGPL-2.1-or-later';
add_urls( archive => 'https://github.com/xmake-mirror/7zip/releases/download/$(version)/7z$(version)-x64.zip' );
add_version '19.00' => sub ($ctx) {
    if ( $ctx->is_windows ) {
        my $suf = $ctx->is_arch('x86') ? 'x86' : 'x64';
        my %sha = (
            x64 => 'fc21cf510d70a69bfa8e5b0449fe0a054fb76e2f8bd568364821f319c8b1d86d',
            x86 => 'f84fab081a2d8a6b5868a2eaf01cd56017363fb24560259cea80567f8062334f'
        );
        return {
            url              => "https://github.com/xmake-mirror/7zip/releases/download/19.00/7z19.00-$suf.zip",
            sha256           => $sha{$suf},
            strip_components => 0,
            driver           => 'archive'
        };
    }
    return { git_url => 'https://github.com/xmake-mirror/7zip.git', ref => '21.02', driver => 'custom' };
};
on_install sub ($ctx) {
    my $bin = File::Spec->catdir( $ctx->stage_dir, 'bin' );
    make_path($bin);
    if ( $ctx->is_windows ) {
        Xeno::Util::copy_tree( $ctx->src_dir, $bin );
        return;
    }
    my $makefile = File::Spec->catfile( $ctx->src_dir, 'CPP', '7zip', '7zip_gcc.mak' );
    if ( -f $makefile ) {
        my $txt = Xeno::Util::read_bytes($makefile);
        $txt =~ s/CFLAGS_WARN_WALL = -Wall -Werror -Wextra/CFLAGS_WARN_WALL = -Wall -Wextra/g;
        $txt =~ s/([\s=])-s(?=\s|\z)/$1/gm if $ctx->is_apple;
        Xeno::Util::write_bytes( $makefile, $txt );
    }
    if ( $ctx->is_bsd || $ctx->is_plat('cygwin') ) {
        my $threads_h = File::Spec->catfile( $ctx->src_dir, 'C', 'Threads.h' );
        if ( -f $threads_h ) {
            my $th = Xeno::Util::read_bytes($threads_h);
            $th =~ s/typedef\s+cpu_set_t\s+CCpuSet\s*;/typedef int CCpuSet;/g;
            $th =~ s/CPU_ZERO\s*\(([^)]+)\)/(*($1) = 0)/g;
            $th =~ s/CPU_SET\s*\([^,]+,\s*([^)]+)\)/(*($1) = 1)/g;
            $th =~ s/CPU_ISSET\s*\([^)]+\)/(1)/g;
            Xeno::Util::write_bytes( $threads_h, $th );
        }
        my $threads_c = File::Spec->catfile( $ctx->src_dir, 'C', 'Threads.c' );
        if ( -f $threads_c ) {
            my $tc = Xeno::Util::read_bytes($threads_c);
            $tc =~ s/\bpthread_attr_setaffinity_np\s*(\((?:[^()]+|(?1))*\))/((void)(cpuSet), 0)/g;
            Xeno::Util::write_bytes( $threads_c, $tc );
        }
        my $sys_h = File::Spec->catfile( $ctx->src_dir, 'CPP', 'Windows', 'System.h' );
        if ( -f $sys_h ) {
            my $sh = Xeno::Util::read_bytes($sys_h);
            $sh =~ s/\bCPU_COUNT\s*(\((?:[^()]+|(?1))*\))/1/g;
            $sh =~ s/\bsched_setaffinity\s*(\((?:[^()]+|(?1))*\))/-1/g;
            Xeno::Util::write_bytes( $sys_h, $sh );
        }
        my $sys_info = File::Spec->catfile( $ctx->src_dir, 'CPP', 'Windows', 'SystemInfo.cpp' );
        if ( -f $sys_info ) {
            my $si = Xeno::Util::read_bytes($sys_info);
            $si =~ s/#elif\s+!defined\(_AIX\)/#elif defined(__linux__)/g;
            Xeno::Util::write_bytes( $sys_info, $si );
        }
        my $sys_cpp = File::Spec->catfile( $ctx->src_dir, 'CPP', 'Windows', 'System.cpp' );
        if ( -f $sys_cpp ) {
            my $sc = Xeno::Util::read_bytes($sys_cpp);
            $sc =~ s/\bsched_getaffinity\s*(\((?:[^()]+|(?1))*\))/-1/g;
            if ( $ctx->is_bsd ) {
                my $shim = <<'CPP';
#include <unistd.h>
struct xeno_sysinfo { unsigned long long totalram; unsigned mem_unit; };
static inline int xeno_sysinfo_fn(struct xeno_sysinfo *info) {
#ifdef _SC_PHYS_PAGES
  long pages = sysconf(_SC_PHYS_PAGES);
  long ps = sysconf(_SC_PAGESIZE);
  if (pages > 0 && ps > 0) {
    info->totalram = (unsigned long long)pages;
    info->mem_unit = (unsigned)ps;
    return 0;
  }
#endif
  return -1;
}
CPP
                $sc =~ s/#include\s+<sys\/sysinfo\.h>/$shim/g;
                $sc =~ s/\bstruct\s+sysinfo\b/struct xeno_sysinfo/g;
                $sc =~ s/::sysinfo\s*\(/xeno_sysinfo_fn(/g;
            }
            Xeno::Util::write_bytes( $sys_cpp, $sc );
        }
    }
    if ( $ctx->is_bsd ) {
        my $cpu_arch = File::Spec->catfile( $ctx->src_dir, 'C', 'CpuArch.c' );
        if ( -f $cpu_arch ) {
            my $ca = Xeno::Util::read_bytes($cpu_arch);
            $ca =~ s/#include\s+<sys\/auxv\.h>//g;
            $ca =~ s/#include\s+<asm\/hwcap\.h>//g;
            $ca =~ s/#define\s+USE_HWCAP\b/#undef USE_HWCAP/g;
            Xeno::Util::write_bytes( $cpu_arch, $ca );
        }
    }
    $ctx->replace_in_file( 'CPP/7zip/7zip_gcc.mak', '-ldl', '', plain => true ) if $ctx->is_bsd;
    my $make_bin = $ctx->is_bsd ? ( $ctx->tool_bin('gmake') // $ctx->tool_bin('make') // 'gmake' ) :
        ( $ctx->tool_bin('make') // $ctx->tool_bin('gmake') // 'make' );
    my $alone2 = File::Spec->catdir( $ctx->src_dir, 'CPP', '7zip', 'Bundles', 'Alone2' );
    $ctx->run_in( $alone2, $make_bin, '-j' . $ctx->jobs, '-f', 'makefile.gcc' );
    my $zz = File::Spec->catfile( $alone2, '_o', '7zz' );
    $zz .= '.exe' if !-f $zz && -f "$zz.exe";
    die "Expected built binary '$zz' not found\n" unless -f $zz;
    my $ext = ( $zz =~ /\.exe\z/i ) ? '.exe' : '';
    my $dst = File::Spec->catfile( $bin, "7zz$ext" );

    if ( $ctx->is_posix ) {
        $ctx->run_in( $bin, 'install', '-m', '0755', $zz, $dst );
    }
    else {
        copy( $zz, $dst )        or die "copy '$zz' -> '$dst' failed: $!\n";
        chmod( 0755, $dst ) == 1 or die "chmod 0755 '$dst' failed: $!\n";
    }
    $ctx->run_in( $bin, 'ln', '-sf', "7zz$ext", "7z$ext" );
};
on_test sub ($ctx) {
    my $bin = File::Spec->catdir( $ctx->stage_dir, 'bin' );
    my $exe = File::Spec->catfile( $bin, $ctx->is_windows ? '7z.exe' : '7z' );
    $exe .= '.exe' if $ctx->is_plat('cygwin') && !-e $exe && -e "$exe.exe";
    die "Missing staged executable '$exe'\n" unless -e $exe;
    if ( !$ctx->is_windows && !-x $exe ) {
        my $mode = sprintf( '%04o', ( ( stat($exe) )[2] // 0 ) & 07777 );
        die "Staged executable '$exe' is not executable (mode=$mode)\n";
    }
    $ctx->run( $exe, '--help' );
};
