# HaifengHelper 1.1.0

《魔兽世界》无限服中文角色手记。游戏启动时从 OneDrive 已下载到本机的专用目录读取攻略。新内容会在进入角色后自动显示一次。平时查看攻略只需要开游戏。

## 一次安装

1. Windows 个人 OneDrive 保持登录并启用自动同步。完全退出游戏，关闭旧版同步窗口。
2. 解压项目或安装包，双击 **1-Install.cmd**。首次安装选无限服的 `Interface\AddOns` 文件夹。已有安装会沿用原配置。
3. 在 OneDrive 找到 **笔记 → 娱乐 → 魔兽 → 法师 → HaifengHelper → HaifengHelperNotes**。右键这个目录选择「始终保留在此设备上」。
4. 等待 OneDrive 下载完成，正常启动游戏。输入 `/hf status` 检查来源、攻略版本与自动弹窗开关。

| 命令 | 功能 |
| --- | --- |
| `/hf` 或 `/haifenghelper` | 查看攻略和角色，或关闭窗口 |
| `/hf auto` | 按角色切换是否在有新攻略时弹窗 |
| `/hf status` | 看当前角色实际读到的攻略来源和时间 |
| `/hf stats`、`/hf talent` | 属性、经验、专业、当前天赋分配 |
| `/hf gear`、`/hf bag`、`/hf quest` | 装备和永久附魔、背包、任务日志和进度 |

## 以后如何换攻略

用下列格式生成 **HaifengHelperNotes.toc**，覆盖 OneDrive 中的同名文件。完整路径为 `笔记\娱乐\魔兽\法师\HaifengHelper\HaifengHelperNotes\HaifengHelperNotes.toc`。游戏会在启动时扫描元数据。若启动后文件才更新，完全退出再重开最可靠，`/reload` 可能继续使用已缓存的目录信息。

```text
## Interface: 16001
## Title: HaifengHelperNotes
## LoadOnDemand: 1
## Notes: HaifengHelper offline text only
## X-HF-Format: 1
## X-HF-Date: 2026-01-02 18:00
## X-HF-Lines: 5
## X-HF-001: # 今日计划
## X-HF-002: - 先检查背包里的任务物品。
## X-HF-003: @示例法师-测试服A
## X-HF-004: # 冰法计划
## X-HF-005: - 先核对当前的装备和永久附魔。
```

- UTF-8 纯文本，建议不带 BOM。只使用示例中的元数据行，不含脚本、XML、路径或命令。修改日期和正文。Lines 为正整数，正文编号从 001 开始连续递增，每行都有内容。
- 正文最多 200 行、总计最多 24576 个 UTF-8 字节，每行值最多 200 字节。中文建议每行不超过 60 字。标题用 `# `，列表用 `- `。
- 默认通用。用单独一行 `@角色名-服务器` 切到该角色的专属内容，`@*` 切回通用，正文开头的 @ 用 @@ 转义。专属攻略优先。只有显示的文字变化才再次自动弹出。
- 首次安装在文件不存在时，从原来的「建议.md」和「角色建议」生成一次。之后请直接更新 .toc。连接存在时，手工同步工具不覆盖云端攻略。格式不完整或读取失败时显示本地备用内容。
- 若对话助手没有笔记读写权限，需自行把返回的 .toc 文件保存到该目录。插件不向任何聊天服务发送数据。

## 角色快照

魔兽只在正常下线、退出或重载界面时把数据写入本机 SavedVariables。打开背包、天赋，展开任务日志地区，再输入 `/reload` 或正常下线。若要在手机分析数据，按需运行 **3-Once.cmd**，或在需要连续导出的时段打开 **2-Sync.cmd**。二者均非查看攻略的前提。导出的是「角色快照」下的角色名-服务器.md 文件。关机前等 OneDrive 上传完成。

## 工作方式和安全

- Windows 安装器创建一个目录联接，从游戏的 `Interface\AddOns\HaifengHelperNotes` 指向 OneDrive 中同名的专用目录。需要游戏目录可写、支持 NTFS 联接。没有 Windows 登录启动项、服务或计划任务。
- 主插件只调用游戏元数据接口读取指定文字字段，不请求加载数据插件，也不解释其中的指令。**请仅使用本人可写的私人目录**。游戏本身会扫描插件目录，请勿放入其他文件、使用不可信的 .toc 或向他人开放写权限。安装器校验安装当时的文件，之后替换的文件由用户管理。
- 本机的 `HaifengHelperRead` 按角色保存自动弹窗偏好和最近阅读的正文。该内容不参与快照导出。不要将个人攻略、游戏目录、真实存档或用户名配置上传到公开仓库。
- 关闭游戏后，**4-Unlink.cmd** 断开经过核对的目录联接，保留 OneDrive 数据。更多排错、旧版兼容与卸载见 [README.txt](README.txt)。
- 免费提供源码，不自动操作角色。请遵守所在地运营规则和[暴雪 UI 插件开发规范](https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534)。未获运营方认证。

## 测试

开发测试使用 Python 3、提供 Lua 5.1 的 lupa 和 PowerShell。普通用户无需 Python。

```sh
python -m pip install lupa
python tests/smoke.py
```

测试在临时目录里使用模拟游戏接口和虚构角色，覆盖启动时读新文件、同一内容不重复打开、延迟到脱战、旧版接口、快照往返和断开连接。Linux 测试以目录符号链接替代 Windows 目录联接。仍需在真实 Windows、OneDrive 和无限服客户端检查插件目录扫描及加载行为。
