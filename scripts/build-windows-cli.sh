#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR=$(cd "$(dirname "$0")/.." && pwd)
[[ "$(uname -s)" == MINGW* ]] || { echo 'Run on a native Windows x64 MSVC runner with Git Bash' >&2; exit 2; }
export PHPSFX_DB_VARIANT=sqlite-mysql-pgsql PHPSFX_SWOOLE_ODBC=0
: "${PHPSFX_SWOOLE_SRC_REF:=v6.3.1}"
# shellcheck source=scripts/profiles/hyperfadmin-slim.env
source "$ROOT_DIR/scripts/profiles/hyperfadmin-slim.env"
# shellcheck source=scripts/windows-builder-setup.sh
source "$ROOT_DIR/scripts/windows-builder-setup.sh"
SPC_DIR="$ROOT_DIR/.build/static-php-cli"
cli_source="$ROOT_DIR/.build/cli-baseline"
spc_commit=956fa13e7c390e3127cc0343215c00491f13a835
swoole_commit=16a1cec6f3f76f36af59e3d7c2bb0b2631a42a5c
[[ "$(git -C "$SPC_DIR" rev-parse HEAD)" == "$spc_commit" ]]
[[ "$(git -C "$cli_source" rev-parse HEAD)" == "$PHPSFX_SWOOLE_CLI_REF" ]]
[[ "$PHPSFX_SWOOLE_SRC_REF" == v6.3.1 ]]
case "$PHPSFX_PHP_FULL_VERSION" in
  8.4.27) php_sha=9d391e09d620dcbb9ef57bb91a3741d4888209cef8456403b82c62deb2e2481a ;;
  8.5.12) php_sha=73daa6bb7af0c13aea888876fc44c6222afecc37d3e566d2302b33cf62b542b9 ;;
  *) echo "Unpinned Windows PHP release: $PHPSFX_PHP_FULL_VERSION" >&2; exit 2 ;;
esac
php_zip="php-$PHPSFX_PHP_FULL_VERSION-src.zip"
extensions=${PHPSFX_EXTENSIONS/,pcntl,/,}
extensions=${extensions/,posix,/,}
cd "$SPC_DIR"
patch_windows_swoole_dependencies
patch_windows_spc_paths
composer install --no-dev --prefer-dist --no-interaction --no-progress
./bin/spc download "--with-php=$PHPSFX_PHP_FULL_VERSION" "--for-extensions=$extensions,swoole-hook-mysql" \
  -G "swoole:$PHPSFX_SWOOLE_SRC_REF:https://github.com/swoole/swoole-src.git" \
  -U "php-src:https://downloads.php.net/~windows/releases/archives/$php_zip"
printf '%s  %s\n' "$php_sha" "downloads/$php_zip" | sha256sum -c -
[[ "$(git -C downloads/swoole rev-parse HEAD)" == "$swoole_commit" ]]
git -C downloads/swoole apply "$ROOT_DIR/scripts/patches/swoole-windows-micro.patch"
./bin/spc extract --source-only php-src
python3 "$ROOT_DIR/scripts/windows-cli-sfx.py" source/php-src "$cli_source"
stage_windows_libpq
./bin/spc build "$extensions,swoole-hook-mysql" --build-cli --disable-opcache-jit

variant="windows-x64-$PHPSFX_DB_VARIANT"
asset="swoole-cli-php$PHPSFX_PHP_VERSION-$variant.exe"
dist="$ROOT_DIR/dist/$(basename "$asset" .exe)"
mkdir -p "$dist"
cp buildroot/bin/php.exe "$dist/$asset"
# Exercise the distributed executable without PHP SDK or library paths.
export PHPSFX_REQUIRED_EXTENSIONS PHPSFX_REQUIRED_PDO_DRIVERS PHPSFX_FORBIDDEN_EXTENSIONS
export PHPSFX_EXPECTED_PHP_PREFIX="$PHPSFX_PHP_VERSION."
export PHPSFX_EXPECTED_PHP_VERSION="$PHPSFX_PHP_FULL_VERSION" PHPSFX_EXPECTED_SWOOLE_VERSION="${PHPSFX_SWOOLE_SRC_REF#v}"
bash "$ROOT_DIR/scripts/validate-swoole-cli.sh" "$dist/$asset"
bash "$ROOT_DIR/scripts/test-packaging.sh" "$dist/$asset"
PATH='/c/Windows/System32' "$dist/$asset" -n -r 'exit(PHP_INT_SIZE === 8 && extension_loaded("swoole") ? 0 : 1);'
"$dist/$asset" -n -r '
Swoole\Coroutine\run(function () {
    $server = new Swoole\Coroutine\Http\Server("127.0.0.1", 0);
    $server->handle("/health", function ($req, $res) { $res->end("ready"); });
    go(function () use ($server) {
        $c = new Swoole\Coroutine\Http\Client("127.0.0.1", $server->port);
        $c->set(["timeout" => 5]);
        try { if (!$c->get("/health") || $c->body !== "ready") { throw new RuntimeException("HTTP probe failed"); } }
        finally { $server->shutdown(); }
    });
    $server->start();
});'

jq -n --arg variant "$variant" --arg asset "$asset" --arg php "$PHPSFX_PHP_VERSION" \
  --arg full "$PHPSFX_PHP_FULL_VERSION" --arg release "$PHPSFX_RELEASE_VERSION" \
  --arg ref "$PHPSFX_SWOOLE_SRC_REF" --arg src "$swoole_commit" --arg base "$PHPSFX_SWOOLE_CLI_REF" \
  --arg spc "$spc_commit" --arg extensions "$extensions" --arg required "$PHPSFX_REQUIRED_EXTENSIONS" \
  --arg forbidden "$PHPSFX_FORBIDDEN_EXTENSIONS" --arg sha "$(sha256sum "$dist/$asset" | cut -d' ' -f1)" \
  '{platform:"windows-x64",variant:$variant,asset:$asset,metadata_asset:"build-meta.json",
    profile:"windows-full",database_variant:"sqlite-mysql-pgsql",cli_version:$release,
    php_version:$php,php_full_version:$full,swoole_version:($ref|ltrimstr("v")),
    extensions:$extensions,required_extensions:$required,forbidden_extensions:$forbidden,
    required_pdo_drivers:"sqlite,mysql,pgsql",swoole_odbc:false,odbc_dynamic_dependency:"",
    swoole_cli_ref:$base,upstream_baseline_commit:$base,swoole_src_ref:$ref,swoole_src_commit:$src,
    static_php_cli_commit:$spc,sha256:$sha}' > "$dist/build-meta-php$PHPSFX_PHP_VERSION-$variant.json"
