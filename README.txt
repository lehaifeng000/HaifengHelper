HaifengHelper 1.2.0  |  Windows 无限服

安装或从 1.0.0 升级，只做一次
1. 确认你的个人 OneDrive 已登录，Windows 登录后会自动同步。请使用只有你自己能写入的私人目录。
2. 完全退出魔兽和旧版同步窗口，完整解压新版 ZIP，双击 1-Install.cmd。
   如果是首次安装，选择无限服的 Interface\AddOns 文件夹或同时包含 Interface 和 WTF 的目录。
   如果识别不到 OneDrive，请按提示选择其根目录。升级时沿用原配置和已有攻略。
3. 在 OneDrive 里右键下方的 HaifengHelperNotes 文件夹，选择「始终保留在此设备上」。
   OneDrive\笔记\娱乐\魔兽\法师\HaifengHelper\HaifengHelperNotes\HaifengHelperNotes.toc
4. 正常启动游戏。启用 HaifengHelper，保留 HaifengHelperNotes 条目。角色登录时会显示攻略来源。
   输入 /hf status 查看。显示「OneDrive」表示已读取本机的同步副本，无法确认云端是否有更新版本。

以后只开游戏即可看攻略
内容变化后会在登录约 3 秒时自动打开。战斗中会等到脱战。读过的同一份文字不会再次弹出。
/hf 打开或关闭手记。/hf auto 切换新攻略弹窗。/hf status 查看来源和版本。
/hf gear 装备，/hf talent 天赋，/hf bag 背包，/hf quest 任务，/hf stats 角色。备用命令 /haifenghelper。
首次安装仅在没有 .toc 时从旧建议或 Guide.txt 生成一次。以后换攻略请直接覆盖 HaifengHelperNotes.toc。
请保持文件名和目录不变。手机保存时不要加 .txt 或 (1)。新文件格式见项目 README.md。
游戏会在启动时扫描插件目录。若 OneDrive 在进游戏后才下载完，请完全退出所有游戏客户端再启动。
仅 /reload 不保证更新 .toc。这里没有游戏内联网、常驻工具、登录启动项或计划任务。

如果想把角色数据发到手机
查看攻略不用执行以下步骤。角色快照由游戏保存到本机 WTF，跟读取攻略分开处理。
先展开任务日志的各个地区。/hf save 只更新内存。输入 /reload、正常退回角色选择或退出才写入磁盘。
需要备份时双击 3-Once.cmd，把本插件存档复制到「角色快照」目录。也可以按需运行
2-Sync.cmd 每 5 秒自动导出，关闭窗口即停止。请等 OneDrive 上传完再关闭电脑。
备份文件名为 HaifengHelper.lua.txt，含同一游戏账号下所有已记录的角色，多账号会有数字后缀。
若助手暂时没有云盘权限，手机只需发送对应账号的存档副本，将收到的 .toc 放进攻略目录。不要执行存档。
不要分享整个 WTF、私人笔记或正式使用的攻略目录。

排错与安全
- 升级前请先关闭旧版同步窗口。新版本无需点击旧的桌面同步快捷方式。首次打开游戏前请等云盘下载完成。
- 连接目录使用当前用户的 Windows 目录联接，需要可写的本地 NTFS 游戏目录。请勿在 OneDrive 中创建反向联接。
- 自动攻略目录只放项目约定的单个纯文字 .toc 文件。请勿给他人写权限，勿放入 Lua、XML 或其他插件文件。
- 若 Windows 提示脚本未签名，请核对来源和源码。确认可信后可在原 ZIP 属性中解除锁定、重新解压。
  无需关闭杀毒软件或修改系统全局安全策略。
- 若提示本地备用页，请检查 AddOns\HaifengHelperNotes\HaifengHelperNotes.toc 是否存在，是否已下载。
  若已存在同名普通目录，安装程序会停止。请先自行核对其用途，不要直接覆盖。
- 若有新的客户端版本或接口变化，使用 /dump select(4,GetBuildInfo()) 查看接口版本。本版本预设 16001。

断开与卸载
先关游戏。双击 4-Unlink.cmd 仅断开对应的攻略目录联接，保留云盘原文件。正常使用时不要运行它。
若要卸载，先断开，再删除游戏的 Interface\AddOns\HaifengHelper、旧版桌面快捷方式及
%LOCALAPPDATA%\HaifengHelper。保留 OneDrive 笔记与 WTF 中的插件存档。不要递归删除联接目录。
