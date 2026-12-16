# The pinned versions of the toolchain for the CI build. setup-toolchain.sh checks each download against its SHA-256.
# To update a tool, change the version, the URL and the SHA-256 together.
# shellcheck shell=bash disable=SC2034

LLVM_VERSION=23.1.7
LLVM_URL=https://github.com/llvm/llvm-project/releases/download/llvmorg-23.1.7/LLVM-23.1.7-Linux-X64.tar.zst
LLVM_SHA256=bfee2ae6c504a25959214f4af7bfaa7e29b4aaef54f98f59daa3385449c5baf0

CMAKE_VERSION=3.31.6
CMAKE_URL=https://github.com/Kitware/CMake/releases/download/v3.31.6/cmake-3.31.6-linux-x86_64.tar.gz
CMAKE_SHA256=5a1133ff103c71eb5120e2cc3de922733e7d8a26a98ae716397e8676adb367bf

NINJA_VERSION=1.12.1
NINJA_URL=https://github.com/ninja-build/ninja/releases/download/v1.12.1/ninja-linux.zip
NINJA_SHA256=6f98805688d19672bd699fbbfa2c2cf0fc054ac3df1f0e6a47664d963d530255

# xwin downloads the MSVC and Windows SDK headers and libraries from Microsoft. It checks the SHA-256 of each package
# against the package manifest. ci/vs-channel.json is the channel manifest of Visual Studio 18.13.1, and the package
# manifest below is the one it names. Microsoft does not publish a correct SHA-256 for the package manifest, so the
# SHA-256 here is of the file that the URL gives.
XWIN_VERSION=0.10.0
XWIN_URL=https://github.com/Jake-Shadle/xwin/releases/download/0.10.0/xwin-0.10.0-x86_64-unknown-linux-musl.tar.gz
XWIN_SHA256=d870eb4b2f390878af6da1ccd3cf321d22fcb72720984853b4be732ae597fc88
VS_PACKAGE_MANIFEST_SHA256=15519a3e6fb4e7ddab60e19f2c9a7da42cdc4973952707044a3692489d90a6f5
MSVC_CRT_VERSION=14.51
WINDOWS_SDK_VERSION=10.0.26100

# The HLSL compiler of the Windows SDK, for builds that compile Direct3D shaders (only with MOA_WITH_D3DCOMPILER=1).
# The cab is a package of the Windows SDK in the manifest above, and the file in it is the x64 d3dcompiler_47.dll
# 10.0.26100.9457.
D3DCOMPILER_CAB_URL=https://download.visualstudio.microsoft.com/download/pr/8d9439fc-b60d-44e9-88b6-bae33b111f88/Win11Sdk/Sept2026Servicing26100/WindowsSDK261009457/Installers/61d57a7a82309cd161a854a6f4619e52.cab
D3DCOMPILER_CAB_SHA256=6ef3e512e5cab49a3f5f0dff57408fb81d29ea591a194f6e5978f87750af21c2
D3DCOMPILER_CAB_FILE=fil3585cb2ea5db13cc0838f8d06b5c9679
D3DCOMPILER_SHA256=1da540a0ddbc54de4142570c8ec4a4566ef610fce72c181efb55a9332c480790

# vcpkg at this commit. The bootstrap script checks the vcpkg program against the SHA-512 in that commit, and the ports
# check the SHA-512 of each source archive. The builtin-baseline in each vcpkg.json is the same commit.
VCPKG_COMMIT=664933b8d385dfc01f4e0cdff4c7c74e71f6a740
