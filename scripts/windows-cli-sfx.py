"""Integrate the official Swoole CLI SFX reader with PHP's native Win32 CLI."""

import shutil
import sys
from pathlib import Path


def replace(path, old, new, count=1):
    text = path.read_text(encoding="utf-8")
    if text.count(old) != count:
        raise ValueError(f"{path}: expected {count} occurrences of {old!r}")
    path.write_text(text.replace(old, new), encoding="utf-8")


def install(php, baseline):
    cli = php / "sapi/cli"
    upstream = baseline / "sapi/cli"
    shutil.copytree(upstream / "sfx", cli / "sfx", dirs_exist_ok=True)
    shutil.copyfile(upstream / "util.h", cli / "util.h")
    # Register these objects in the PHP core so both the CLI and static Phar can link them.
    cfg = cli / "config.w32"
    replace(cfg, 'if (PHP_CLI == "yes") {', 'if (PHP_CLI == "yes") {\n'
            '\tADD_SOURCES("sapi/cli/sfx", "hook_cli.c hook_phar.c sfx.c", "cli");')
    src = cli / "php_cli.c"
    replace(src, '#include "php_getopt.h"', '#include "php_getopt.h"\n#include "sfx/hook_cli.h"')
    replace(src, "const opt_struct OPTIONS[] = {", 'const opt_struct OPTIONS[] = {\n\t{127, 0, "self"},')
    replace(src, 'printf( "Usage: %s', 'printf( "  --self  Execute the attached PHP script or Phar.\\n"\n\t\t"Usage: %s')
    replace(src, 'char *script_file = NULL,', 'bool exec_self = false;\n\tchar *script_file = NULL,')
    replace(src, "case 'f': /* parse file */", "case 127: exec_self = true; break;\n\t\t\tcase 'f': /* parse file */")
    replace(src, '\t\tif (script_file) {\n\t\t\tvirtual_cwd_activate();',
            '\t\tif (exec_self) {\n\t\t\tif (!PG(php_binary)) { goto err; }\n'
            '\t\t\tif (script_file) { --php_optind; }\n\t\t\tscript_file = PG(php_binary);\n\t\t}\n'
            '\t\tif (script_file) {\n\t\t\tvirtual_cwd_activate();')
    replace(src, 'if (cli_seek_file_begin(&file_handle, script_file) == FAILURE)',
            'if ((exec_self ? swoole_cli_seek_file_self_begin(&file_handle, script_file) : '
            'cli_seek_file_begin(&file_handle, script_file)) == FAILURE)', 2)
    replace(src, '\t\tzend_register_bool_constant(\n\t\t\tZEND_STRL("PHP_CLI_PROCESS_TITLE")',
            '\t\tzend_register_bool_constant(ZEND_STRL("SWOOLE_CLI"), true, 0, 0);\n'
            '\t\tzend_register_bool_constant(\n\t\t\tZEND_STRL("PHP_CLI_PROCESS_TITLE")')
    with (php / "ext/phar/phar_internal.h").open("a", encoding="utf-8") as f:
        f.write('\n#include "sapi/cli/sfx/hook_stream.h"\n')
    # Phar may reopen the executable using a different case, slash, or 8.3 spelling.
    h = cli / "sfx/sfx.h"
    replace(h, 'if (NULL == ptr) {\n            return 0;\n        }\n        return 0 == strcmp(PG(php_binary), ptr + 3);',
            'const char *path = ptr ? ptr + 3 : script_file;\n'
            '        char binary[MAXPATHLEN], file[MAXPATHLEN];\n'
            '        return VCWD_REALPATH(PG(php_binary), binary) && VCWD_REALPATH(path, file)\n'
            '            && _stricmp(binary, file) == 0;')


if __name__ == "__main__":
    install(*(Path(arg) for arg in sys.argv[1:]))
