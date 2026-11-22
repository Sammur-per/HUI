# 可从任何工作目录执行；无需 Android SDK 或 JDK。
. (Join-Path $PSScriptRoot 'common.ps1')
$step = '读取 Godot 配置'
$passed = 0
$oldAppData = $env:APPDATA
$oldLocalData = $env:LOCALAPPDATA
$env:APPDATA = Join-Path $BuildRoot 'check-profile/roaming'
$env:LOCALAPPDATA = Join-Path $BuildRoot 'check-profile/local'
New-Item -ItemType Directory -Force $env:APPDATA,$env:LOCALAPPDATA | Out-Null
try {
    $config = Read-LocalConfig
    $step = 'a) JSON 语法'
    $jsonFiles = @(Get-ChildItem (Join-Path $ProjectRoot 'data') -Filter *.json -Recurse -File -ErrorAction Stop)
    foreach ($file in $jsonFiles) {
        try { Get-Content $file.FullName -Raw -Encoding UTF8 | ConvertFrom-Json -ErrorAction Stop | Out-Null }
        catch { throw "$($file.FullName) JSON 不合法。请检查逗号、引号和括号。`n$_" }
    }
    Write-Host "PASS a) JSON 语法（$($jsonFiles.Count) 个文件，空目录跳过）"
    $passed++
    $step = 'b) GDScript 解析'
    $null = Invoke-CheckedProcess $config.Godot @('--headless','--path',$ProjectRoot,'--editor','--import') '工程导入' 90 -GodotOutput
    $scripts = @(Get-ChildItem $ProjectRoot -Filter *.gd -Recurse -File | Where-Object { $_.FullName -notmatch '[\\/](\.godot|build|dist|\.git)[\\/]' })
    foreach ($script in $scripts) {
        $null = Invoke-CheckedProcess $config.Godot @('--headless','--path',$ProjectRoot,'--check-only','--script',$script.FullName) "解析 $($script.Name)" 30 -GodotOutput
    }
    Write-Host "PASS b) GDScript 解析（$($scripts.Count) 个脚本，含工程导入）"
    $passed++
    $step = 'c) 主场景启动'
    $null = Invoke-CheckedProcess $config.Godot @('--headless','--path',$ProjectRoot,'--fixed-fps','60','--quit-after','180') '主场景启动' 30 -GodotOutput
    Write-Host 'PASS c) 主场景启动（180 帧，模拟 3 秒，无脚本错误）'
    $passed++
    $step = 'd) 约定目录'
    foreach ($folder in @('scenes','scripts/core','scripts/ai','scripts/ui','data','assets','docs','server')) {
        if (-not (Test-Path (Join-Path $ProjectRoot $folder) -PathType Container)) { throw "缺少目录 $folder。请恢复 AGENTS.md 约定的目录。" }
    }
    Write-Host 'PASS d) 约定目录（8/8）'
    $passed++
    Write-Host 'PASS 汇总：4/4 检查通过'
    exit 0
} catch {
    Write-Host "FAIL $step`n$_"
    Write-Host "FAIL 汇总：$passed/4 已通过，后续检查已停止"
    exit 1
}

finally {
    $env:APPDATA = $oldAppData
    $env:LOCALAPPDATA = $oldLocalData
}
