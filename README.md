# Xeno Package

Official xenofile repository for [Xeno](https://github.com/sanko/Xeno.pm), providing sandboxed build definitions (xenofiles) for cross-platform C/C++ libraries, toolchains, and SDKs.

## Directory Layout

Recipes are organized into sharded directories based on the first character of their package name:

```text
xenofiles/
  7/
    7z/
      xenofile.pl
  d/
    demo/
      xenofile.pl
  m/
    mylib/
      xenofile.pl
      port/          # Optional sibling port assets / custom Makefiles / headers
      patches/       # Optional sibling patch files (e.g., 01-fix.patch)
      versions.txt   # Optional external version & hash tables loaded via add_versionfiles
```

- `xenofile.pl` (or flat `<pkg>.pl` files) defines options, versions, dependency graphs, build drivers (CMake, Meson, Autotools, Make, xmake, Ninja, Cargo, Zig), and test verification hooks.
- Package names default to their parent directory name when using the canonical package-dir layout.

---

## Using Recipes Locally

To point Xeno or the `xeno` CLI to a local checkout of this repository:

```bash
# Set the xenofile search path environment variable
export XENO_FILES="/path/to/xeno-files/xenofiles"

# Or query / install packages directly
xeno info mylib
xeno install mylib@^1.2
```

You can also register this repository as a remote source in Xeno:

```bash
xeno repo add official https://github.com/xenofiles/xenofiles.git
xeno update
```

---

## Contributing a Recipe

1. **Scaffold a new xenofile:**
   ```bash
   xeno new mylib --github owner/mylib --version 1.0.0 --license MIT
   ```
2. **Test your xenofile locally across ABIs:**
   ```bash
   XENO_FILES=./xenofiles perl -MXeno::Recipe -e 'my $r = Xeno::Recipe->load_file("xenofiles/m/mylib/xenofile.pl"); print $r->name, "\n";'
   ```

---

## Continuous Integration

Every push and pull request validates every xenofile in the repository across a matrix of host and target ABIs (`linux-x64`, `linux-a64`, `macosx-a64`, `windows-x64-msvc`, `windows-x64-ucrt`) via GitHub Actions.

---

## See Also

[Xeno.pm](https://github.com/sanko/Xeno.pm.git)

## License

This repository is licensed under the Artistic License 2.0.
