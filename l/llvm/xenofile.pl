use lib '..\..\..\..\Merge\Xeno.pm\lib', '/mnt/e/Merge/Xeno.pm/lib';
use xenofile;
use File::Spec;
#
name 'llvm';
kind 'toolchain';
homepage 'https://llvm.org/';
description 'The LLVM Compiler Infrastructure';
#
add_configs shared              => { type => 'bool', default => false, readonly    => true, description => 'Build shared library.' };
add_configs all                 => { type => 'bool', default => false, description => 'Enable all projects.' };
add_configs bolt                => { type => 'bool', default => false, description => 'Enable bolt project.' };
add_configs clang               => { type => 'bool', default => true,  description => 'Enable clang project.' };
add_configs 'clang-tools-extra' => { type => 'bool', default => false, description => 'Enable extra clang tools project.' };
add_configs libclc              => { type => 'bool', default => false, description => 'Enable libclc project.' };
add_configs lld                 => { type => 'bool', default => false, description => 'Enable lld project.' };
add_configs lldb                => { type => 'bool', default => false, description => 'Enable lldb project.' };
add_configs polly               => { type => 'bool', default => false, description => 'Enable polly project.' };
add_configs pstl                => { type => 'bool', default => false, description => 'Enable pstl project.' };
add_configs mlir                => { type => 'bool', default => false, description => 'Enable mlir project.' };
add_configs flang               => { type => 'bool', default => false, description => 'Enable flang project.' };
add_configs 'compiler-rt'       => { type => 'bool', default => true,  description => 'Enable compiler-rt runtime.' };
add_configs libunwind           => { type => 'bool', default => true,  description => 'Enable libunwind runtime.' };
add_configs libc                => { type => 'bool', default => false, description => 'Enable libc runtime.' };
add_configs libcxx              => { type => 'bool', default => true,  description => 'Enable libcxx runtime.' };
add_configs libcxxabi           => { type => 'bool', default => true,  description => 'Enable libcxxabi runtime.' };
add_configs openmp              => { type => 'bool', default => false, description => 'Enable openmp runtime.' };
#
add_schemes 'binary', 'source';
#
my $IS_BIN = sub ($ctx) { ( $ctx->option('scheme') // 'binary' ) eq 'binary' };
my $IS_SRC = sub ($ctx) { ( $ctx->option('scheme') // 'binary' ) eq 'source' };
#
my %BIN_WIN_X86 = (
    '11.0.0' => '268043ae0b656cf6272ccb9b8e3f21f51170b74ed8997ddc0b99587983b821ca',
    '14.0.0' => '63afc3c472cb279978c5a7efc25b8783a700aeb416df67886b7057eba52a8742',
    '15.0.7' => '8dbabb2194404220f8641b4b18b24b36eca0ae751380c23fc7743097e205b95f',
    '16.0.6' => '5e1f560f75e7a4c7a6509cf7d9a28b4543e7afcb4bcf4f747e9f208f0efa6818',
    '17.0.6' => 'ce78b510603cb3b347788d2f52978e971cf5f55559151ca13a73fd400ad80c41',
    '18.1.1' => '1e21b088b1f86aebb4a2e4ad473d1892dccab53ecbe06947f31c6fa56a078bf5',
    '21.1.0' => '36b9a55e237b2db404aa621aacb8538b56dabc6f49b8927dc1109e8123524d5f'
);
for my $v ( sort keys %BIN_WIN_X86 ) {
    add_version
        $v => {
        url              => "https://github.com/xmake-mirror/llvm-windows/releases/download/$v/clang+llvm-$v-win32.zip",
        sha256           => $BIN_WIN_X86{$v},
        strip_components => 1
        },
        when => sub ($ctx) { $IS_BIN->($ctx) && $ctx->is_windows && $ctx->is_arch('x86') };
}
#
my %BIN_WIN_X64_ARCHIVE = (
    '23.1.4' => '854bffcfc84528e0ee92490ff5c178920abd358a79c3e98f053e41e3e8e4c6d2',
    '22.1.8' => 'd96c2cc1736f4eb7fa43cb9bbdf56d93551a9ae0a9aadb9c99c3c3b2b712a234',
    '21.1.8' => '749d22f565fcd5718dbed06512572d0e5353b502c03fe1f7f17ee8b8aca21a47',
    '21.1.0' => '751aab63f074f041883a5317ad100dbe1e60794693f896df83958824cbc4962a',
    '20.1.8' => 'f229769f11d6a6edc8ada599c0cda964b7dee6ab1a08c6cf9dd7f513e85b107f',
    '19.1.7' => 'b4557b4f012161f56a2f5d9e877ab9635cafd7a08f7affe14829bd60c9d357f0',
    '18.1.8' => '22c5907db053026cc2a8ff96d21c0f642a90d24d66c23c6d28ee7b1d572b82e8',
    '18.1.1' => '79ea242c0fbd66c632ed3aaebf6f821c1e4c03140497c67ea750443eb36bfc5d'
);
for my $v ( sort keys %BIN_WIN_X64_ARCHIVE ) {
    add_version
        $v => {
        url              => "https://github.com/llvm/llvm-project/releases/download/llvmorg-$v/clang+llvm-$v-x86_64-pc-windows-msvc.tar.xz",
        sha256           => $BIN_WIN_X64_ARCHIVE{$v},
        strip_components => 1
        },
        when => sub ($ctx) { $IS_BIN->($ctx) && $ctx->is_windows && $ctx->is_arch('x64') };
}
#
my %BIN_WIN_X64_MIRROR = (
    '11.0.0' => 'db5b3a44f8f784ebc71f716b54eb63c0d8d21aead12449f36291ab00820271c7',
    '14.0.0' => 'c1e1ddf11aa73c58073956d9217086550544328ed5e6ec64c1a709badb231711',
    '15.0.7' => '7d29ca82f8b73e9973209e90428ec9f3fbd3b01925bd26e34f59e959e9ea7eb3',
    '16.0.6' => '7adb1a630b6cc676a4b983aca9b01e67f770556c6e960e9ee9aa7752c8beb8a3',
    '17.0.6' => 'c480a4c280234b91f7796a1b73b18134ae62fe7c88d2d0c33312d33cb2999187'
);
for my $v ( sort keys %BIN_WIN_X64_MIRROR ) {
    add_version
        $v => {
        url              => "https://github.com/xmake-mirror/llvm-windows/releases/download/$v/clang+llvm-$v-win64.zip",
        sha256           => $BIN_WIN_X64_MIRROR{$v},
        strip_components => 1
        },
        when => sub ($ctx) { $IS_BIN->($ctx) && $ctx->is_windows && $ctx->is_arch('x64') };
}
#
my %BIN_WIN_ARM64 = (
    '23.1.4' => 'f0d2e32424850ffb9b6aef190587a8298353d858a8a7260f490c173fe98d6811',
    '22.1.8' => 'de718c58ebbc5f61d58c17b90457fcf42983bc2c4a4aba3e010d108713bfd7f1',
    '21.1.8' => 'f214b1226d8de005b5f691dd29d9dfea2b49e22d0de445429916173dbb626f7f',
    '21.1.0' => 'c2869e4173ed18185fa599174faeedab3fdaaf1fd86926d4b62df9bf137bef53',
    '20.1.8' => '0df3e81e8fe26370dd2b60b9e009d81cd130d3fdc41b257434aa663c5d9f0c13'
);
for my $v ( sort keys %BIN_WIN_ARM64 ) {
    add_version
        $v => {
        url              => "https://github.com/llvm/llvm-project/releases/download/llvmorg-$v/clang+llvm-$v-aarch64-pc-windows-msvc.tar.xz",
        sha256           => $BIN_WIN_ARM64{$v},
        strip_components => 1
        },
        when => sub ($ctx) { $IS_BIN->($ctx) && $ctx->is_windows && $ctx->is_arch('a64') };
}
#
my %BIN_MAC_ARM64 = (
    '23.1.4' => '5d3179db39adeca5b17a34d82708fe976bc60e055b05fe557878fb3fb64d39ef',
    '22.1.8' => 'f260f4f7c0d430828a81ae8a3826a1d63fc0963ec2459489308cc23b1f7eab4f',
    '21.1.8' => 'b95bdd32a33a81ee4d40363aaeb26728a26783fcef26a4d80f65457433ea4669',
    '20.1.8' => 'a9a22f450d35f1f73cd61ab6a17c6f27d8f6051d56197395c1eb397f0c9bbec4',
    '19.1.7' => 'd93bf12952d89fe4ec7501c40475718b722407da6a8d651f05c995863468e570'
);
for my $v ( sort keys %BIN_MAC_ARM64 ) {
    add_version
        $v => {
        url              => "https://github.com/llvm/llvm-project/releases/download/llvmorg-$v/LLVM-$v-macOS-ARM64.tar.xz",
        sha256           => $BIN_MAC_ARM64{$v},
        strip_components => 1
        },
        when => sub ($ctx) { $IS_BIN->($ctx) && $ctx->is_plat('macosx') && $ctx->is_arch('a64') };
}
add_version
    '18.1.8' => {
    url              => 'https://github.com/llvm/llvm-project/releases/download/llvmorg-18.1.8/clang+llvm-18.1.8-arm64-apple-macos11.tar.xz',
    sha256           => '4573b7f25f46d2a9c8882993f091c52f416c83271db6f5b213c93f0bd0346a10',
    strip_components => 1
    },
    when => sub ($ctx) { $IS_BIN->($ctx) && $ctx->is_plat('macosx') && $ctx->is_arch('a64') };
#
my %BIN_LINUX_X64 = (
    '23.1.4' => '25d814fda50d5fb0084b42be09605d8b1595d49d5e2e03a3345d7e112ff6f9f3',
    '22.1.8' => 'df0e1ecf16caf3489a272a5eea4eec9b0d82878f6477fa309504f918a0006384',
    '21.1.8' => 'b3b7f2801d15d50736acea3c73982994d025b01c2f035b91ae3b49d1b575732b',
    '20.1.8' => '1ead36b3dfcb774b57be530df42bec70ab2d239fbce9889447c7a29a4ddc1ae6',
    '19.1.7' => '4a5ec53951a584ed36f80240f6fbf8fdd46b4cf6c7ee87cc2d5018dc37caf679'
);
for my $v ( sort keys %BIN_LINUX_X64 ) {
    add_version
        $v => {
        url              => "https://github.com/llvm/llvm-project/releases/download/llvmorg-$v/LLVM-$v-Linux-X64.tar.xz",
        sha256           => $BIN_LINUX_X64{$v},
        strip_components => 1
        },
        when => sub ($ctx) { $IS_BIN->($ctx) && $ctx->is_linux && $ctx->is_arch('x64') };
}
add_version
    '18.1.8' => {
    url    => 'https://github.com/llvm/llvm-project/releases/download/llvmorg-18.1.8/clang+llvm-18.1.8-x86_64-linux-gnu-ubuntu-18.04.tar.xz',
    sha256 => '54ec30358afcc9fb8aa74307db3046f5187f9fb89fb37064cdde906e062ebf36',
    strip_components => 1
    },
    when => sub ($ctx) { $IS_BIN->($ctx) && $ctx->is_linux && $ctx->is_arch('x64') };
#
my %BIN_LINUX_ARM64 = (
    '23.1.4' => '9b27cf263d711aa6ebfd4045ab241d947bd09b3cd19ffa5728f48a80c9eb3a91',
    '22.1.8' => '805efad2bb91cb4967fa569e0881d10c0f69c04461cf671cccbae19f547acc34',
    '21.1.8' => '65ce0b329514e5643407db2d02a5bd34bf33d159055dafa82825c8385bd01993',
    '20.1.8' => 'b855cc17d935fdd83da82206b7a7cfc680095efd1e9e8182c4a05e761958bef8'
);
for my $v ( sort keys %BIN_LINUX_ARM64 ) {
    add_version
        $v => {
        url              => "https://github.com/llvm/llvm-project/releases/download/llvmorg-$v/LLVM-$v-Linux-ARM64.tar.xz",
        sha256           => $BIN_LINUX_ARM64{$v},
        strip_components => 1
        },
        when => sub ($ctx) { $IS_BIN->($ctx) && $ctx->is_linux && $ctx->is_arch('a64') };
}
add_version
    '19.1.7' => {
    url              => 'https://github.com/llvm/llvm-project/releases/download/llvmorg-19.1.7/clang+llvm-19.1.7-aarch64-linux-gnu.tar.xz',
    sha256           => 'a73d9326e5d756e3937df6a9f621664d76403b59119f741901106b387e53a6ae',
    strip_components => 1
    },
    when => sub ($ctx) { $IS_BIN->($ctx) && $ctx->is_linux && $ctx->is_arch('a64') };
add_version
    '18.1.8' => {
    url              => 'https://github.com/llvm/llvm-project/releases/download/llvmorg-18.1.8/clang+llvm-18.1.8-aarch64-linux-gnu.tar.xz',
    sha256           => 'dcaa1bebbfbb86953fdfbdc7f938800229f75ad26c5c9375ef242edad737d999',
    strip_components => 1
    },
    when => sub ($ctx) { $IS_BIN->($ctx) && $ctx->is_linux && $ctx->is_arch('a64') };

# Optional source scheme URL + versions.txt
add_urls
    source => 'https://github.com/llvm/llvm-project/releases/download/llvmorg-$(version)/llvm-project-$(version).src.tar.xz',
    when   => $IS_SRC;
add_versionfiles 'versions.txt', when => $IS_SRC if -f ( __FILE__ =~ s/[^\/\\]+\z/versions.txt/r );
#
my sub _llvm_base_links ($ctx) {
    my @links = qw[
        LLVMIRReader LLVMAsmParser LLVMExecutionEngine LLVMRuntimeDyld LLVMAsmPrinter LLVMDebugInfoDWARF
        LLVMGlobalISel LLVMSelectionDAG LLVMMCDisassembler LLVMPasses LLVMCodeGen LLVMipo LLVMBitWriter
        LLVMInstrumentation LLVMScalarOpts LLVMAggressiveInstCombine LLVMInstCombine LLVMVectorize
        LLVMTransformUtils LLVMTarget LLVMAnalysis LLVMProfileData LLVMObject LLVMBitReader LLVMCore
        LLVMRemarks LLVMBitstreamReader LLVMMCParser LLVMMC LLVMBinaryFormat LLVMDebugInfoCodeView
        LLVMSupport LLVMDemangle LLVMMIRParser LLVMCFGuard LLVMCFIVerify LLVMCoroutines LLVMCoverage
        LLVMDWARFLinker LLVMDWP LLVMDebugInfoGSYM LLVMDebugInfoMSF LLVMDebugInfoPDB LLVMDebuginfod
        LLVMDiff LLVMDlltoolDriver LLVMExegesis LLVMExtensions LLVMFileCheck LLVMFrontendOpenACC
        LLVMFrontendOpenMP LLVMFuzzMutate LLVMInterfaceStub LLVMInterpreter LLVMJITLink LLVMLTO
        LLVMLibDriver LLVMLineEditor LLVMLinker LLVMMCA LLVMMCJIT LLVMObjCARCOpts LLVMObjectYAML
        LLVMOption LLVMOrcJIT LLVMOrcShared LLVMOrcTargetProcess LLVMSymbolize LLVMTableGen LLVMTextAPI
        LLVMWindowsManifest LLVMXRay
    ];
    my @arch_links;

    if ( $ctx->is_arch( 'x64', 'x86' ) ) {
        @arch_links = qw[LLVMX86CodeGen LLVMX86Desc LLVMX86Info LLVMX86AsmParser LLVMX86Disassembler LLVMX86TargetMCA LLVMExegesisX86];
    }
    elsif ( $ctx->is_arch('a64') ) {
        @arch_links
            = qw[LLVMAArch64AsmParser LLVMAArch64CodeGen LLVMAArch64Desc LLVMAArch64Disassembler LLVMAArch64Info LLVMAArch64Utils LLVMExegesisAArch64];
    }
    elsif ( $ctx->is_arch('a32') ) {
        @arch_links = qw[LLVMARMAsmParser LLVMARMCodeGen LLVMARMDesc LLVMARMDisassembler LLVMARMInfo LLVMARMUtils];
    }
    elsif ( $ctx->is_arch('w32') ) {
        @arch_links
            = qw[LLVMWebAssemblyAsmParser LLVMWebAssemblyCodeGen LLVMWebAssemblyDesc LLVMWebAssemblyDisassembler LLVMWebAssemblyInfo LLVMWebAssemblyUtils];
    }
    elsif ( $ctx->is_arch('r32') ) {
        @arch_links = qw[LLVMRISCVAsmParser LLVMRISCVCodeGen LLVMRISCVDesc LLVMRISCVDisassembler LLVMRISCVInfo];
    }
    unshift @links, @arch_links if @arch_links;
    if ( $ctx->version && $ctx->version !~ /\A#/ && Xeno::Version::compare( $ctx->version, '19' ) >= 0 ) {
        push @links, qw[LLVMTableGenBasic LLVMTableGenCommon];
    }
    else {
        push @links, 'LLVMTableGenGlobalISel';
    }
    return @links;
}
#
my sub _llvm_clang_links () {
    qw[
        clang-cpp clang clangAPINotes clangARCMigrate clangAST clangASTMatchers clangAnalysis
        clangAnalysisFlowSensitive clangApplyReplacements clangBasic clangChangeNamespace clangCodeGen
        clangCrossTU clangDaemon clangDaemonTweaks clangDependencyScanning clangDirectoryWatcher clangDoc
        clangDriver clangDynamicASTMatchers clangEdit clangFormat clangFrontend clangFrontendTool
        clangHandleCXX clangHandleLLVM clangIncludeFixer clangIncludeFixerPlugin clangIndex
        clangIndexSerialization clangInterpreter clangLex clangMove clangParse clangQuery
        clangReorderFields clangRewrite clangRewriteFrontend clangSema clangSerialization
        clangStaticAnalyzerCheckers clangStaticAnalyzerCore clangStaticAnalyzerFrontend clangTesting
        clangTidy clangTidyAbseilModule clangTidyAlteraModule clangTidyAndroidModule clangTidyBoostModule
        clangTidyBugproneModule clangTidyCERTModule clangTidyConcurrencyModule clangTidyCppCoreGuidelinesModule
        clangTidyDarwinModule clangTidyFuchsiaModule clangTidyGoogleModule clangTidyHICPPModule
        clangTidyLLVMLibcModule clangTidyLLVMModule clangTidyLinuxKernelModule clangTidyMPIModule
        clangTidyMain clangTidyMiscModule clangTidyModernizeModule clangTidyObjCModule clangTidyOpenMPModule
        clangTidyPerformanceModule clangTidyPlugin clangTidyPortabilityModule clangTidyReadabilityModule
        clangTidyUtils clangTidyZirconModule clangTooling clangToolingASTDiff clangToolingCore
        clangToolingInclusions clangToolingRefactoring clangToolingSyntax clangTransformer clangdRemoteIndex
        clangdSupport clangdXpcJsonConversions clangdXpcTransport
    ];
}
#
my sub _llvm_mlir_links ($ctx) {
    my @links = qw[
        MLIRAMX MLIRAMXToLLVMIRTranslation MLIRAMXTransforms MLIRAffine MLIRAffineAnalysis
        MLIRAffineBufferizableOpInterfaceImpl MLIRAffineToStandard MLIRAffineTransforms
        MLIRAffineTransformsTestPasses MLIRAffineUtils MLIRAnalysis MLIRArithmetic MLIRArithmeticToLLVM
        MLIRArithmeticToSPIRV MLIRArithmeticTransforms MLIRAsync MLIRAsyncToLLVM MLIRAsyncTransforms
        MLIRBufferization MLIRBufferizationToMemRef MLIRBufferizationTransforms MLIRCAPIAsync
        MLIRCAPIConversion MLIRCAPIDebug MLIRCAPIExecutionEngine MLIRCAPIGPU MLIRCAPIIR
        MLIRCAPIInterfaces MLIRCAPILLVM MLIRCAPILinalg MLIRCAPIPDL MLIRCAPIQuant MLIRCAPIRegistration
        MLIRCAPISCF MLIRCAPIShape MLIRCAPISparseTensor MLIRCAPIStandard MLIRCAPITensor MLIRCAPITransforms
        MLIRCallInterfaces MLIRCastInterfaces MLIRComplex MLIRComplexToLLVM MLIRComplexToStandard
        MLIRControlFlowInterfaces MLIRCopyOpInterface MLIRDLTI MLIRDLTITestPasses MLIRDataLayoutInterfaces
        MLIRDerivedAttributeOpInterface MLIRDialect MLIRDialectUtils MLIREmitC MLIRExecutionEngine
        MLIRGPUOps MLIRGPUTestPasses MLIRGPUToGPURuntimeTransforms MLIRGPUToNVVMTransforms
        MLIRGPUToROCDLTransforms MLIRGPUToSPIRV MLIRGPUToVulkanTransforms MLIRGPUTransforms MLIRIR
        MLIRInferTypeOpInterface MLIRJitRunner MLIRLLVMCommonConversion MLIRLLVMIR MLIRLLVMIRTransforms
        MLIRLLVMToLLVMIRTranslation MLIRLinalg MLIRLinalgAnalysis MLIRLinalgBufferizableOpInterfaceImpl
        MLIRLinalgTestPasses MLIRLinalgToLLVM MLIRLinalgToSPIRV MLIRLinalgToStandard MLIRLinalgTransforms
        MLIRLinalgUtils MLIRLoopLikeInterface MLIRLspServerLib MLIRMath MLIRMathTestPasses
        MLIRMathToLLVM MLIRMathToLibm MLIRMathToSPIRV MLIRMathTransforms MLIRMemRef MLIRMemRefTestPasses
        MLIRMemRefToLLVM MLIRMemRefToSPIRV MLIRMemRefTransforms MLIRMemRefUtils MLIRMlirOptMain
        MLIRModuleBufferization MLIRNVVMIR MLIRNVVMToLLVMIRTranslation MLIROpenACC MLIROpenACCToLLVM
        MLIROpenACCToLLVMIRTranslation MLIROpenACCToSCF MLIROpenMP MLIROpenMPToLLVM
        MLIROpenMPToLLVMIRTranslation MLIROptLib MLIRPDL MLIRPDLInterp MLIRPDLLAST MLIRPDLLParser
        MLIRPDLToPDLInterp MLIRParser MLIRPass MLIRPresburger MLIRQuant MLIRROCDLIR
        MLIRROCDLToLLVMIRTranslation MLIRReconcileUnrealizedCasts MLIRReduce MLIRReduceLib MLIRRewrite
        MLIRSCF MLIRSCFTestPasses MLIRSCFToGPU MLIRSCFToOpenMP MLIRSCFToSPIRV MLIRSCFToStandard
        MLIRSCFTransforms MLIRSCFUtils MLIRSPIRV MLIRSPIRVBinaryUtils MLIRSPIRVConversion
        MLIRSPIRVDeserialization MLIRSPIRVModuleCombiner MLIRSPIRVSerialization MLIRSPIRVTestPasses
        MLIRSPIRVToLLVM MLIRSPIRVTransforms MLIRSPIRVTranslateRegistration MLIRSPIRVUtils MLIRShape
        MLIRShapeOpsTransforms MLIRShapeTestPasses MLIRShapeToStandard MLIRSideEffectInterfaces
        MLIRSparseTensor MLIRSparseTensorPipelines MLIRSparseTensorTransforms MLIRSparseTensorUtils
        MLIRStandard MLIRStandardOpsTestPasses MLIRStandardOpsTransforms MLIRStandardToLLVM
        MLIRStandardToSPIRV MLIRSupport MLIRSupportIndentedOstream MLIRTableGen MLIRTargetCpp
        MLIRTargetLLVMIRExport MLIRTargetLLVMIRImport MLIRTensor MLIRTensorInferTypeOpInterfaceImpl
        MLIRTensorTilingInterfaceImpl MLIRTensorTransforms MLIRTensorUtils MLIRTestAnalysis
        MLIRTestDialect MLIRTestIR MLIRTestPass MLIRTestReducer MLIRTestRewrite MLIRTestStandardToLLVM
        MLIRTestTransforms MLIRTilingInterface MLIRToLLVMIRTranslationRegistration MLIRTosa
        MLIRTosaTestPasses MLIRTosaToLinalg MLIRTosaToSCF MLIRTosaToStandard MLIRTosaTransforms
        MLIRTransformUtils MLIRTransforms MLIRTranslation MLIRVector MLIRVectorInterfaces
        MLIRVectorTestPasses MLIRVectorToGPU MLIRVectorToLLVM MLIRVectorToROCDL MLIRVectorToSCF
        MLIRVectorToSPIRV MLIRVectorTransforms MLIRVectorUtils MLIRViewLikeInterface
    ];

    if ( $ctx->is_arch( 'x64', 'x86' ) ) {
        push @links, qw[MLIRX86Vector MLIRX86VectorToLLVMIRTranslation MLIRX86VectorTransforms];
    }
    elsif ( $ctx->is_arch( 'a64', 'a32' ) ) {
        push @links, qw[MLIRArmNeon MLIRArmNeon2dToIntr MLIRArmNeonToLLVMIRTranslation MLIRArmSVE MLIRArmSVEToLLVMIRTranslation MLIRArmSVETransforms];
    }
    return @links;
}
#
add_component base      => ();
add_component mlir      => ( requires => ['base'] );
add_component clang     => ( requires => ['base'] );
add_component libunwind => ( requires => ['base'] );
default_components 'base';
#
on_component base      => sub ( $ctx, $comp ) { push $comp->{links}->@*, _llvm_base_links($ctx) };
on_component clang     => sub ( $ctx, $comp ) { push $comp->{links}->@*, _llvm_clang_links() };
on_component mlir      => sub ( $ctx, $comp ) { push $comp->{links}->@*, _llvm_mlir_links($ctx) };
on_component libunwind => sub ( $ctx, $comp ) { push $comp->{links}->@*, 'unwind' };
#
on_fetch sub ( $ctx, $opt ) {
    my $llvm_config = Xeno::Util::find_bin('llvm-config');
    if ( !defined($llvm_config) && $ctx->is_plat('macosx') ) {
        my ( $brew_out, $brc ) = Xeno::Util::capture_cmd( 'brew', '--prefix', 'llvm' );
        if ( $brc == 0 && $brew_out =~ /\S/ ) {
            my $cand = File::Spec->catfile( trim($brew_out), 'bin', 'llvm-config' );
            $llvm_config = $cand if -x $cand;
        }
    }
    return undef unless defined $llvm_config;
    my ( $ver, $vrc ) = Xeno::Util::capture_cmd( $llvm_config, '--version' );
    return undef unless $vrc == 0 && $ver =~ /\S/;
    $ver = trim($ver);
    my ( $libdir, $lrc ) = Xeno::Util::capture_cmd( $llvm_config, '--libdir' );
    my ( $incdir, $irc ) = Xeno::Util::capture_cmd( $llvm_config, '--includedir' );
    return { version => $ver } unless $lrc == 0 && $irc == 0;
    $libdir = trim($libdir);
    $incdir = trim($incdir);
    return { version => $ver, include_dirs => [$incdir], lib_dirs => [$libdir] };
};
on_load sub ($ctx) {
    $ctx->add_env( PATH => 'bin' );
    if ( ( $ctx->option('scheme') // 'binary' ) eq 'source' ) {
        if ( !$ctx->is_plat(qw[windows msys]) ) {
            $ctx->add_requires_tool( 'cmake', 'python@^3.0' );
            $ctx->add_requires(qw[zlib libffi]);
        }
        $ctx->add_requires('binutils') if $ctx->is_linux;
        $ctx->add_requires('libelf')   if $ctx->is_plat(qw[linux bsd]) && $ctx->option('openmp');
    }
};
on_install sub ($ctx) {
    if ( ( $ctx->option('scheme') // 'binary' ) eq 'binary' ) {
        $ctx->run_driver('archive');
        return;
    }
    #
    my @projects = grep { $ctx->option('all') || $ctx->option($_) } qw[bolt clang clang-tools-extra libclc lld lldb polly pstl mlir flang];
    my @runtimes = grep { $ctx->option('all') || $ctx->option($_) } qw[compiler-rt libunwind libc libcxx libcxxabi openmp];
    #
    my @configs = (
        '-DLLVM_ENABLE_PROJECTS=' . join( ';', @projects ), '-DLLVM_ENABLE_RUNTIMES=' . join( ';', @runtimes ),
        '-DLLVM_INCLUDE_TESTS=OFF',                         '-DLLVM_INCLUDE_EXAMPLES=OFF'
    );
    $ctx->cmake_install( \@configs, subdir => 'llvm' );
};
on_test sub ($ctx) {
    return if $ctx->is_cross;
    $ctx->run( 'llvm-config', '--version' ) unless $ctx->is_windows;
    $ctx->run( 'clang',       '--version' ) if $ctx->option('clang');
};
