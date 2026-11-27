# Builds heif.dll for Windows x64: libheif with libde265 inside it, decoding only, the C runtime
# linked in (no Visual C++ redistributable needed). Both from their upstream tags, nothing changed.
# Needs git, cmake, ninja and the MSVC x64 environment (a Developer PowerShell, or CI's).
param([string]$Work = (Join-Path $PSScriptRoot 'work'))
$ErrorActionPreference = 'Stop'
$Heif = @{ Repo = 'https://github.com/strukturag/libheif.git'; Tag = 'v1.23.7'; Commit = '12a259a5882dd99d45ec5fc77e296a3b620d1e2e' }
$De265 = @{ Repo = 'https://github.com/strukturag/libde265.git'; Tag = 'v1.1.3'; Commit = 'ba62bf4cfb3242f3bf0a45617ff09e35236e4d82' }

function Run([string]$Program, [string[]]$Arguments) {
    # (git and cmake write notes to stderr: not errors, whatever PowerShell makes of them)
    $Before = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    & $Program @Arguments 2>&1 | ForEach-Object { "$_" } | Out-Host
    $Code = $LASTEXITCODE
    $ErrorActionPreference = $Before
    if ($Code -ne 0) { throw "$Program $($Arguments -join ' ') failed: $Code" }
}
# the sources at exactly the commit the tag had when this script was written
function Source($What, [string]$Into) {
    if (-not (Test-Path $Into)) { Run git @('-c', 'advice.detachedHead=false', 'clone', '--quiet', '--depth', '1', '--branch', $What.Tag, $What.Repo, $Into) }
    $Head = (& git -C $Into rev-parse HEAD).Trim()
    if ($Head -ne $What.Commit) { throw "$Into is at $Head, not at $($What.Commit) ($($What.Tag))" }
}

New-Item -ItemType Directory -Force $Work | Out-Null
$Prefix = Join-Path $Work 'prefix'
$Common = @('-G', 'Ninja', '-DCMAKE_BUILD_TYPE=Release', '-DCMAKE_POLICY_DEFAULT_CMP0091=NEW',
    '-DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded', "-DCMAKE_INSTALL_PREFIX=$Prefix", "-DCMAKE_PREFIX_PATH=$Prefix")

Source $De265 (Join-Path $Work 'libde265')
Run cmake ($Common + @('-S', (Join-Path $Work 'libde265'), '-B', (Join-Path $Work 'build-de265'),
    '-DBUILD_SHARED_LIBS=OFF', '-DENABLE_SDL=OFF', '-DENABLE_DECODER=OFF', '-DENABLE_ENCODER=OFF'))
Run cmake @('--build', (Join-Path $Work 'build-de265'))
Run cmake @('--install', (Join-Path $Work 'build-de265'))

Source $Heif (Join-Path $Work 'libheif')
Run cmake ($Common + @('-S', (Join-Path $Work 'libheif'), '-B', (Join-Path $Work 'build-heif'),
    '-DBUILD_SHARED_LIBS=ON', '-DBUILD_TESTING=OFF', '-DWITH_EXAMPLES=OFF', '-DWITH_GDK_PIXBUF=OFF',
    '-DENABLE_PLUGIN_LOADING=OFF', '-DWITH_LIBDE265=ON', '-DWITH_X265=OFF', '-DWITH_KVAZAAR=OFF',
    '-DWITH_AOM_DECODER=OFF', '-DWITH_AOM_ENCODER=OFF', '-DWITH_DAV1D=OFF', '-DWITH_RAV1E=OFF', '-DWITH_SvtEnc=OFF',
    '-DWITH_JPEG_DECODER=OFF', '-DWITH_JPEG_ENCODER=OFF', '-DWITH_OpenJPEG_DECODER=OFF', '-DWITH_OpenJPEG_ENCODER=OFF',
    '-DWITH_FFMPEG_DECODER=OFF', '-DWITH_OPENJPH_ENCODER=OFF', '-DWITH_VVDEC=OFF', '-DWITH_VVENC=OFF', '-DWITH_UVG266=OFF',
    '-DWITH_X264=OFF', '-DWITH_OpenH264_DECODER=OFF', '-DWITH_LIBSHARPYUV=OFF', '-DWITH_UNCOMPRESSED_CODEC=OFF',
    '-DCMAKE_CXX_FLAGS=/DLIBDE265_STATIC_BUILD /EHsc', '-DCMAKE_C_FLAGS=/DLIBDE265_STATIC_BUILD'))
Run cmake @('--build', (Join-Path $Work 'build-heif'))

$Out = Join-Path $Work 'out'
New-Item -ItemType Directory -Force $Out | Out-Null
$Dll = Get-ChildItem -Recurse (Join-Path $Work 'build-heif') -Filter 'heif.dll' | Select-Object -First 1
if (-not $Dll) { throw 'no heif.dll was built' }
Copy-Item $Dll.FullName (Join-Path $Out 'heif.dll') -Force
Copy-Item (Join-Path $Work 'libheif\COPYING') (Join-Path $Out 'COPYING-libheif.txt') -Force
Copy-Item (Join-Path $Work 'libde265\COPYING') (Join-Path $Out 'COPYING-libde265.txt') -Force
$Sha = (Get-FileHash (Join-Path $Out 'heif.dll') -Algorithm SHA256).Hash.ToLower()
"heif.dll  libheif $($Heif.Tag) ($($Heif.Commit)), libde265 $($De265.Tag) ($($De265.Commit))" | Set-Content (Join-Path $Out 'VERSION.txt') -Encoding ascii
"$Sha  heif.dll" | Set-Content (Join-Path $Out 'SHA256SUMS.txt') -Encoding ascii
"built $($Dll.FullName) -> $Out\heif.dll ($((Get-Item (Join-Path $Out 'heif.dll')).Length) bytes) sha256 $Sha"
