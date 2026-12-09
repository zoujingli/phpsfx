#!/usr/bin/env bash
# shellcheck shell=bash
# Windows MSVC dependencies shared by both PHP release lines.
patch_windows_swoole_dependencies() {
  git -C "${SPC_DIR}" apply "${ROOT_DIR}/scripts/patches/spc-windows-cli.patch"
  local config_path="${SPC_DIR}/config/ext.json"
  php -r '
$path = $argv[1];
$data = json_decode(file_get_contents($path), true, flags: JSON_THROW_ON_ERROR);
if (!isset($data["swoole"]) || !is_array($data["swoole"])) {
    throw new RuntimeException("Missing Swoole extension configuration");
}
unset($data["swoole"]["unix-only"]);
$data["swoole"]["lib-depends-windows"] = ["brotli", "nghttp2", "zlib"];
// The bundled EDB libpq.lib imports libpq.dll. Stage the static MSVC build below.
$data["pdo_pgsql"]["lib-depends-windows"] = [];
foreach (["pdo_pgsql" => "pgsql", "pdo_sqlite" => "sqlite3"] as $pdo => $native) {
    $data[$pdo]["ext-depends"] = array_values(array_diff($data[$pdo]["ext-depends"], [$native]));
}
$json = json_encode($data, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES) . "\n";
if (file_put_contents($path, $json) === false) {
    throw new RuntimeException("Unable to write {$path}");
}
' "${config_path}"
  echo 'Configured static Windows Swoole with IOCP and system DNS' >&2
}

stage_windows_libpq() {
  local install="${SPC_DIR}/vcpkg-installed"
  local prefix="${install}/x64-windows-static"
  local root="${BUILD_ROOT_PATH:-${SPC_DIR}/buildroot}"
  vcpkg install --triplet=x64-windows-static \
    "--x-manifest-root=$(cygpath -m "${ROOT_DIR}/scripts/windows-libpq")" \
    "--x-install-root=$(cygpath -m "${install}")"
  mkdir -p "${root}/lib" "${root}/include/libpq"
  cp "${prefix}/lib/"{libpq,libpgcommon,libpgport}.lib "${root}/lib/"
  cp "${prefix}/include/"{libpq-fe.h,postgres_ext.h,pg_config_ext.h} "${root}/include/"
  cp "${prefix}/include/libpq/libpq-fs.h" "${root}/include/libpq/"
  export SPC_EXTRA_LIBS="${SPC_EXTRA_LIBS:+${SPC_EXTRA_LIBS} }libpgcommon.lib libpgport.lib secur32.lib ws2_32.lib crypt32.lib advapi32.lib shell32.lib wldap32.lib"
}

patch_windows_spc_paths() {
  local filesystem_path="${SPC_DIR}/src/SPC/store/FileSystem.php"
  PHPSFX_WINDOWS_XZ_HELPER=$(cygpath -aw "${ROOT_DIR}/scripts/windows-extract-xz.py")
  PHPSFX_WINDOWS_PYTHON=$(python3 -c 'import sys; sys.stdout.write(sys.executable)')
  export PHPSFX_WINDOWS_XZ_HELPER PHPSFX_WINDOWS_PYTHON
  python3 - "${filesystem_path}" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
source = path.read_text(encoding="utf-8")
needle = (
    "    private static function extractArchive(string $filename, string $target): void\n"
    "    {\n"
)
replacement = needle + (
    "        $filename = self::convertPath($filename);\n"
    "        $target = self::convertPath($target);\n"
)
if source.count(needle) != 1:
    raise SystemExit("Unexpected static-php-cli extractArchive anchor")
source = source.replace(needle, replacement, 1)
command = (
    """                'xz', 'txz', 'gz', 'tgz', 'bz2' => """
    """cmd()->execWithResult("\\"{$_7z}\\" x -so {$filename} | tar -f - -x -C \\"{$target}\\" --strip-components 1"),"""
)
replacement_command = (
    r"""                'xz', 'txz' => (new \Symfony\Component\Process\Process(["""
    """getenv('PHPSFX_WINDOWS_PYTHON'), getenv('PHPSFX_WINDOWS_XZ_HELPER'), """
    """$filename, $target], timeout: 300))->mustRun(),\n"""
    """                'gz', 'tgz', 'bz2' => """
    """cmd()->execWithResult("\\"{$_7z}\\" x -so {$filename} | \\"" . """
    """(getenv('PHPSFX_WINDOWS_TAR') ?: 'tar') . """
    """ "\\" -f - -x -C \\"{$target}\\" --strip-components 1"),"""
)
if source.count(command) != 1:
    raise SystemExit("Unexpected static-php-cli Windows tar command")
path.write_text(source.replace(command, replacement_command, 1), encoding="utf-8")
PY
  echo 'Normalized static-php-cli Windows archive paths and tar command' >&2
}
