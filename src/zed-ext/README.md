# zed-ext — Zed 编辑器支持

为 [PJson](https://github.com/alanthinker/PJson) 自定义格式提供的 Zed 扩展：
自定义 tree-sitter 语法（无引号键名、GA 高级字符串、行/块注释、尾逗号）+ 高亮查询 + VSCode Default Light+ 克隆主题。

与 `src/vs-code-ext`（TextMate grammar，供 VSCode 使用）平行；Zed 只支持 tree-sitter，故单独提供本目录。

## 目录结构

```
zed-ext/
├── extension.toml              # Zed 扩展清单
├── languages/pjson/
│   ├── config.toml             # 语言注册: path_suffixes = pjson/psjson, 括号, 缩进
│   ├── highlights.scm          # 高亮 capture 映射
│   ├── brackets.scm / indents.scm / outline.scm
├── grammars/pjson.wasm         # 预编译 tree-sitter 语法 (wasm32-wasi, wasi-sdk clang)
├── grammar/                    # 语法源 (修改 grammar.js 后按下面步骤重编)
│   ├── grammar.js
│   └── src/
│       ├── parser.c            # tree-sitter generate 产物
│       ├── scanner.c           # external scanner: GA 字符串状态机
│       └── tree_sitter/        # parser.h 等头文件
└── theme/vscode-light-plus-clone.json   # VSCode Default Light+ 克隆主题
```

## 安装（本机当前做法）

```powershell
pwsh -File install.ps1
```

脚本幂等、可重复运行，依次完成：

1. 建 junction：`%LOCALAPPDATA%\Zed\extensions\installed\pjson` → 本目录
   （PowerShell 写法 `New-Item -ItemType Junction`；cmd 内建命令 `mklink /J` 是它的等价物——
   mklink 是 cmd.exe 内建命令而非独立 exe，在 PowerShell 里不能直接当程序调用）；
2. 在 `%LOCALAPPDATA%\Zed\extensions\index.json` 登记 `extensions.pjson` 与 `languages.pjson`
   （`query_files` 位标志：highlights=1 | brackets=2 | outline=4 | indents=8 = 15）；
3. 复制 `theme/vscode-light-plus-clone.json` 到 `%APPDATA%\Zed\themes\`；
3. 把 `%APPDATA%\Zed\settings.json` 的 `theme.light` 指向克隆主题。

重启 Zed 后打开 `.pjson` / `.psjson` 文件，状态栏显示 `pjson` 即成功。

## 重新编译语法

修改 `grammar/grammar.js` 或 `grammar/src/scanner.c` 后：

```powershell
cd grammar
npx -y -p tree-sitter-cli tree-sitter generate          # 生成 src/parser.c
# 必须用 wasi-sdk 的 clang (Zed 内部同款参数), zig 编出的 wasm 形状不对:
& "<wasi-sdk>\bin\clang.exe" -fPIC -shared -Os `
    "-Wl,--export=tree_sitter_pjson" `
    -o ..\grammars\pjson.wasm -I src src\parser.c src\scanner.c
```

验证：`npx -y -p tree-sitter-cli tree-sitter parse <文件>.pjson` 应无 `ERROR` 节点。

## 色值出处

调色板不是凭空自定义，而是逐条取自 VSCode 仓库内置主题文件
（github.com/microsoft/vscode → `extensions/theme-defaults/themes/`）：

- 基础层 `light_vs.json`：comment `#008000`、string `#a31515`、
  constant.language `#0000ff`、invalid `#cd3131`、keyword `#0000ff` 等；
- 覆盖层 `light_plus.json`（Default Light+ 相对基底的差异）：
  keyword.control `#AF00DB`、variable `#001080`、function `#795E26`、
  escape `#EE0000`、object-literal key `#001080` 等。

二者合并即本目录 `theme/vscode-light-plus-clone.json` 的 syntax 色值；
capture → scope 的对应关系（如"无引号键名 → invalid"）是 PJson 语义下的映射决策。
## 配色映射（克隆主题）

| 元素 | capture | 颜色 |
|---|---|---|
| 注释 | comment | `#008000` |
| 字符串 / GA 正文 | string | `#A31515` |
| GA tag（`` `tag` `` / `` `` ``） | keyword.control | `#AF00DB` |
| 无引号键名 | invalid | `#CD3131` |
| 带引号键名 | property | `#267F99` |
| 数字 / true / false / null | number / boolean | `#0000FF` / `#0000FF` |

## 已知限制

- GA 字符串正文中出现连续两个反引号 `` `` `` 会提前截断（与 VSCode 正则行为一致的边界）。
- `#region/#endregion` 折叠标记 Zed 不支持（Zed 折叠基于 tree-sitter 节点）。
- 主题仅浅色（克隆 Default Light+）；深色仍用 One Dark。
</parameter>
<parameter=file_path>
D:\Projects\my_github\PJson\src\zed-ext\README.md
