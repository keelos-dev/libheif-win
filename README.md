# libheif-win

`heif.dll` for Windows x64: [libheif](https://github.com/strukturag/libheif) with
[libde265](https://github.com/strukturag/libde265) linked into it, so one file decodes HEIC
pictures (HEIF with HEVC). Decoding only: no encoder, no AV1, no JPEG, no plugins. It needs
nothing but Windows itself (the C runtime is linked in).

kRDPclient downloads it from this repository's releases, when its user asks for it, to show
and copy the HEIC photos a phone sends (Connection > Receive from LocalSend).

## What is in a release

- `heif.dll`, built by this repository's GitHub Actions workflow (`.github/workflows/build.yml`)
  with `build.ps1`: both libraries from their upstream tags, at the commits `build.ps1` names,
  with nothing changed. `test.py` decodes libheif's own example with the DLL before it is
  released.
- `SHA256SUMS.txt`, `VERSION.txt` (the tags and commits it was built from).
- `COPYING-libheif.txt`, `COPYING-libde265.txt`: both libraries are under the GNU Lesser
  General Public License, version 3 or later. Their sources are the upstream repositories at
  the commits named in `VERSION.txt`; `build.ps1` is everything that was done to them.

## Building it yourself

From a Developer PowerShell for Visual Studio 2022 (git, cmake and ninja on the path):

    .\build.ps1
    python test.py

The result is `work\out\heif.dll`.

## A new version

Change the tags and commits at the top of `build.ps1`, push, then push a tag
`v<libheif version>-<n>` (for example `v1.23.7-1`): the workflow builds, tests and releases.
libheif reads files from strangers; follow its security fixes.

## Patents

HEIC pictures are compressed with HEVC, which is covered by patents in many countries. This
repository gives no patent licence. Whether you need one for what you do with the DLL is
yours to find out.
