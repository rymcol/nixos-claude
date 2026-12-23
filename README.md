# nixos-claude

A Nix flake for [Claude Code](https://claude.com/product/claude-code) that follows the latest upstream release automatically.

This is an unofficial community package. It is not affiliated with or endorsed by Anthropic.

## Usage

Add the flake as an input:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    claude-code = {
      url = "github:rymcol/nixos-claude";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
}
```

Then install the package, for example on NixOS:

```nix
{ pkgs, inputs, ... }:
{
  environment.systemPackages = [
    inputs.claude-code.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
```

Or try it without installing:

```sh
nix run github:rymcol/nixos-claude
```

To stay on a specific release, pin its tag: `github:rymcol/nixos-claude/v2.1.357`.

An overlay is also exported as `overlays.default`. It replaces `pkgs.claude-code`, and because Claude Code is unfree, your nixpkgs then needs `allowUnfree` (or an `allowUnfreePredicate` covering `claude-code`). The `packages` outputs need no such setting.

Supported systems: `x86_64-linux`, `aarch64-linux`, `aarch64-darwin`.

## How it works

- `package.nix` fetches the official self-contained `claude` binary from `downloads.claude.ai`, pinned by sha256, and wraps it. Nothing is rebuilt or re-hosted.
- `sources.json` holds the current version and the checksum for each platform.
- `scripts/update.sh` rewrites `sources.json` from the manifest Anthropic publishes alongside every release.
- The `Update` workflow runs hourly. When a new release appears it builds it on all three platforms, checks that `claude --version` reports the new version, and only then commits and tags `v<version>`.

The wrapper turns off Claude Code's self-updater, since Nix owns the install, and puts `ripgrep`, `procps` and (on Linux) `bubblewrap` and `socat` on `PATH`.

## What you are trusting

- Anthropic's CDN, for the binary and its checksum.
- This repository, for `package.nix` and the wrapper around the binary. It is about a hundred lines and worth reading once.
- nixpkgs, for the handful of runtime tools the wrapper adds.

No binary cache or extra substituter is configured.

## Updating by hand

```sh
scripts/update.sh            # latest release
scripts/update.sh 2.1.357    # a specific release
nix build .#claude-code
```

## License

The packaging code in this repository is MIT licensed; see [LICENSE](LICENSE). Claude Code itself is proprietary software from Anthropic, distributed under its own terms.
