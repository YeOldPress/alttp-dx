const std = @import("std");

var sdl_include: ?[]const u8 = null;
var sdl_lib: ?[]const u8 = null;

// C sources that have not been ported to Zig yet. As modules are translated,
// they move out of this list and are referenced from zelda_zig.zig instead.
const c_sources = [_][]const u8{
    "third_party/opus-1.3.1-stripped/opus_decoder_amalgam.c",
    // FLAC and Ogg Vorbis MSU tracks: dr_flac and stb_vorbis behind a shim.
    "src/msu_codecs.c",
    // MSU packs as .7z: the LZMA SDK's reader, and a shim that streams.
    "src/msu_7z.c",
    "third_party/lzma/7zAlloc.c",
    "third_party/lzma/7zArcIn.c",
    "third_party/lzma/7zBuf.c",
    "third_party/lzma/7zCrc.c",
    "third_party/lzma/7zCrcOpt.c",
    "third_party/lzma/7zDec.c",
    "third_party/lzma/7zStream.c",
    "third_party/lzma/Bcj2.c",
    "third_party/lzma/Bra.c",
    "third_party/lzma/Bra86.c",
    "third_party/lzma/BraIA64.c",
    "third_party/lzma/CpuArch.c",
    "third_party/lzma/Delta.c",
    "third_party/lzma/Lzma2Dec.c",
    "third_party/lzma/LzmaDec.c",
};

const c_flags = [_][]const u8{
    "-std=gnu11",
    // The upstream C build used plain clang with no sanitizers. The remaining
    // third-party C reads unaligned uint16s on purpose, which zig's default
    // UBSan traps on; the Zig code uses *align(1) pointers instead, so these
    // flags now only cover third_party/.
    "-fno-sanitize=undefined",
    "-Wno-unused-but-set-variable",
    "-Wno-incompatible-pointer-types",
};

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});

    // Windows has no pkg-config by custom, so the SDL3 location can be given
    // directly. Either may be used on its own; whatever is not given falls
    // back to pkg-config and then to a bare -lSDL3.
    sdl_include = b.option(
        []const u8,
        "sdl-include",
        "Directory holding SDL3/SDL.h, for platforms without pkg-config",
    );
    sdl_lib = b.option(
        []const u8,
        "sdl-lib",
        "Directory holding the SDL3 import library or shared library",
    );
    const optimize = b.standardOptimizeOption(.{});
    // The Switch's SDL is SDL2. This builds the game against it through a
    // layer that keeps SDL3's API, so it can be tried on a desktop first.
    const use_sdl2 = b.option(bool, "sdl2", "Build the game on SDL2 through the SDL3 compatibility layer") orelse false;

    // What this build is, for the updater to hold up against what's been
    // released: the tag or "nightly", and the commit. The release workflow
    // fills these in. A build nobody named is "dev" and never offers to
    // replace itself with something off GitHub.
    const build_info = b.addOptions();
    const version = b.option([]const u8, "version", "The release tag, or nightly (default: dev)") orelse "dev";
    build_info.addOption([]const u8, "version", version);
    build_info.addOption([]const u8, "commit", b.option([]const u8, "commit", "The commit this was built from") orelse "");

    // The SNES emulation is its own module so that nothing under src/ has to
    // reach across the directory with a relative path. The dependency only
    // goes one way: snes/ never imports the game.
    const snes_mod = b.createModule(.{
        .root_source_file = b.path("snes/root.zig"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });

    // The tools play the game's music with its sound driver, which needs the
    // sound chip and nothing else. The whole module would bring the CPU, and
    // the CPU calls into the game.
    const snes_dsp_mod = b.createModule(.{
        .root_source_file = b.path("snes/dsp_root.zig"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });

    // SDL and the GL loader, translated once and shared, so every module that
    // touches SDL sees the same types. sdl.zig re-exports it as `c`.
    const sdl_c = b.addTranslateC(.{
        .root_source_file = b.path("src/sdl_c.h"),
        .target = target,
        .optimize = optimize,
    });
    sdl_c.addIncludePath(b.path("."));
    addSdlIncludes(b, sdl_c);
    const sdl_c_mod = sdl_c.createModule();

    // What the game sees as SDL. Normally that is SDL3 itself; with -Dsdl2 it
    // is compat.zig, which takes SDL3's types and constants from sdl_c and
    // implements the functions on SDL2.
    const game_sdl_mod = if (use_sdl2) blk: {
        const sdl2_c = b.addTranslateC(.{
            .root_source_file = b.path("src/platform/sdl2/sdl2_c.h"),
            .target = target,
            .optimize = optimize,
        });
        addPkgIncludes(b, sdl2_c, "sdl2");
        const m = b.createModule(.{
            .root_source_file = b.path("src/platform/sdl2/compat.zig"),
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        });
        m.addImport("sdl3", sdl_c_mod);
        m.addImport("sdl2", sdl2_c.createModule());
        break :blk m;
    } else sdl_c_mod;

    const exe = b.addExecutable(.{
        .name = "zelda3",
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });

    exe.root_module.addIncludePath(b.path("."));
    exe.root_module.addCSourceFiles(.{
        .files = &c_sources,
        .flags = &c_flags,
    });

    // The shipped zelda3.ini, built into the game so a folder or data
    // directory without one still starts. @embedFile only reaches files
    // inside a module's own directory, so the ini goes into a generated
    // module next to a one-line wrapper.
    const default_ini_files = b.addWriteFiles();
    _ = default_ini_files.addCopyFile(b.path("zelda3.ini"), "zelda3.ini");
    const default_ini = b.createModule(.{
        .root_source_file = default_ini_files.add("default_ini.zig", "pub const text = @embedFile(\"zelda3.ini\");\n"),
    });

    // A release's own notes, .github/release-notes/<tag>.md, which the start
    // menu shows once after an update to it. Nightly and dev builds have
    // none.
    const notes_files = b.addWriteFiles();
    const notes_src: []const u8 = if (std.mem.startsWith(u8, version, "v")) blk: {
        _ = notes_files.addCopyFile(b.path(b.fmt(".github/release-notes/{s}.md", .{version})), "notes.md");
        break :blk "pub const text = @embedFile(\"notes.md\");\n";
    } else "pub const text = \"\";\n";
    const release_notes = b.createModule(.{ .root_source_file = notes_files.add("release_notes.zig", notes_src) });

    // The fonts the tools window and the start menu draw with, embedded the
    // same way as the ini: Inter, cut down to Latin, and Cinzel, the start
    // page's titles, cut down to ASCII.
    const font_files = b.addWriteFiles();
    _ = font_files.addCopyFile(b.path("third_party/inter/Inter-Regular.ttf"), "Inter-Regular.ttf");
    _ = font_files.addCopyFile(b.path("third_party/inter/Inter-SemiBold.ttf"), "Inter-SemiBold.ttf");
    _ = font_files.addCopyFile(b.path("third_party/cinzel/Cinzel-SemiBold.ttf"), "Cinzel-SemiBold.ttf");
    const tools_fonts = b.createModule(.{
        .root_source_file = font_files.add("tools_fonts.zig",
            \\pub const regular = @embedFile("Inter-Regular.ttf");
            \\pub const semibold = @embedFile("Inter-SemiBold.ttf");
            \\pub const display = @embedFile("Cinzel-SemiBold.ttf");
            \\
        ),
    });

    // The ported modules compile to one object that is linked in alongside the
    // remaining C. Each one exports the same symbols its C file used to.
    const zig_obj = b.addObject(.{
        .name = "zelda_zig",
        .root_module = b.createModule(.{
            .root_source_file = b.path("zelda_zig.zig"),
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });
    zig_obj.root_module.addIncludePath(b.path("."));
    zig_obj.root_module.addImport("snes", snes_mod);
    zig_obj.root_module.addImport("sdl_c", game_sdl_mod);
    zig_obj.root_module.addImport("default_ini", default_ini);
    zig_obj.root_module.addImport("release_notes", release_notes);
    zig_obj.root_module.addImport("tools_fonts", tools_fonts);
    zig_obj.root_module.addOptions("build_info", build_info);
    exe.root_module.addObject(zig_obj);
    exe.root_module.addCSourceFile(.{ .file = b.path("src/tools_truetype.c"), .flags = &c_flags });
    if (use_sdl2) exe.root_module.addCSourceFile(.{ .file = b.path("src/platform/sdl2/files.c"), .flags = &c_flags });

    const tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("zelda_zig.zig"),
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });
    tests.root_module.addIncludePath(b.path("."));
    tests.root_module.addImport("snes", snes_mod);
    tests.root_module.addImport("sdl_c", sdl_c_mod);
    tests.root_module.addImport("default_ini", default_ini);
    tests.root_module.addImport("release_notes", release_notes);
    tests.root_module.addImport("tools_fonts", tools_fonts);
    tests.root_module.addCSourceFile(.{ .file = b.path("src/tools_truetype.c"), .flags = &c_flags });
    tests.root_module.addOptions("build_info", build_info);
    // Exercise the same C/Zig boundaries as the game while the port is in
    // progress. Real implementations replace the former panic-only stubs.
    tests.root_module.addCSourceFiles(.{
        .files = &c_sources,
        .flags = &c_flags,
    });
    const reference = b.option([]const u8, "ancilla-reference", "Original C oracle, as other/check_ancilla_parity.zig generates it");
    const test_options = b.addOptions();
    test_options.addOption(bool, "ancilla_parity", reference != null);
    tests.root_module.addOptions("build_options", test_options);
    if (reference) |path| {
        // The oracle carries its own headers from the baseline commit, so it
        // needs no include path into the (now header-free) source tree.
        tests.root_module.addCSourceFile(.{ .file = .{ .cwd_relative = path }, .flags = &c_flags });
    }
    // The CRT shaders, from GLSL to the SPIR-V, MSL and ESSL the game embeds. Only
    // needed after changing src/shaders/*.frag; the results are committed.
    const shaders_step = b.step("shaders", "Rebuild the CRT shaders (needs glslangValidator and spirv-cross)");
    for ([_][]const u8{ "crt", "ntsc", "xbr", "light_map", "light_apply" }) |name| {
        const glsl = b.fmt("src/shaders/{s}.frag", .{name});
        const spv_path = b.fmt("src/shaders/{s}.frag.spv", .{name});
        const spv = b.addSystemCommand(&.{ "glslangValidator", "-V", "--target-env", "vulkan1.0", "-o", spv_path, glsl });
        const msl = b.addSystemCommand(&.{ "spirv-cross", spv_path, "--msl", "--msl-version", "20000", "--msl-decoration-binding", "--output", b.fmt("src/shaders/{s}.frag.msl", .{name}) });
        msl.step.dependOn(&spv.step);
        shaders_step.dependOn(&msl.step);
        // OpenGL ES's, for SDL2 (src/platform/sdl2/gles.zig).
        if (std.mem.eql(u8, name, "light_apply")) continue;
        const essl = b.addSystemCommand(&.{ "spirv-cross", spv_path, "--es", "--version", "300", "--output", b.fmt("src/shaders/{s}.frag.essl", .{name}) });
        essl.step.dependOn(&spv.step);
        shaders_step.dependOn(&essl.step);
    }
    // light_apply's is the lean one, and comes with the maps it reads.
    for ([_]struct { []const u8, []const []const u8 }{
        .{ "light_apply", &.{"-DLEAN"} },
        .{ "light_soft", &.{ "-DLEAN", "-DWATER_MAP" } },
    }) |lean| {
        const spv = b.addSystemCommand(&.{ "glslangValidator", "-V", "--target-env", "vulkan1.0" });
        spv.addArgs(lean[1]);
        spv.addArg("-o");
        const spv_out = spv.addOutputFileArg("lean.spv");
        spv.addFileArg(b.path("src/shaders/light_apply.frag"));
        const essl = b.addSystemCommand(&.{"spirv-cross"});
        essl.addFileArg(spv_out);
        essl.addArgs(&.{ "--es", "--version", "300", "--output", b.fmt("src/shaders/{s}.frag.essl", .{lean[0]}) });
        shaders_step.dependOn(&essl.step);
    }

    const test_step = b.step("test", "Run tests for the ported Zig modules");
    test_step.dependOn(&b.addRunArtifact(tests).step);

    // Tests in a dependency module are not discovered through the module that
    // imports it, so the emulation gets its own run.
    const snes_tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("snes/test_root.zig"),
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });
    test_step.dependOn(&b.addRunArtifact(snes_tests).step);

    // The start menu's tests read the real zelda3.ini and need no game, so
    // they get a run of their own rooted at the menu.
    const menu_tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/menu.zig"),
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });
    menu_tests.root_module.addIncludePath(b.path("."));
    menu_tests.root_module.addImport("default_ini", default_ini);
    menu_tests.root_module.addImport("release_notes", release_notes);
    menu_tests.root_module.addImport("tools_fonts", tools_fonts);
    menu_tests.root_module.addCSourceFile(.{ .file = b.path("src/tools_truetype.c"), .flags = &c_flags });
    // The tools convert MSU packs to FLAC, check the result decodes, and play
    // packs' tracks with the MSU-1 player (msu1.zig), which reads Opuz too.
    menu_tests.root_module.addCSourceFiles(.{ .files = &c_sources, .flags = &c_flags });
    menu_tests.root_module.addOptions("build_info", build_info);
    menu_tests.root_module.addImport("sdl_c", sdl_c_mod);
    addSdlIncludes(b, menu_tests.root_module);
    linkSdlLibs(b, menu_tests.root_module);
    test_step.dependOn(&b.addRunArtifact(menu_tests).step);

    // The asset tooling needs no SDL; it is plain byte wrangling. Rooting the
    // test at asset_all.zig pulls in every asset module with it.
    const asset_tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/asset_all.zig"),
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });
    test_step.dependOn(&b.addRunArtifact(asset_tests).step);

    // Every module that sees SDL headers or symbols, C and Zig alike.
    for ([_]*std.Build.Module{ exe.root_module, zig_obj.root_module, tests.root_module }) |m| {
        addSdlIncludes(b, m);
    }
    if (use_sdl2) linkPkgLibs(b, exe.root_module, "sdl2", "SDL2") else linkSdlLibs(b, exe.root_module);
    linkSdlLibs(b, tests.root_module);
    exe.root_module.linkSystemLibrary("m", .{});
    tests.root_module.linkSystemLibrary("m", .{});

    if (target.result.os.tag == .macos) {
        // Zig only looks in the macOS SDK for a native target. Naming a
        // minimum version, as the release build does, stops it being native,
        // so the frameworks have to be pointed at by hand.
        if (!target.query.isNativeOs() and b.graph.host.result.os.tag == .macos) {
            if (std.zig.system.darwin.getSdk(b.allocator, b.graph.io, &target.result)) |sdk| {
                exe.root_module.addSystemFrameworkPath(.{ .cwd_relative = b.pathJoin(&.{ sdk, "System/Library/Frameworks" }) });
            }
        }
        // Room for the release packaging to repoint SDL3 at the copy inside
        // the app bundle, which is a longer path than the one linked against.
        exe.headerpad_max_install_names = true;
    }

    // The triforce icon, so the Windows binary is not a blank default one.
    if (target.result.os.tag == .windows) {
        exe.root_module.addWin32ResourceFile(.{ .file = b.path("src/platform/win32/zelda3.rc") });
        // The updater's HTTPS trusts what Windows trusts, which it reads out
        // of the system's certificate store through crypt32.
        for ([_]*std.Build.Module{ exe.root_module, tests.root_module, menu_tests.root_module }) |m| {
            m.linkSystemLibrary("crypt32", .{});
        }
    }

    b.installArtifact(exe);

    // The asset tools live in the game: its start menu's Tools entry, and
    // `zelda3 tools <command>` for the terminal.
    const tools_run = b.addRunArtifact(exe);
    tools_run.step.dependOn(b.getInstallStep());
    tools_run.addArg("tools");
    tools_run.addPassthruArgs();
    b.step("tools", "Run zelda3 tools (the window, or a command after --)").dependOn(&tools_run.step);

    // Their tests get a run of their own, rooted at the command line, with
    // just the sound chip standing in for the console.
    const tools_tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/tools_cli.zig"),
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });
    tools_tests.root_module.addIncludePath(b.path("."));
    tools_tests.root_module.addImport("sdl_c", sdl_c_mod);
    tools_tests.root_module.addOptions("build_info", build_info);
    tools_tests.root_module.addImport("default_ini", default_ini);
    tools_tests.root_module.addImport("release_notes", release_notes);
    tools_tests.root_module.addImport("snes", snes_dsp_mod);
    tools_tests.root_module.addImport("tools_fonts", tools_fonts);
    tools_tests.root_module.addCSourceFile(.{ .file = b.path("src/tools_truetype.c"), .flags = &c_flags });
    tools_tests.root_module.addCSourceFiles(.{ .files = &c_sources, .flags = &c_flags });
    addSdlIncludes(b, tools_tests.root_module);
    linkSdlLibs(b, tools_tests.root_module);
    test_step.dependOn(&b.addRunArtifact(tools_tests).step);

    // Making zelda3_assets.dat without opening a window, for a first build or
    // for CI. The start menu does this itself when the assets are missing.
    const assets_run = b.addRunArtifact(exe);
    assets_run.step.dependOn(b.getInstallStep());
    assets_run.addArg("--build-assets");
    const assets_step = b.step("assets", "Build zelda3_assets.dat from zelda3.sfc");
    assets_step.dependOn(&assets_run.step);

    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());
    run_cmd.addPassthruArgs();
    const run_step = b.step("run", "Build and run zelda3");
    run_step.dependOn(&run_cmd.step);

    addSwitch(b, optimize, version, &.{
        .{ "default_ini", default_ini },
        .{ "release_notes", release_notes },
        .{ "tools_fonts", tools_fonts },
        .{ "build_info", build_info.createModule() },
    });
}

// Nintendo Switch homebrew, as a .nro for the homebrew menu. Zig has no
// target for the Switch's OS, so the game is built as a freestanding ARM64
// object against devkitPro's newlib, libnx and SDL2, and devkitA64's gcc
// links it the way every other libnx program is linked. The game itself
// still talks SDL3; src/platform/sdl2/compat.zig turns that into SDL2.
fn addSwitch(b: *std.Build, optimize: std.builtin.OptimizeMode, version: []const u8, shared: []const struct { []const u8, *std.Build.Module }) void {
    const dkp = b.graph.environ_map.get("DEVKITPRO") orelse "/opt/devkitpro";
    const newlib = b.pathJoin(&.{ dkp, "devkitA64/aarch64-none-elf" });
    const libnx = b.pathJoin(&.{ dkp, "libnx" });
    const portlibs = b.pathJoin(&.{ dkp, "portlibs/switch" });

    const target = b.resolveTargetQuery(.{
        .cpu_arch = .aarch64,
        .os_tag = .freestanding,
        .cpu_model = .{ .explicit = &std.Target.aarch64.cpu.cortex_a57 },
        .cpu_features_add = std.Target.aarch64.featureSet(&.{ .crc, .crypto }),
    });

    // Tells zig where newlib is, in place of a libc of its own.
    const libc_file = b.addWriteFiles().add("switch-libc.txt", b.fmt(
        \\include_dir={0s}/include
        \\sys_include_dir={0s}/include
        \\cc_dir=
        \\crt_dir={0s}/lib
        \\msvc_lib_dir=
        \\kernel32_lib_dir=
        \\darwin_sdk_dir=
        \\
    , .{newlib}));

    const includes = [_][]const u8{
        b.pathJoin(&.{ newlib, "include" }),
        b.pathJoin(&.{ libnx, "include" }),
        b.pathJoin(&.{ portlibs, "include" }),
    };

    // SDL3's headers are only read for their types and constants, so the
    // host's copy serves; nothing links against SDL3 here.
    const sdl3_c = b.addTranslateC(.{
        .root_source_file = b.path("src/sdl_c.h"),
        .target = target,
        .optimize = optimize,
        .link_libc = false,
    });
    sdl3_c.addIncludePath(b.path("."));
    addSdlIncludes(b, sdl3_c);
    const sdl2_c = b.addTranslateC(.{
        .root_source_file = b.path("src/platform/sdl2/sdl2_c.h"),
        .target = target,
        .optimize = optimize,
        .link_libc = false,
    });
    sdl2_c.addIncludePath(.{ .cwd_relative = b.pathJoin(&.{ portlibs, "include/SDL2" }) });
    for ([_]*std.Build.Step.TranslateC{ sdl3_c, sdl2_c }) |t| {
        for (includes) |dir| t.addSystemIncludePath(.{ .cwd_relative = dir });
        t.defineCMacro("__SWITCH__", "1");
    }
    const sdl_mod = b.createModule(.{
        .root_source_file = b.path("src/platform/sdl2/compat.zig"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });
    sdl_mod.addImport("sdl3", sdl3_c.createModule());
    sdl_mod.addImport("sdl2", sdl2_c.createModule());

    const snes_mod = b.createModule(.{
        .root_source_file = b.path("snes/root.zig"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });
    const obj = b.addObject(.{
        .name = "zelda3-switch",
        .root_module = b.createModule(.{
            .root_source_file = b.path("zelda_zig.zig"),
            .target = target,
            .optimize = optimize,
            .link_libc = true,
            .pic = true,
        }),
    });
    obj.setLibCFile(libc_file);
    obj.root_module.addIncludePath(b.path("."));
    for (includes) |dir| obj.root_module.addSystemIncludePath(.{ .cwd_relative = dir });
    obj.root_module.addCMacro("__SWITCH__", "1");
    obj.root_module.addImport("snes", snes_mod);
    for (shared) |m| obj.root_module.addImport(m[0], m[1]);
    obj.root_module.addImport("sdl_c", sdl_mod);

    const gcc = b.pathJoin(&.{ dkp, "devkitA64/bin/aarch64-none-elf-gcc" });
    const link = b.addSystemCommand(&.{
        gcc,
        b.fmt("-specs={s}/switch.specs", .{libnx}),
        "-march=armv8-a+crc+crypto",
        "-mtune=cortex-a57",
        "-mtp=soft",
        "-fPIE",
    });
    // switch.specs finds libnx's crt0 and linker script through $DEVKITPRO.
    link.setEnvironmentVariable("DEVKITPRO", dkp);
    link.addFileArg(obj.getEmittedBin());
    // The C goes to devkitA64's own compiler, and not into the zig object:
    // zig merging the two into one has come out with the wrong addresses in
    // it.
    link.addPrefixedDirectoryArg("-I", .{ .cwd_relative = b.pathJoin(&.{ libnx, "include" }) });
    link.addPrefixedDirectoryArg("-I", .{ .cwd_relative = b.pathJoin(&.{ portlibs, "include/SDL2" }) });
    link.addPrefixedDirectoryArg("-I", b.path("."));
    link.addArgs(&.{ "-D__SWITCH__", "-O2", "-std=gnu11", "-w" });
    for (c_sources ++ [_][]const u8{
        "src/tools_truetype.c",
        "src/platform/sdl2/files.c",
        "src/platform/switch/system.c",
    }) |file| link.addFileArg(b.path(file));
    link.addArgs(&.{
        b.fmt("-L{s}/lib", .{portlibs}),
        b.fmt("-L{s}/lib", .{libnx}),
        // sdl2.pc's list, in its order.
        "-lSDL2",
        "-lEGL",
        "-lstdc++",
        "-lglapi",
        "-ldrm_nouveau",
        "-lnx",
        "-lm",
        "-o",
    });
    const elf = link.addOutputFileArg("zelda3.elf");

    const nacp_cmd = b.addSystemCommand(&.{ b.pathJoin(&.{ dkp, "tools/bin/nacptool" }), "--create", "ALTTP-DX", "YeOldPress", version });
    const nacp = nacp_cmd.addOutputFileArg("zelda3.nacp");

    const nro_cmd = b.addSystemCommand(&.{b.pathJoin(&.{ dkp, "tools/bin/elf2nro" })});
    nro_cmd.addFileArg(elf);
    const nro = nro_cmd.addOutputFileArg("zelda3.nro");
    // An icon of your own, 256x256, if there's one there: none comes with the
    // source. Otherwise libnx's plain one.
    const own_icon = "src/platform/switch/icon.jpg";
    const has_own = if (b.root.access(b.graph.io, own_icon, .{})) true else |_| false;
    nro_cmd.addPrefixedFileArg("--icon=", if (has_own) b.path(own_icon) else .{ .cwd_relative = b.pathJoin(&.{ libnx, "default_icon.jpg" }) });
    nro_cmd.addPrefixedFileArg("--nacp=", nacp);

    const install = b.addInstallFileWithDir(nro, .{ .custom = "switch" }, "zelda3.nro");
    b.step("switch", "Build zelda3.nro for Nintendo Switch homebrew (needs devkitPro)").dependOn(&install.step);
}

// SDL3 is a system dependency. It ships no sdl3-config, so the paths come from
// pkg-config, which also covers Homebrew installing outside the default search
// path. -Dsdl-include and -Dsdl-lib override that for platforms where
// pkg-config is not how anyone finds a library, which in practice means
// Windows. `m` is a Module or the TranslateC step that feeds sdl_c.
fn addSdlIncludes(b: *std.Build, m: anytype) void {
    if (sdl_include) |dir| {
        m.addIncludePath(.{ .cwd_relative = dir });
        return;
    }
    addPkgIncludes(b, m, "sdl3");
}

fn addPkgIncludes(b: *std.Build, m: anytype, pkg: []const u8) void {
    const cflags = pkgConfig(b, "--cflags", pkg) orelse return;
    var it = std.mem.tokenizeAny(u8, cflags, " \r\n");
    while (it.next()) |arg| {
        if (std.mem.startsWith(u8, arg, "-I")) {
            m.addIncludePath(.{ .cwd_relative = arg[2..] });
        } else if (std.mem.startsWith(u8, arg, "-D")) {
            const body = arg[2..];
            const eq = std.mem.indexOfScalar(u8, body, '=');
            const name = if (eq) |i| body[0..i] else body;
            const value = if (eq) |i| body[i + 1 ..] else "1";
            if (@TypeOf(m) == *std.Build.Step.TranslateC) {
                m.defineCMacro(name, value);
            } else {
                m.addCMacro(name, value);
            }
        }
    }
}

fn linkSdlLibs(b: *std.Build, m: *std.Build.Module) void {
    if (sdl_lib) |dir| {
        m.addLibraryPath(.{ .cwd_relative = dir });
        m.linkSystemLibrary("SDL3", .{});
        return;
    }
    linkPkgLibs(b, m, "sdl3", "SDL3");
}

/// The libraries pkg-config names for `pkg`, or a bare -l`lib` without it.
fn linkPkgLibs(b: *std.Build, m: *std.Build.Module, pkg: []const u8, lib: []const u8) void {
    const libs = pkgConfig(b, "--libs", pkg) orelse {
        m.linkSystemLibrary(lib, .{});
        return;
    };
    var it = std.mem.tokenizeAny(u8, libs, " \r\n");
    while (it.next()) |arg| {
        if (std.mem.startsWith(u8, arg, "-L")) {
            m.addLibraryPath(.{ .cwd_relative = arg[2..] });
        } else if (std.mem.startsWith(u8, arg, "-l")) {
            m.linkSystemLibrary(arg[2..], .{});
        }
    }
}

/// Null when pkg-config is missing or knows nothing about `pkg`, so the caller
/// can fall back to a plain -l and let the linker look in the usual places.
fn pkgConfig(b: *std.Build, arg: []const u8, pkg: []const u8) ?[]const u8 {
    const exe_path = b.findProgram(.{ .names = &.{"pkg-config"} }) orelse return null;
    // A nonzero exit (no .pc file installed) comes back as an error, not a code.
    var code: u8 = undefined;
    return b.runAllowFail(&.{ exe_path, arg, pkg }, &code, .ignore) catch null;
}
