# 上游同步记录

本仓库把官方 `swoole-cli` 当作构建基线，而不是把发布流程绑定到官方 CLI 标签。所有 PHP 版本适配、扩展选择、builder 覆盖、ODBC 修补和发行元数据都在当前仓库审计。

## v6.3.3.1 同步 PHP 8.4.29 与 8.5.14

PHP 官方在 2026-12-17 发布 PHP 8.4.29 与 8.5.14 安全补丁版本，继续使用 Swoole [v6.3.3](https://github.com/swoole/swoole-src/releases/tag/v6.3.3)，源码 commit `8c4f6ce25a7c853f6f2e6a4b97b5baff56f127bd` 不变。两个分支的构建默认、workflow 输入、Profile、导入元数据和发行校验均切换到新 PHP patch 版本。

Windows 构建使用 PHP 官方 source ZIP，并在构建脚本中固定校验值：

| 输入 | 官方下载 | SHA-256 |
| --- | --- | --- |
| PHP 8.4.29 | [`php-8.4.29-src.zip`](https://downloads.php.net/~windows/releases/archives/php-8.4.29-src.zip) | `7a7275c585699bd39ec675af7dda0f00edcc6a71f777ba21a69825186158c974` |
| PHP 8.5.14 | [`php-8.5.14-src.zip`](https://downloads.php.net/~windows/releases/archives/php-8.5.14-src.zip) | `5a742d5e97a49b2f8bf72c89583c283cc13dcb86f2a0ce42a716501cea82dd2d` |

此次同步不切换 PHP 8.6，原因是 Swoole 官方支持矩阵当前只列出 v6.3.x 支持 PHP 8.2–8.5。新发布版本采用 `v6.3.3.1` 与 `micro-v6.3.3.1`，保留 `v6.3.3.0` 及其资产不变。完整 Actions 运行 [53113912412](https://github.com/zoujingli/phpsfx/actions/runs/53113912412) 和修复提交后的运行 [53119750254](https://github.com/zoujingli/phpsfx/actions/runs/53119750254) 均为 21/21 成功。正式 [Release micro-v6.3.3.1](https://github.com/zoujingli/phpsfx/releases/tag/micro-v6.3.3.1) 已公开，22 个资产包含 20 个运行时和两个清单，资产摘要、`SHA256SUMS` 与 20 个二进制的匿名下载探针均通过。发布使用首次成功运行的合并 artifact，修复提交后的运行用于复核历史版本校验隔离。

## v6.2.3.0 基线

| 输入 | 固定值 | 用途 |
| --- | --- | --- |
| 官方 `swoole-cli` | `f7903840c3e959612dac7d413205e1bdb0067029` (`v6.2.2.2`) | 构建脚本、SFX、Profile 和依赖 builder 基线 |
| 官方 `swoole-src` | `8b20cd39f8c19da7aaf70290037e04f616db5ff7` (`v6.2.3`) | Swoole 扩展源码 |
| PHP | `d6bbf3ed631eea9763a2b790653fc91b69f0af7a` (`php-8.5.9`) | PHP release source archive 对应源码 |
| 本地发行版本 | `v6.2.3.0` | 本仓库定义的 CLI 版本，不是官方标签 |

官方目前没有 `swoole-cli v6.2.3` 标签。`PHPSFX_SWOOLE_CLI_REF` 默认使用上面的 commit，`PHPSFX_SWOOLE_SRC_REF` 默认使用 `v6.2.3`；构建时由 `prime_swoole_extension_archive` 固定和展开 Swoole 源码。

## v6.2.3.1 数据库分包

继续使用上表固定的 `swoole-cli`、`swoole-src` 和 PHP 8.5.9 源码，不同步或移动上游 commit。仓库的 Profile 根据 `PHPSFX_DB_VARIANT` 分别启用 `pgsql-sqlite`、`mysql-sqlite`、`mysql-pgsql-sqlite`；每种组合再提供独立的 ODBC 版，四平台共 24 个产物。未选中的 PDO 驱动必须在运行时缺席，`mysql-sqlite` 版不构建 libpq；SFX/Phar 格式、PHP 与 Swoole 版本不变。`v6.2.3.0` 原 Release 和标签不改动。每次发布的实际运行结果、SHA256 和校验记录以对应的 Release 元数据及工作流为准。

本地 macOS ARM64 已完成六种组合的完整构建，均通过 PHP 8.5.9、Swoole 6.2.3、精确 PDO 驱动集合、PDO SQLite、PHP/Phar SFX 和 Hyperf 3.2 smoke。三种 ODBC 版另通过 SQLite ODBC 事务、中文和并发查询，动态依赖为 `libodbc.2.dylib`；`mysql-sqlite` 两版的构建日志不含 libpq。四平台结果以 `v6.2.3.1` 发布工作流为准。

## v6.2.3.2 SQLite 独立拆包

继续使用相同的官方基线、PHP 8.5.9 和 Swoole 6.2.3，保留 `v6.2.3.0`、`v6.2.3.1` 的 tag 与 Release。新增 `sqlite`、`mysql`、`pgsql`、`mysql-pgsql` 四种 PDO 组合，原三种含 SQLite 组合不变；四平台各有七种普通版和七种 ODBC 版，共 56 个二进制、56 份平台元数据、汇总元数据与 `SHA256SUMS`，合计 114 个 Release 资产。默认组合与无组合名下载别名仍为 `mysql-pgsql-sqlite`。未选 SQLite 时不补入 `pdo_sqlite` 源码、不注入 builder、不构建 SQLite 客户端库；未选 PostgreSQL 时同样不构建 libpq。ODBC 版通过 CI 单独安装的 SQLite ODBC 驱动验收事务与并发，不依赖该二进制包含 `pdo_sqlite`。本地 macOS ARM64 的 14 个组合均已完整构建，并通过精确 PDO 驱动、未选库构建目标缺席、PHP/Phar SFX 和 Hyperf 3.2 smoke；七个 ODBC 版还通过外部 SQLite ODBC 事务与并发测试。`bash -n`、ShellCheck、actionlint、Composer、Profile/下载测试、发布核验单测和 `git diff --check` 均通过。四平台发布结果以本版本的 Release 元数据和工作流为准。

## v6.2.3.3 双 PHP 版本线与安全更新

同一 Release 同时发布 PHP `8.4.27`、`8.5.12`，两条线均修复 [CVE-2026-109618 和 CVE-2026-109619](https://www.php.net/archive/2026.php#2026-10-21-5)，涉及 Zend OOM 和请求状态清理。源码输入来自 [PHP 8.4 官方 release API](https://www.php.net/releases/index.php?json&version=8.4.27) 和 [PHP 8.5 官方 release API](https://www.php.net/releases/index.php?json&version=8.5.12)：

| PHP 版本 | 官方 tag commit | 官方 tar.gz SHA-256 |
| --- | --- | --- |
| 8.4.27 | `00d8bae801541db0d95a698e108bb4b1b273fe6e` | `5bafed9994c1a49796b25b5f61c22c9183bfe046b6acc7b363842d03c77f972f` |
| 8.5.12 | `136e049ac10b032c83018e65b63b6df858943750` | `81a0f450349e84b08eb43faa85f8a4c835684f3cc1c50471775d1317a046c525` |

两份本地源码压缩包均已按上表核验 SHA-256。Swoole CLI 基线、Swoole 6.2.3、七种 PDO 组合、ODBC 叠加和 SFX 格式继续沿用；每条 PHP 版本线覆盖四平台、十四组合，共 112 个二进制、112 份独立元数据和两个汇总文件，合计 226 个 Release 资产。二进制和独立元数据均包含 `php8.4` 或 `php8.5`；`variant` 的语义不变，汇总唯一键改为 `php_version + variant`。发布前后复用同一完整矩阵核验，发布后分页读取全部资产并抽查两条 PHP 线的公开下载链接。下载默认仍选择 PHP 8.5，通过 `PHPSFX_PHP_VERSION=8.4` 选择另一条线；旧 tag 不移动、旧 Release 不修改。已有单文件应用必须使用新运行时重新打包才能更新内嵌 PHP。

本地 macOS ARM64 已验证两条 PHP 线的普通/ODBC 全量组合，共四份代表包；精确 PHP/Swoole 版本、PDO 集合、SQLite 本地读写、PHP/Phar SFX 和 Hyperf 3.2 均通过。两个 ODBC 包另通过外部 SQLite ODBC 事务、中文、并发查询及 `libodbc.2.dylib` 动态依赖检查。两条 PHP 线的 OPcache 编译/缓存检查均通过；官方 OOM/Fiber 定向用例每条线 7 通过、1 因未打包 `zend_test` 跳过，不代表覆盖所有安全漏洞利用路径。28 种 Profile/下载兼容测试、7 项发布核验单测、`bash -n`、ShellCheck、actionlint、Composer 和 `git diff --check` 均通过。其余数据库组合和四平台的完整 112 项验收由本版本发布 CI 执行；未进行外部 MySQL、PostgreSQL 或厂商数据库连接验收。

## v6.2.3.4 按线上与开发用途收敛

固定源码和两条 PHP 精确版本沿用 v6.2.3.3。发布平台收敛为 Linux x86_64、Linux ARM64、macOS ARM64；每个平台、PHP 版本只发 `mysql`、`pgsql`、`odbc` 三种线上包和 `sqlite-mysql-pgsql-odbc` 开发全量包，共 24 个二进制。ODBC-only 线上包不包含 MySQL、PostgreSQL、SQLite PDO 驱动，不构建 libpq 或 SQLite 客户端库；开发包包含四种 PDO 驱动。Swoole mysqlnd、SFX/Phar、图片处理及 OPcache 能力沿用。

所有平台元数据汇入 `build-meta.json`，Release 只上传 24 个二进制、汇总元数据、24 条记录的 `SHA256SUMS`，共 26 个资产。独立元数据仍保留在 Actions artifact；汇总中的 `metadata_asset` 统一指向 `build-meta.json`。发布前后严格检查两条 PHP 线各 12 个唯一身份、精确 PDO 集合、平台动态依赖及全部 SHA-256。新版本默认构建和无后缀下载选择 MySQL 线上包，生产下载推荐显式指定后缀；v6.2.3.0 至 v6.2.3.3 的下载规则仍按原布局处理，旧 tag 不移动。macOS Intel 和旧组合不进入新矩阵。

本地 macOS ARM64 已完整构建两条 PHP 线的四种包，共八份；精确 PHP/Swoole 版本、PDO 驱动集合、未选扩展和依赖构建目标缺席、PHP/Phar SFX、Hyperf 3.2 均通过。两个开发包另通过本地 PDO SQLite 读写；四个 ODBC 线上及开发包另通过外部 SQLite ODBC 事务、中文、并发查询和 `libodbc.2.dylib` 动态依赖检查。八种 Profile、24 个文件名及旧版本下载兼容测试、10 项发布核验单测、`bash -n`、ShellCheck、actionlint、Composer 严格校验和 `git diff --check` 均通过。Linux 两个架构与完整 24 包的发布验收由本版本 CI 执行，跨平台发布结果以对应工作流、Release 元数据与分页资产核验为准；未进行外部 MySQL、PostgreSQL 或厂商数据库连接验收。

## v6.2.3.5 开发包名称与平台 ODBC 边界修正

沿用固定上游输入、PHP 8.4.27 / 8.5.12 和 Swoole 6.2.3。开发包统一改名为 `sqlite-mysql-pgsql`，Linux 保留 PDO ODBC 和 Swoole 协程 ODBC，macOS 开发包只提供三个 PDO 驱动且不依赖 unixODBC；用户已确认三个平台的独立 `odbc` 线上包均保留，因此仍为 24 个二进制、26 个 Release 资产。元数据和下载规则按版本区分，v6.2.3.4 tag 不移动，尚未发布的旧流水线因方案被替代而取消。术语见根目录 `CONTEXT.md`，平台差异依据见 [ADR](adr/0001-development-package-odbc-by-platform.md)。

截至 2026-10-22，PHP 官方发布接口确认两条线最新版本仍为 8.4.27 和 8.5.12。本次在 macOS ARM64 完整重建这两条 PHP 线的开发包，均通过精确版本、三种 PDO 驱动、无 unixODBC 动态依赖、SQLite 本地读写、PHP/Phar SFX 和 Hyperf 3.2 检查。24 项发行配置与旧版本下载兼容、12 项发布核验单测、`bash -n`、ShellCheck、actionlint、Composer 严格校验和 `git diff --check` 均通过；平台 ODBC 新回归已先观察旧实现失败，再验证修正后通过。三个线上包能力沿用前次验证，本次未重复完整构建全部八个 macOS 包；Linux 开发包及完整 24 包的实际发布结果以新版本 CI 和 Release 核验为准，未验收外部 MySQL、PostgreSQL 或厂商数据库连接。

## v6.2.3.6 发行检查隔离 ODBC 作业环境

v6.2.3.5 的 ODBC 作业在运行全部发行配置检查时，将当前作业的 `PHPSFX_SWOOLE_ODBC=1` 传入普通 Profile 用例，导致测试在构建前误失败。单变量复现命令 `PHPSFX_SWOOLE_ODBC=1 bash tests/test-release-variants.sh` 已观察失败；每个配置用例先显式关闭 ODBC，再由所选 ODBC Profile 启用，修正后同一命令通过。该修复只涉及测试隔离和发行版本默认值，24 包矩阵、平台能力边界、PHP/Swoole 与固定依赖输入沿用 v6.2.3.5，旧 tag 不移动。

另一个 Linux ARM64 PostgreSQL 作业在下载 giflib 时连续三次 SSL 连接超时，原 SourceForge 链接随后已恢复 HTTP 200；保留原依赖 URL 和内容校验，不将该瞬时失败归因于源码或包配置。新 tag 的 CI 重新验证完整矩阵，实际发布与资产结果以该运行及分页核验为准。

普通环境及 ODBC 作业环境下的 24 项发行配置/旧下载兼容检查均通过，12 项发布核验单测、`bash -n`、ShellCheck、actionlint、Composer 严格校验和 `git diff --check` 通过。运行时构建输入没有改动，本次未重复本地编译，复用前述 v6.2.3.4 线上包及 v6.2.3.5 macOS 开发包的实际验证；完整 24 包仍须由新版本 CI 和 Release 核验验收，未验收外部 MySQL、PostgreSQL 或厂商数据库。

## v6.2.4.0 同步 Swoole 6.2.4

2026-10-31 核对官方发布：最新稳定扩展为 [Swoole v6.2.4](https://github.com/swoole/swoole-src/releases/tag/v6.2.4)，对应 commit `c7e514509451beafd4d70ce5b78943d51e76381c`；`v6.3.0-rc1` 为候选版。官方 PHP release API 确认两条线最新版本仍为 8.4.27、8.5.12，继续沿用上表归档和校验值。Swoole v6.2.4 的 codeload 归档 SHA-256 为 `92624681feb1b1311a4ee0fc40080e747b63fc5d0ed988f8e6aa148aac55987f`。

CLI 构建基线同步为官方 v6.2.4.0 commit `f70344b0b40231347504c995c6ce3f26ccce26a7`，扩展源码目标为 v6.2.4。按用户确认，未使用的 `-U/--self-update` 随上游删除，SFX 格式继续沿用；原 `sw_usleep` 兼容和 libiconv 下载 URL 补丁已由上游修复，删除本地重复实现。新版修复 WebSocket 控制帧与握手校验、HTTP 请求边界、流超时、信号及协程状态等问题；PHP 8.5 与 ODBC configure probe 等仍需要的本地适配继续保留。

本地发行目标改为 v6.2.4.0，仍为双 PHP、三平台四包，共 24 个二进制、26 个 Release 资产。下载参数和旧 tag 布局沿用；发布核验根据发行版本推导默认 Swoole 精确版本，并保留显式源码 ref 覆盖。新增“新版发行拒绝旧 Swoole 版本”回归已观察修正前失败、修正后通过，旧发行校验继续覆盖。

本地 macOS ARM64 完整构建两条 PHP 线的开发包和独立 ODBC 包，共四份，均通过精确 PHP/Swoole 版本、PDO 集合、禁止扩展、PHP/Phar SFX 和 Hyperf 3.2 检查。两个开发包通过 PDO SQLite 读写且不依赖 unixODBC；两个 ODBC 包通过外部 SQLite ODBC 事务、中文和并发查询，动态依赖为 `libodbc.2.dylib`。四份均通过 WebSocket 控制帧 125/126 字节边界和 FIN 规范化检查，帮助信息中已无 `-U/--self-update`；产物元数据的固定基线和 SHA-256 与实际文件一致。

24 项发行配置/旧下载兼容、14 项发布核验单测、`bash -n`、ShellCheck、actionlint、Composer 严格校验及 `git diff --check` 均通过。日志保留在 `.build/logs-v6240`，本地产物在 `dist/v6.2.4.0/macos-a64`，一次性检查脚本已清理。其余组合、Linux 两架构和完整 24 包的实际发布结果以新版本 CI 与分页资产核验为准；未验收外部 MySQL、PostgreSQL 或厂商数据库连接。

## v6.2.5.0 同步 Swoole 6.2.5

2026-11-11 核对官方发布：最新稳定扩展为 [Swoole v6.2.5](https://github.com/swoole/swoole-src/releases/tag/v6.2.5)，对应 commit `76c657d88be39b7af6bf85e46bcbac0da7387760`；官方 CLI 基线为 [v6.2.5.0](https://github.com/swoole/swoole-cli/releases/tag/v6.2.5.0)，对应 commit `e891b2b38720c5879c9a2c7894384b9af7228de0`。Swoole 6.2.5 修复 cURL 句柄生命周期、信号继承与恢复、进程池调度和超时、HTTP/2 数据帧、HTTP body 边界、100 Continue、请求 trailer、上传头校验、PDO pgsql 查询取消与连接超时，以及 TLS 正常关闭状态上报等问题，并包含 HTTP 上传文件标记安全修复。

官方归档校验值如下：

| 输入 | 固定值 | SHA-256 |
| --- | --- | --- |
| PHP 8.4 | `8.4.27`，2026-10-21 发布 | `5bafed9994c1a49796b25b5f61c22c9183bfe046b6acc7b363842d03c77f972f` |
| PHP 8.5 | `8.5.12`，2026-10-21 发布 | `81a0f450349e84b08eb43faa85f8a4c835684f3cc1c50471775d1317a046c525` |
| Swoole 源码 | `v6.2.5` | `8b8261162375a04a1fc58775824ca146ac1d1905c178fbb548381c27f2c343f5` |
| Swoole CLI 基线 | `v6.2.5.0` | `c3b47304ab4126774211f9104acca3956295d4c03262bc301247af763993a6ae` |

PHP 两条版本线没有新的 patch 版本，仍固定为 8.4.27 和 8.5.12。构建默认值、workflow 输入、导入元数据和发行校验同步到 CLI v6.2.5.0 / Swoole v6.2.5；PHP 8.5 OPcache、lexbor/uri 和 ODBC configure probe 等本地必要适配继续保留，未因版本更新恢复未使用能力或移动历史 tag。

本次同步后的 Profile/发布核验覆盖新默认版本和旧 Release 下载兼容；v6.2.5.0 CI 运行 `42971808577` 的 25 个 job 全部成功，生成双 PHP、三平台四用途的 24 个二进制。合并 workflow artifact 为 50 个文件，归档 SHA-256 为 `6b71840c582165003d8f5febc2dbce6ef67ae564730d1f17809d84503770c99a`；分页 Release API 核对 26 个资产的名称、大小和 SHA-256 全部一致，24 个 `php_version + variant` 身份、PHP 8.4.27/8.5.12、Swoole 6.2.5 及新上游 ref 均一致，抽查两条 PHP 线三个平台公开下载链接通过。仍未验收外部 MySQL、PostgreSQL 或厂商数据库连接。

## v6.2.5.1 剥离调试符号

v6.2.5.0 的 dmskc2 代表运行时仍包含调试符号。对同一份可执行文件做平台对应的 `strip --strip-debug`（macOS 使用 `strip -S`）后，Linux ARM64 从 44.5 MB 降至 39.4 MB，macOS ARM64 从 35.1 MB 降至 34.8 MB；PHP、Swoole、PDO 驱动、SFX/Phar 行为均保持通过。v6.2.5.1 在构建产物复制到 `dist/` 后、动态依赖和运行时校验前统一剥离调试符号，导入脚本同步采用相同规则；扩展集合、编译选项和 ODBC 动态链接合同不变。旧 v6.2.5.0 tag 与 Release 保留不变。

v6.2.5.1 CI 运行 `43008772159` 的 25 个 job 全部成功，24 个二进制总大小由 v6.2.5.0 的 1,103,076,376 bytes 降至 1,016,801,832 bytes，减少 86,274,544 bytes（7.82%）。合并 artifact 为 50 个文件，归档 SHA-256 为 `5003777229c179a824829c67b94041930e10468e6fccd03835e496033b5e44c1`；分页 Release API 核对 26 个资产的名称、大小和 SHA-256 全部一致，6 个代表下载链接通过 HTTP 206 探针。

## micro.sfx 移除 OPcache

micro.sfx 面向 dmskc2 生产运行，不使用 OPcache。static-php-cli 的 PHP 8.5 默认仍会编译 OPcache，即使扩展列表没有它，因此 micro 构建在锁定的 Linux/macOS builder 和 PHP 源码提取后的 `ext/opcache/config.m4` 阶段同时禁用并裁剪该扩展；正式 `swoole-cli` 发行链保持原有 OPcache 合同。

提交 `566ef77` 的 CI 运行 `44217971033` 的 17 个 job 全部成功，16 个 micro 二进制的构建、版本、PDO 集合、禁止扩展、Phar 打包和 Hyperf 3.2 smoke 均通过。合并 artifact 为 50 个文件，归档 SHA-256 为 `5db8866e3467719b3e868324c20d2122e1bc83ab13b6cb17fa1f7e52d44119a5`。PHP 8.4/8.5 各 8 个产物的二进制总大小为 `564,404,248` bytes；与此前相同实验分支的 `642,507,704` bytes 代表集合相比减少 `78,103,456` bytes（12.16%），其中 Linux ODBC 变体受益最明显。该运行只上传 Actions artifact，不创建 Release。

PHP 8.5 Linux x64 MySQL 代表包为 `35,972,872` bytes，日志中 `errors` 为空；PHP 8.4 macOS ARM64 PostgreSQL 为 `32,370,144` bytes，两个代表的普通 PHP、默认/GZ/BZ2 Phar、INI、Hyperf 3.2 smoke 均通过。新的 metadata 将 `opcache` 固定记录为 `false`，禁止扩展校验确认运行时未加载 OPcache。

## micro-v6.2.5.2 恢复 OPcache

`dmskc2/composer.json` 明确声明 `ext-opcache`，生产打包配置通过 `opcache.enable=0` 和 `opcache.enable_cli=0` 关闭运行时缓存。`micro-v6.2.5.1` 将 OPcache 从构建和校验中移除，导致 micro 产物与 dmskc2 的平台合同不一致。`micro-v6.2.5.2` 恢复 OPcache 扩展，所有 micro 变体继续默认传入 `--disable-opcache-jit`，避免启用 JIT 代码生成。

构建 metadata 记录 `opcache: true` 和 `opcache_jit: false`，`opcache` 从禁止扩展集合移除并加入必需扩展校验。Swoole、PDO、ODBC 动态依赖、micro.sfx + Phar 格式和 16 个代表产物矩阵均保持不变；`micro-v6.2.5.1` 的移除记录保留为历史证据。

## micro.sfx 扩展 macOS Intel 平台

在保留 Linux x86_64、Linux ARM64 和 macOS ARM64 的前提下，实验 workflow 增加 macOS x86_64（`macos-x64`）的 `mysql`、`pgsql` 两种生产变体。PHP 8.4.27 与 8.5.12 各增加两个代表构建，单条 PHP 线由 8 个产物扩展为 10 个，汇总矩阵由 16 个扩展为 20 个。macOS x86_64 不新增 ODBC 变体，ODBC 动态依赖合同仍只覆盖 Linux ODBC 产物。

本次只扩展构建平台映射、Actions runner、元数据矩阵和文档，未修改已发布的 `micro-v6.2.5.2`、正式 `swoole-cli` 分支或生产部署文件。新增平台的完整构建、Phar、Hyperf 3.2 和 SHA-256 结果以新 workflow 运行记录为准。

## micro.sfx 扩展 Windows x64 平台

在 macOS x86_64 扩展之后，实验 workflow 增加 Windows x86_64（`windows-x64`）的 `mysql`、`pgsql` 两种生产变体。PHP 8.4.27 与 8.5.12 各增加两个构建，单条 PHP 线由 10 个产物扩展为 12 个，汇总矩阵由 20 个扩展为 24 个。Windows 使用 static-php-cli 的 MSVC WindowsBuilder，产物保持 `windows.x64.<variant>.sfx` 命名并记录为 PE 可执行文件，拼接 Phar 时输出 `.exe`。

Windows 不加入 Linux ODBC 的 `libodbc.so.2` 动态依赖合同，也不构建 ODBC 变体。当前 pinned static-php-cli 没有可用的 Windows `libcares` builder，Windows micro 构建移除该可选 Swoole DNS 依赖，使用系统解析，Linux/macOS 的 c-ares 配置不变。workflow 优先使用 Windows 系统 tar，避免 Git Bash 的 MinGW tar 临时目录问题，并在 static-php-cli checkout 内统一归档路径分隔符。验证脚本在 Windows runner 上将 micro 探针和 Phar smoke 输出为 `.exe` 后执行，继续覆盖 PHP/Swoole、PDO、Phar 资源、INI 注入和 Hyperf 3.2 健康检查。由于 static-php-cli 的 `doctor` 在 Git Bash 下可能误判 Visual Studio 不存在，Windows workflow 跳过该提示性检查，实际 MSVC 构建仍由后续构建步骤验证。完整结果以新 workflow 运行记录为准，当前 `micro-v6.2.5.2` 和正式 `swoole-cli` 发布不变。

## micro.sfx 同步 Swoole 6.3.3

2026-12-25 核对官方发布：Swoole [v6.3.3](https://github.com/swoole/swoole-src/releases/tag/v6.3.3) 已正式发布，对应 commit `8c4f6ce25a7c853f6f2e6a4b97b5baff56f127bd`；源码 codeload 归档 SHA-256 为 `c04c4f5685d7bbeb99408af43d0cb773243e8be1edfa681b3ef3176ee71a1308`。PHP 继续固定为 `8.4.27`、`8.5.12`，static-php-cli 继续固定为 `956fa13e7c390e3127cc0343215c00491f13a835`。

本版优先吸收 HTTP 与 TLS 安全边界修复，包括静态路径段校验、HTTP 请求字段 CR/LF/NUL 拦截、DTLS 握手 Cookie 校验、TLS 主机名校验和 multipart 上传边界限制；同时包含 HTTP/2、WebSocket、协程/Socket/定时器、Windows IOCP、AArch64 CRC32C 以及 PostgreSQL/SQLite 边界修复。默认 Swiss Table、Channel 等待队列 O(1) 移除和对象池优化属于上游性能改进，仍以 micro 实际矩阵验证为准。

构建脚本新增 v6.3.3 commit 断言，Unix 继续应用 `spc-swoole-631-unix.patch`，Windows 复用 `swoole-windows-632.patch` 与 `swoole-windows-micro.patch`。v6.3.3 的 `config.w32` 对这两份补丁均通过 `git apply --check`，没有引入新的本地补丁。micro workflow、README 和 ADR 默认切换到 v6.3.3；本分支用于实验的 micro.sfx 产物仍只保存 Actions artifact，不创建正式 Release，历史 v6.3.2 记录保留。

本地 macOS ARM64 的 PHP `8.5.12` / MySQL 代表构建已通过，运行时报告 Swoole `6.3.3` 和源码 commit `8c4f6ce25a7c853f6f2e6a4b97b5baff56f127bd`；`build-meta.json`、micro SFX/Phar 打包、`test-micro-packaging.sh` 和 Hyperf 3.2 micro Phar health smoke 均通过。Linux x64/ARM64、Windows x64、ODBC 以及另一条 PHP 线仍以 workflow 矩阵验收为准。

达梦和其他厂商数据库仍不属于 Swoole 上游版本验收范围。ODBC 驱动、DSN、事务、字符集、并发以及生产授权继续按独立运行时文档和真实环境验收。

## micro.sfx 同步 Swoole 6.3.2

本地脚本与 Actions 默认使用 [Swoole v6.3.2](https://github.com/swoole/swoole-src/releases/tag/v6.3.2)，构建时核对提交 `864072a0e8fa8d703a1bbd23a1f05402bf433229`。PHP 保持 `8.4.27`、`8.5.12`，static-php-cli 保持 `956fa13e7c390e3127cc0343215c00491f13a835`。从本版起 macOS 仅保留 ARM64，每条 PHP 线构建 10 个单 PDO 运行时，Phar 和 INI 拼接格式不变。历史 Intel 产物仍可从 `micro-v6.3.1.0` 获取。

Linux musl 作业在 `spc doctor` 前通过构建器预取 `musl-1.2.5.tar.gz`，优先使用 Buildroot 镜像，下载失败时回退到官方源。两条路径均须通过固定 SHA-256 校验后才允许解压；`doctor` 继续负责应用上游安全补丁。Linux ODBC 使用 glibc，不走此步骤。

Unix 沿用 `spc-swoole-631-unix.patch`，修正构建器的过时参数和 `--disable-iouring` 前导空格。Windows 上游已补齐 IOCP 所需的 Zend 头文件，且要求检测两种 Zstd 库名。6.3.2 补丁移除该强制检测，6.3.1 保留原有适配；两版共用禁用 Zstd 宏、按包开启 mysqlnd 及非 ZTS 文件状态查询的修复。

## micro.sfx 同步 Swoole 6.3.1

官方于 2026-12-07 19:57（北京时间）发布 `v6.3.1`，对应提交 `16a1cec6f3f76f36af59e3d7c2bb0b2631a42a5c`。从 6.2.5 升级时，6.3.0 引入原生 Win32/IOCP，并将 `Swoole\Coroutine\Http\Client::$headers` 的键统一为小写、移除 `stdext`。6.3.1 修复 PHP 8.5 shutdown 函数注册、TLS 对端名称默认校验、Windows mutex 所有权交接等问题。[6.3.0 迁移说明](https://github.com/swoole/swoole-src/releases/tag/v6.3.0) · [6.3.1 正式发布](https://github.com/swoole/swoole-src/releases/tag/v6.3.1)

Windows x64 可以用 `Swoole\Coroutine\Http\Server` 提供单进程 HTTP 服务，支持 Winsock 协程套接字、定时器和协程客户端。经典 `Swoole\Http\Server`、`Swoole\Process`、`Swoole\Process\Pool` 和 `Swoole\Table` 依赖的注册路径在 Windows 关闭。仓库的 Hyperf 3.2 fixture 在 Windows 使用 `Hyperf\Server\CoroutineServer` 与显式路由，在 Linux 和 macOS 使用 `SWOOLE_BASE`。依赖经典 Server、task worker 或进程池的 dmskc2 部署仍需 Unix 环境。[Windows 能力表](https://github.com/swoole/swoole-src/blob/16a1cec6f3f76f36af59e3d7c2bb0b2631a42a5c/docs/windows-native-support.md) · [扩展注册实现](https://github.com/swoole/swoole-src/blob/16a1cec6f3f76f36af59e3d7c2bb0b2631a42a5c/ext-src/php_swoole.cc) · [本仓库 Hyperf 配置](../tests/hyperf-smoke/config/autoload/server.php)

上游 `config.w32` 通过 `PHP_SWOOLE_SHARED` 选择扩展链接方式，按 PHP 版本选择源码。它启用 OpenSSL、zlib、Brotli、Zstd 和 nghttp2，并用 `PHP_MYSQLND` 决定 MySQL 协程支持。上游 Windows 测试以 PHP 8.4 TS 加载扩展 DLL；本仓库的 PHP 8.4.29、8.5.14 各需在原生 Windows runner 上单独验收静态 micro 的 MySQL 和 PostgreSQL 产物。[Windows 构建配置](https://github.com/swoole/swoole-src/blob/16a1cec6f3f76f36af59e3d7c2bb0b2631a42a5c/config.w32) · [上游 Windows 测试矩阵](https://github.com/swoole/swoole-src/blob/16a1cec6f3f76f36af59e3d7c2bb0b2631a42a5c/.github/workflows/windows.yml)

本仓库的 Windows 构建保留静态 OpenSSL、Brotli、nghttp2、原生 cURL hook，使用系统 DNS，省去构建器没有提供的 Zstd。PostgreSQL 包改用 vcpkg 的 `x64-windows-static` libpq，并保留 TLS。构建器原有 EDB `libpq.lib` 引用 `libpq.dll`。CI 从只含系统目录的 PATH 启动探针，再对打包后的 Hyperf Phar 请求 `/health`。四个 Windows 二进制的验收以对应作业结果为准。

Windows 构建用 Python `lzma` 将 `.tar.xz`、`.txz` 还原为临时 TAR，再由系统 `tar.exe` 解包并去掉顶层目录。四个 Windows 作业直接读取 `nghttp2-1.71.0.tar.xz` 时均耗尽六小时限额。[构建日志](https://github.com/zoujingli/phpsfx/actions/runs/48116130654/job/147653892717)

Windows 使用 phpmicro 提交 `fb6d497b6f4cf138ee3851a30c905d64b7b19aed`。从含 8.3 短目录名的路径启动时，micro 展开自身文件名，与 Phar 使用的长路径一致。这样 `micro_get_self_filename()` 和 Phar 入口的 `__DIR__` 都能读取归档内的资源。

## 当前本地适配

1. `scripts/build-swoole-cli.sh` 按 `PHPSFX_PHP_VERSION` 将基线的 `sapi/PHP-VERSION.conf` 切换为 `8.4.29` 或 `8.5.14`，调用基线的 `sync-source-code.php`，并确认 `main/php_version.h` 报告精确版本。同一版本线的 patch 更新也必须同步，不能只比较 `8.4` / `8.5` 前缀。
2. PHP 同步后，仅对选中的 PDO 驱动从对应 PHP release 源码补入 `ext/pdo_sqlite` 和/或 `ext/pdo_pgsql`。上游同步脚本没有把 `pdo_pgsql` 列入固定扩展清单，因此该步骤由本仓库显式维护。
3. 构建阶段按组合写入本仓库的 `pdo_sqlite` 和/或 `pdo_pgsql` builder。`pdo_pgsql` 依赖本地精简的 `sapi/src/builder/library/pgsql.php` 生成 `libpq`，通过 `LIBPQ_CFLAGS` / `LIBPQ_LIBS` 配置 PHP 的 `--with-pdo-pgsql`。
4. Profile 根据数据库组合选择 `pdo_mysql`、`pdo_pgsql`、`pdo_sqlite`，不启用 `mysqli`、原生 `pgsql`、`SQLite3` 或 Swoole SQLite hook。
5. Swoole builder 保留 server、coroutine、curl hook、mysqlnd、DNS 和 ODBC 能力；ODBC 版的 unixODBC 动态链接和 configure probe 修补仍由当前仓库维护。
6. phpredis 固定为 6.3.0（PHP 8.5 的 smart-string 头文件已从 `ext/standard` 移至 Zend）。仅 PHP 8.5 构建移除旧 OPcache 注册/stub、补入 lexbor/uri，8.4 保留基线注册方式。Swoole 6.3.3 和新 CLI 基线已包含睡眠函数及 libiconv URL 修复，本地不再重复应用。
7. `scripts/validate-swoole-cli.sh` 强制检查目标 PHP 精确版本、Swoole 6.3.3、所选 PDO driver 集合（含未选驱动缺席）、含 SQLite 包的 PDO SQLite 本地读写，以及禁止扩展集合；显式指定旧源码 ref 时按该版本验证。

## 参考官方更新的流程

在需要吸收官方优化时：

```bash
git ls-remote --tags https://github.com/swoole/swoole-cli.git
git ls-remote --tags https://github.com/swoole/swoole-src.git
curl -fsSL https://www.php.net/releases/ | head
```

然后按以下顺序更新：

1. 选择并记录可复现的官方 commit，不把浮动的 `main` 直接作为发布输入。
2. 检查 `PHP-VERSION.conf`、`SWOOLE-VERSION.conf`、`sync-source-code.php`、builder API 和 SFX 读取逻辑的变化。
3. 在当前仓库修改构建脚本、Profile 或补丁；不要把完整 PHP/Swoole 源码树提交进仓库。
4. 更新本表的 commit、适配说明和验证结果，并在 `build-meta.json` 中保留实际 commit。
5. 先执行静态检查，再在 macOS ARM64 完整构建；随后验证 SFX、Phar、Hyperf 3.2、PDO SQLite、PDO driver 集合和 ODBC 动态依赖。
6. 通过后再创建新的本地版本标签。已发布标签不移动、不覆盖；失败修复使用新的递增版本。

## 验证记录模板

每次同步应在变更说明或 Release 中记录：

- 上游 `swoole-cli` commit 与 `swoole-src` tag/commit；
- PHP 完整版本与 source archive 校验结果；
- 本地 builder/profile/patch 的文件和原因；
- `bash -n`、ShellCheck、actionlint、Composer、`git diff --check` 结果；
- 至少一个原生构建平台的完整构建、SFX/Phar、PDO 和 Hyperf smoke 结果；
- 两条 PHP 线、三平台四种用途 CI、`build-meta.json`、`SHA256SUMS` 和 24 个 Release 二进制、26 个资产的分页核对结果。
