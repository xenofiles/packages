# Xeno Package

Official recipe repository for **Xeno**, providing sandboxed build definitions (xenofiles) for cross-platform C/C++ libraries, toolchains, and SDKs.

## Directory Layout

Recipes are organized into sharded directories based on the first character of their package name:

```text
recipes/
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
# Set the recipe search path environment variable
export XENO_RECIPES="/path/to/xeno-recipes/recipes"

# Or query / install packages directly
xeno info mylib
xeno install mylib@^1.2
```

You can also register this repository as a remote source in Xeno:

```bash
xeno repo add official https://github.com/xenofiles/recipes.git
xeno update
```

---

## Contributing a Recipe

1. **Scaffold a new recipe:**
   ```bash
   xeno new mylib --github owner/mylib --version 1.0.0 --license MIT
   ```
2. **Test your recipe locally across ABIs:**
   ```bash
   XENO_RECIPES=./recipes perl -MXeno::Recipe -e 'my $r = Xeno::Recipe->load_file("recipes/m/mylib/xenofile.pl"); print $r->name, "\n";'
   ```

---

## Continuous Integration

Every push and pull request validates every recipe in the repository across a matrix of host and target ABIs (`linux-x64`, `linux-a64`, `macosx-a64`, `windows-x64-msvc`, `windows-x64-ucrt`) via GitHub Actions.

---

## See Also

[Xeno.pm](https://github.com/sanko/Xeno.pm.git)

## License

This repository is licensed under the Artistic License 2.0.
