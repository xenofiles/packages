use v5.40;
use xenofile;
#
name 'asmjit';
homepage 'https://asmjit.com/';
description 'AsmJit is a lightweight library for machine code generation written in C++ language.';
license 'Zlib';
driver 'cmake';
#
add_urls 'https://github.com/asmjit/asmjit.git';
add_versions
    '2024.05.21' => '55c5d6cef59619fb81014531b32f434a793cfb18',
    '2024.03.09' => '268bce7952883dec5015ae539906e9e9d7fb65a0',
    '2022.01.18' => '9a92d2f97260749f6f29dc93e53c743448f0137a',
    '2021.06.27' => 'd02235b83434943b52a6d7c57118205c5082de08',
    '2014.12.01' => '48da90ded775fa2ba0fd3f15522890ad631ad6de';
#
add_syslinks qw[pthread rt m], when => { plat => [qw(linux bsd)] };
add_tool_deps 'cmake';
#
on_check sub ($ctx) {
    die "asmjit is unsupported on iphoneos\n" if $ctx->is_plat('iphoneos');
    if ( $ctx->version eq '2014.12.01' ) {
        die "asmjit 2014.12.01 does not support arm\n"  if $ctx->is_arch(qw[a32 a64]);
        die "asmjit 2014.12.01 does not support wasm\n" if $ctx->is_plat('wasm');
    }
};
#
on_load sub ($ctx) {
    $ctx->add_defines('ASMJIT_STATIC') if $ctx->is_static;
};
#
on_install sub ($ctx) {
    my @configs = ( '-DASMJIT_STATIC=' . ( $ctx->is_shared ? 'OFF' : 'ON' ) );
    if ( $ctx->version eq '2014.12.01' ) {
        $ctx->replace_in_file(
            'src/asmjit/config.h',
            '#define _ASMJIT_CONFIG_H',
            "#define _ASMJIT_CONFIG_H\n#define ASMJIT_BUILD_X86\n#define ASMJIT_BUILD_X64",
            plain => true
        );
        push @configs, '-DCMAKE_POLICY_VERSION_MINIMUM=3.5';
    }
    $ctx->cmake_install( \@configs );
};
#
on_test sub ($ctx) {
    if ( $ctx->version eq '2014.12.01' ) {
        $ctx->check_cxxsnippets(
            <<~'CPP',
                #include <asmjit/asmjit.h>
                int main(void) {
                    asmjit::JitRuntime runtime;
                    asmjit::X86Assembler x86(&runtime, asmjit::kArchX86);
                    asmjit::X86Assembler x64(&runtime, asmjit::kArchX64);
                    x86.ret();
                    x64.ret();
                    return 0;
                }
                CPP
            cxxflags => ['-std=c++11']
        );
        return;
    }
    $ctx->check_cxxsnippets(
        <<~'CPP',
            #include <asmjit/asmjit.h>
            typedef int (*Func)(void);
            int main(void) {
                using namespace asmjit;
                JitRuntime rt;
                CodeHolder code;
                code.init(rt.environment());
                x86::Assembler a(&code);
                a.mov(x86::eax, 1);
                a.ret();
                Func fn;
                rt.add(&fn, &code);
                rt.release(fn);
                return 0;
            }
            CPP
        cxxflags => ['-std=c++17']
    );
};
