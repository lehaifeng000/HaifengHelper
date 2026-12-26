# HaifengHelper 1.1.0 | Windows PowerShell 5.1+ | local files only
[CmdletBinding()]
param(
    [ValidateSet('Setup','Install','Watch','Once','Unlink')][string]$Mode = 'Watch',
    [string]$Game,
    [string]$Drive,
    [string]$LocalRoot = (Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'HaifengHelper')
)
$ErrorActionPreference = 'Stop'
$Utf8 = New-Object System.Text.UTF8Encoding($false,$true)
$ProgressPreference = 'SilentlyContinue'
$Config = Join-Path $LocalRoot 'settings.json'
$OfflineHeader = '-- HaifengHelper offline notes v1'
$Seen = @{}
function Save-PlainFile([string]$Path,[string]$Text) {
    $tmp = $Path + '.' + [guid]::NewGuid().ToString('N') + '.tmp'
    try {
        [IO.File]::WriteAllText($tmp,$Text,$Utf8)
        if ([IO.File]::Exists($Path)) {
            $bak = $tmp + '.old'
            [IO.File]::Replace($tmp,$Path,$bak)
            [IO.File]::Delete($bak)
        } else { [IO.File]::Move($tmp,$Path) }
    } finally {
        if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) }
    }
}
function Read-Limited([string]$Path,[int]$Max) {
    $file = Get-Item -LiteralPath $Path
    if ($file.Length -gt $Max) { throw "文件过大，跳过 $($file.Name)" }
    return [IO.File]::ReadAllText($Path,$Utf8)
}
function New-DirectoryIfNeeded([string]$Path) {
    [void][IO.Directory]::CreateDirectory($Path)
}
function Select-Folder([string]$Prompt) {
    Add-Type -AssemblyName System.Windows.Forms
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    try {
        $dialog.Description = $Prompt
        $dialog.ShowNewFolderButton = $false
        if ($dialog.ShowDialog() -ne [Windows.Forms.DialogResult]::OK) { throw '已取消选择。' }
        return $dialog.SelectedPath
    } finally { $dialog.Dispose() }
}
function Find-Game([string]$Folder) {
    $path = (Get-Item -LiteralPath $Folder).FullName
    if ((Split-Path $path -Leaf) -eq 'AddOns') { $path = Split-Path $path -Parent }
    if ((Split-Path $path -Leaf) -eq 'Interface') { $path = Split-Path $path -Parent }
    if ([IO.Directory]::Exists((Join-Path $path '_forever_'))) { $path = Join-Path $path '_forever_' }
    if (![IO.Directory]::Exists((Join-Path $path 'Interface')) -or ![IO.Directory]::Exists((Join-Path $path 'WTF'))) {
        throw '没有在同一层找到 Interface 和 WTF。请先登录一次无限服并正常退出，再选 CurseForge 中对应的 AddOns 文件夹。'
    }
    if ((Split-Path $path -Leaf) -eq '_retail_') { throw '你选的是正式服。请重新选择无限服的目录。' }
    return $path
}
function Backup-Package([string]$Folder) {
    $zip = Join-Path $Folder 'HaifengHelper-1.1.0.zip'
    if ([IO.File]::Exists($zip)) { return }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $tmp = $zip + '.' + [guid]::NewGuid().ToString('N') + '.tmp'
    try {
        $archive = [IO.Compression.ZipFile]::Open($tmp,'Create')
        try {
            foreach ($file in @('1-Install.cmd','2-Sync.cmd','3-Once.cmd','4-Unlink.cmd','Bridge.ps1','README.txt','建议.md','HaifengHelper/HaifengHelper.toc','HaifengHelper/Advice.lua','HaifengHelper/Collect.lua','HaifengHelper/Notebook.lua','HaifengHelper/Panel.lua')) {
                [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,(Join-Path $PSScriptRoot $file),("HaifengHelper-1.1.0/"+$file))
            }
        } finally { $archive.Dispose() }
        [IO.File]::Move($tmp,$zip)
    } finally { if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) } }
}
function Install-Notebook {
    $path = $Game
    if (!$path -and [IO.File]::Exists($Config)) {
        $old=ConvertFrom-Json -InputObject (Read-Limited $Config 8192)
        if ([IO.Directory]::Exists($old.Game)) { $path=$old.Game }
    }
    if (!$path) { $path = Select-Folder '请选择魔兽无限的游戏目录（里面有 Interface 和 WTF），也可选它的 AddOns 文件夹。' }
    $path = Find-Game $path
    $root = $Drive
    if (!$root) {
        $root = $env:OneDriveConsumer
        if (!$root -and $env:OneDrive -and $env:OneDrive -ne $env:OneDriveCommercial) { $root = $env:OneDrive }
        if (!$root -or ![IO.Directory]::Exists($root)) { $root = Select-Folder '请选择个人 OneDrive 的根目录，工具会自动创建笔记子目录。' }
    }
    $root = (Get-Item -LiteralPath $root).FullName
    $data = Join-Path $root '笔记/娱乐/魔兽/法师/HaifengHelper'
    if (!$Drive -and $old -and [IO.Directory]::Exists($old.Notes)) { $data=$old.Notes }
    $addon = Join-Path $path 'Interface/AddOns/HaifengHelper'
    if ([IO.Directory]::Exists($addon) -and [IO.Directory]::GetFileSystemEntries($addon).Length -gt 0) {
        $toc = Join-Path $addon 'HaifengHelper.toc'
        if (![IO.File]::Exists($toc) -or !(Read-Limited $toc 16384).Contains('## SavedVariables: HaifengHelperDB')) {
            throw "目标已有其他文件，未覆盖。请先检查 $addon"
        }
    }
    if (![IO.File]::Exists((Join-Path $PSScriptRoot 'HaifengHelper/HaifengHelper.toc'))) { throw '请先完整解压安装包再运行。' }
    Write-Host "插件位置  $addon"
    Write-Host "笔记位置  $data"
    foreach ($d in @($addon,$LocalRoot,$data,(Join-Path $data '角色快照'),(Join-Path $data '角色建议'))) { New-DirectoryIfNeeded $d }
    foreach ($file in @('HaifengHelper.toc','Collect.lua','Notebook.lua','Panel.lua','Advice.lua')) {
        $to=Join-Path $addon $file
        if ($file -eq 'Advice.lua' -and [IO.File]::Exists($to)) { continue }
        [IO.File]::Copy((Join-Path $PSScriptRoot "HaifengHelper/$file"),$to,$true)
    }
    foreach ($file in @('Bridge.ps1','2-Sync.cmd','3-Once.cmd','4-Unlink.cmd')) {
        $from=Join-Path $PSScriptRoot $file
        $to=Join-Path $LocalRoot $file
        if ($from -ne $to) { [IO.File]::Copy($from,$to,$true) }
    }
    foreach ($file in @('建议.md','README.txt')) {
        $to=Join-Path $data $file
        if ($file -eq 'README.txt') { $to=Join-Path $data '使用说明-1.1.0.txt' }
        if (![IO.File]::Exists($to)) { [IO.File]::Copy((Join-Path $PSScriptRoot $file),$to) }
    }
    Save-PlainFile $Config (ConvertTo-Json -InputObject @{Game=$path;Notes=$data})
    try { Backup-Package $data } catch { Write-Warning "备份安装包失败，可自行保存 zip。$($_.Exception.Message)" }

}

# Parse only a tagged UTF-8 string. Never dot-source or evaluate SavedVariables.
function Get-SnapshotTime([string]$Content) {
    if ($Content -cmatch '(?m)^采集时间 [^\r\n]*  ·  HaifengHelper v1  ·  (\d{9,12})\r?$') { return [long]$Matches[1] }
    return 0
}
function Export-Snapshots([string]$File) {
    $raw = Read-Limited $File 16777216
    if ($raw -notmatch '(?m)^\s*HaifengHelperDB\s*=\s*\{' -or $raw -notmatch '\}\s*$') { throw '正在等待游戏写完存档。' }
    $records = [regex]::Matches($raw,'"HF1:([^"\\\r\n]+)"')
    if ($records.Count -eq 0) { throw '未发现完整角色快照，请进入游戏后输入 /reload。' }
    foreach ($record in $records) {
        $doc = $record.Groups[1].Value.Replace('%0A',([string][char]10)).Replace('%22','"').Replace('%5C','\').Replace('%25','%')
        if ($doc -cnotmatch '\A# ([\p{L}\p{M}\p{Nd} _·''（）()－-]{1,100})\n\n采集时间 ') { throw '角色文件名异常，未导出。' }
        $role = $Matches[1]
        $when = Get-SnapshotTime $doc
        if (!$when -or !$doc.Contains("## 任务")) { throw '数据不完整，保留上次导出。' }
        $out = Join-Path $OutDir ($role+'.md')
        if ([IO.File]::Exists($out)) {
            $prior = Read-Limited $out 1048576
            $oldTime = Get-SnapshotTime $prior
            if (!$oldTime) { throw "同名文件不属于插件，未覆盖 $role.md" }
            if ($oldTime -gt $when -or $prior -ceq $doc) { continue }
        }
        Save-PlainFile $out $doc
        Write-Host "已导出  $role.md  等待 OneDrive 上传。" -ForegroundColor Green
    }
}

# Escape text as a Lua string literal. Never accept scripts, commands, or file paths from a note.
function ConvertTo-LuaString([string]$Text) {
    $value = $Text.Replace('\','\\').Replace('"','\"').Replace([string][char]10,'\n')
    return '"' + $value + '"'
}
function Read-Notes {
    $sources = @()
    $common = Join-Path $Notes '建议.md'
    if ([IO.File]::Exists($common)) { $sources += Get-Item -LiteralPath $common }
    $personal = Join-Path $Notes '角色建议'
    if ([IO.Directory]::Exists($personal)) {
        $sources += @(Get-ChildItem -LiteralPath $personal -Filter '*.md' -File | Sort-Object Name)
    }
    if (!$sources.Count) { throw '没有找到建议.md 或角色建议，保留原有游戏内建议。' }
    if ($sources.Count -gt 50) { throw '建议文件过多，请只保留当前角色的建议。' }
    $items = @()
    foreach ($src in $sources) {
        $key = $src.BaseName
        if ($src.FullName -eq $common) { $key='*' }
        elseif ($key -notmatch '^[\p{L}\p{M}\p{Nd} _·''（）()－-]{1,100}$') { continue }
        $body = (Read-Limited $src.FullName 24576).Replace([string][char]13,'')
        $body = ($body -replace '[\x00-\x09\x0B-\x1F\x7F]',' ').Trim()
        if (!$body -or ($body.Split([char]10).Count -gt 250) -or $body -match '[^\n]{701}') {
            throw "请检查 $($src.Name)，建议不能为空，最多 250 行、每行 700 字。"
        }
        $items += [pscustomobject]@{Key=$key;Body=$body;Stamp=$src.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')}
    }
    if (!$items.Count) { throw '没有有效建议，保留原有游戏内建议。' }
    return $items
}
function Import-Notes {
    $rows = @($OfflineHeader,'local _, H = ...','H.notes = {')
    foreach ($entry in (Read-Notes)) {
        $stamp=$entry.Stamp
        $key=$entry.Key
        $body=$entry.Body
        $rows += ('    ['+(ConvertTo-LuaString $key)+'] = { stamp = "'+$stamp+'", text = '+(ConvertTo-LuaString $body)+' },')
    }
    if ($rows.Count -le 3) { throw '没有有效建议，保留原有游戏内建议。' }
    $rows += '}'
    $rows += ''
    $content = $rows -join ([string][char]10)
    $original = ''
    if ([IO.File]::Exists($Offline)) {
        $original=Read-Limited $Offline 4194304
        if (!$original.StartsWith($OfflineHeader)) { throw 'Advice.lua 已被其他程序替换，请检查后重装。' }
    }
    if ($original -cne $content) {
        Save-PlainFile $Offline $content
        Write-Host '建议已写入插件。下次登录可见，已在游戏中可输入 /reload。' -ForegroundColor Cyan
    }
}
function Sync-Notebook {
    $problems=@()
    # Existing 1.0.0 actions remain available for snapshot export and fallback.
    if (![IO.File]::Exists((Join-Path $base 'Interface/AddOns/HaifengHelperNotes/HaifengHelperNotes.toc'))) {
        try { Import-Notes } catch { $problems += $_.Exception.Message }
    }
    $found=$false
    if ([IO.Directory]::Exists($Accounts)) {
        foreach ($account in (Get-ChildItem -LiteralPath $Accounts -Directory)) {
            $path=Join-Path $account.FullName 'SavedVariables/HaifengHelper.lua'
            if (![IO.File]::Exists($path)) { continue }
            $found=$true
            try {
                $file=Get-Item -LiteralPath $path
                $version="$($file.Length)/$($file.LastWriteTimeUtc.Ticks)"
                if ($script:Seen[$path] -ceq $version) { continue }
                Export-Snapshots $path
                $script:Seen[$path]=$version
            } catch { $problems += $_.Exception.Message }
        }
    }
    if (!$found -and !$script:waiting) {
        Write-Host '暂未找到存档。首次进游戏后等待几秒，展开任务日志各地区，输入 /reload。'
        $script:waiting=$true
    }
    if ($problems.Count) { throw ($problems -join '  ') }
}
# A dedicated directory junction lets WoW scan just one extra TOC when it starts.
# Never point the game at all of OneDrive or link the entire AddOns/WTF tree.
function New-GuideText {
    $lines = New-Object 'System.Collections.Generic.List[string]'
    foreach ($entry in (Read-Notes)) {
        if ($entry.Key -ne '*') { $lines.Add('@'+$entry.Key) }
        foreach ($raw in $entry.Body.Split([char]10)) {
            $line=$raw.Trim()
            while ($line.Length -gt 0) {
                $n=[Math]::Min(190,$line.Length)
                while ([char]::IsHighSurrogate($line[$n-1]) -or $Utf8.GetByteCount($line.Substring(0,$n)) -gt 190) { $n-- }
                $part=$line.Substring(0,$n).Trim()
                if ($part.StartsWith('@')) { $part='@'+$part }
                if ($part) { $lines.Add($part) }
                $line=$line.Substring($n).TrimStart()
            }
        }
    }
    if ($lines.Count -lt 1 -or $lines.Count -gt 200 -or $Utf8.GetByteCount(($lines -join '')) -gt 24576) {
        throw '建议过长。请将初次导入的攻略精简到 200 行、24 KiB 以内。'
    }
    $headers=@('## Interface: 16001','## Title: HaifengHelperNotes','## LoadOnDemand: 1',
        '## Notes: HaifengHelper offline text only','## X-HF-Format: 1',
        ('## X-HF-Date: '+(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')),('## X-HF-Lines: '+$lines.Count))
    for ($i=0; $i -lt $lines.Count; $i++) {
        $headers+=('## X-HF-{0:D3}: {1}' -f ($i+1),$lines[$i])
    }
    return ($headers -join [char]10)+[char]10
}
function Test-GuideFolder([string]$Directory) {
    $record=Join-Path $Directory 'HaifengHelperNotes.toc'
    foreach ($item in (Get-ChildItem -LiteralPath $Directory -Force)) {
        if ($item.Name -eq 'desktop.ini' -and !$item.PSIsContainer) { continue }
        if ($item.FullName -ne $record -or $item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint -and $item.LinkType)) {
            throw '攻略目录只能放 HaifengHelperNotes.toc。请检查是否有其他文件或链接。'
        }
    }
    if (![IO.File]::Exists($record)) { Save-PlainFile $record (New-GuideText) }
    $contents=Read-Limited $record 40000
    $fields=@{}
    foreach ($raw in $contents.Split([char]10)) {
        $line=$raw.Trim()
        if (!$line) { continue }
        if ($line -cnotmatch '^## (Interface|Title|Notes|LoadOnDemand|X-HF-(?:Format|Date|Lines|[0-9]{3})): (.+)$') {
            throw '攻略应当只包含约定的文字字段，已停止连接。'
        }
        $k=$Matches[1]
        $value=$Matches[2]
        if ($fields.ContainsKey($k)) { throw "攻略字段重复 $k" }
        $fields[$k]=$value
    }
    if ($fields['Interface'] -ne '16001' -or $fields['LoadOnDemand'] -ne '1' -or $fields['X-HF-Format'] -ne '1' -or
        !$fields['X-HF-Date'] -or $Utf8.GetByteCount($fields['X-HF-Date']) -gt 60 -or $fields['X-HF-Lines'] -notmatch '^[1-9][0-9]{0,2}$') {
        throw '攻略版本或格式不匹配。'
    }
    $count=[int]$fields['X-HF-Lines']
    if ($count -gt 200) { throw '攻略行数过多。' }
    $size=0
    for ($i=1; $i -le $count; $i++) {
        $line=$fields[('X-HF-{0:D3}' -f $i)]
        if (!$line -or $line -match '[\x00-\x1F\x7f]' -or $Utf8.GetByteCount($line) -gt 200) {
            throw "第 $i 行为空、过长或格式错误。"
        }
        $size+=$Utf8.GetByteCount($line)
    }
    if ($size -gt 24576) { throw '攻略总长度超过 24 KiB。' }
}
function Set-GuideLink([switch]$Remove) {
    $dir=Join-Path $Notes 'HaifengHelperNotes'
    $link=Join-Path $base 'Interface/AddOns/HaifengHelperNotes'
    $type=if ($env:OS -eq 'Windows_NT') { 'Junction' } else { 'SymbolicLink' }
    $prior=Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
    if ($prior) {
        if ($prior.LinkType -ne $type -or [string]::IsNullOrEmpty([string]$prior.Target) -or
            [IO.Path]::GetFullPath([string]$prior.Target) -ne [IO.Path]::GetFullPath($dir)) {
            throw "同名文件夹或链接不属于本插件，未修改。请检查 $link"
        }
    }
    if ($Remove) {
        # Never recursively remove anything. This removes only the verified link.
        if ($prior) { [IO.Directory]::Delete($link) }
        Write-Host '已断开攻略目录连接。OneDrive 笔记和角色快照均已保留。'
        return
    }
    New-DirectoryIfNeeded $dir
    $sourceDirectory=Get-Item -LiteralPath $dir -Force
    if ($sourceDirectory.LinkType -in @('Junction','SymbolicLink')) { throw '攻略目录本身不能是目录链接。' }
    Test-GuideFolder $dir
    if (!$prior) { [void](New-Item -ItemType $type -Path $link -Target $dir -ErrorAction Stop) }
    $viaLink=Join-Path $link 'HaifengHelperNotes.toc'
    if (![IO.File]::Exists($viaLink)) { throw '未能通过游戏目录看到攻略文件，请检查 OneDrive 与磁盘格式。' }
    Write-Host "已连接  $dir" -ForegroundColor Green
    Write-Host '下次正常启动游戏即可加载。没有设置 Windows 自启动或后台任务。'
}
try {
    if ($Mode -eq 'Setup' -or $Mode -eq 'Install') { Install-Notebook }
    if (![IO.File]::Exists($Config)) { throw '找不到本地配置。请先解压并运行 1-Install.cmd。' }
    $settings=ConvertFrom-Json -InputObject (Read-Limited $Config 8192)
    $base=Find-Game $settings.Game
    $Notes=$settings.Notes
    if ($Mode -eq 'Unlink') { Set-GuideLink -Remove; exit 0 }
    $Accounts=Join-Path $base 'WTF/Account'
    $OutDir=Join-Path $Notes '角色快照'
    $Offline=Join-Path $base 'Interface/AddOns/HaifengHelper/Advice.lua'
    if (![IO.Directory]::Exists($Notes)) { throw '无法访问笔记目录。检查 OneDrive 后重新运行。' }
    if (![IO.File]::Exists((Join-Path $base 'Interface/AddOns/HaifengHelper/HaifengHelper.toc'))) { throw '游戏插件文件缺失，请重装。' }
    New-DirectoryIfNeeded $OutDir
    Write-Host "HaifengHelper  ·  $Notes"
    if ($Mode -eq 'Setup' -or $Mode -eq 'Install') {
        Set-GuideLink
        Write-Host '安装完成。请完全重启游戏，确认 HaifengHelper 已启用。' -ForegroundColor Green
        try { Sync-Notebook } catch { Write-Warning $_.Exception.Message }
        exit 0
    }
    if ($Mode -eq 'Once') { Sync-Notebook; exit 0 }
    Write-Host '每 5 秒检查一次本地文件。可最小化本窗口。关闭窗口即停止，不会自动开机启动。'
    $warning=''
    while ($true) {
        try {
            Sync-Notebook
            if ($warning) { Write-Host '同步已恢复。' }
            $warning=''
        } catch {
            if ($warning -ne $_.Exception.Message) { $warning=$_.Exception.Message; Write-Warning $warning }
        }
        Start-Sleep -Seconds 5
    }
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}
