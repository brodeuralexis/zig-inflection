<div align="center">

![checks](https://img.shields.io/github/check-runs/brodeuralexis/zig-inflection/trunk)
[![documentation](https://img.shields.io/badge/zig--inflection-documentation-blue)](https://brodeuralexis.github.io/zig-inflection/)
[![license](https://img.shields.io/badge/license-MIT-lightgrey)](./LICENSE)

</div>

# Inflection

A library for dealing with identifier inflection in Zig.

## Installation

Run the following command to add the latest tagged release to your
`build.zig.zon` file:

``` shell
zig fetch --save git+https://github.com/brodeuralexis/zig-inflection#v1.0.0
```

You can then modify your `build.zig` to import it like so:

```zig
const inflection_dep = b.dependency("inflection", .{ target = target, .optimize = optimize });
const inflection_mod = inflection_dep.module("inflection");

exe.root_module.addImport("inflection", inflection_mod);
```
