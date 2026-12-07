param([switch]$Release)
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
    # Skip generated directories before descending (Windows PowerShell 5.1 cannot walk long shader-cache paths).
    $huiFolders = [System.Collections.Generic.Stack[string]]::new()
    $huiFolders.Push($ProjectRoot)
    $scripts = @(while ($huiFolders.Count -gt 0) {
        $huiFolder = $huiFolders.Pop()
        Get-ChildItem -LiteralPath $huiFolder -Filter *.gd -File
        foreach ($huiDirectory in Get-ChildItem -LiteralPath $huiFolder -Directory) {
            if (-not (Test-Path -LiteralPath (Join-Path $huiDirectory.FullName '.gdignore')) -and $huiDirectory.Name -notin @('.godot','build','dist','.git') -and -not ($huiDirectory.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                $huiFolders.Push($huiDirectory.FullName)
            }
        }
    })
    $paths = @($scripts | ForEach-Object { 'res://' + $_.FullName.Substring($ProjectRoot.Length + 1).Replace('\', '/') })
    ConvertTo-Json -InputObject $paths | Set-Content -Encoding UTF8 (Join-Path $BuildRoot 'check-script-paths.json')
    $null = Invoke-CheckedProcess $config.Godot @('--headless','--path',$ProjectRoot,'--script',(Join-Path $PSScriptRoot 'check_scripts.gd')) 'GDScript 工程上下文解析' 60 -GodotOutput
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
    $step = 'e) events.json 格式与存档读写一致性'
    $result = Invoke-CheckedProcess $config.Godot @('--headless','--path',$ProjectRoot,'--script',(Join-Path $PSScriptRoot 'verify_m2.gd')) 'M2 无头数据验证' 60 -GodotOutput
    if ($result -notmatch 'M2_TEST PASS assertions=') { throw 'M2 测试未输出成功标记，请查看 build 日志。' }
    $sceneResult = Invoke-CheckedProcess $config.Godot @('--headless','--path',$ProjectRoot,'--fixed-fps','60','--script',(Join-Path $PSScriptRoot 'verify_m2_scene.gd'),'--quit-after','1000') 'M2 场景接线验证' 30 -GodotOutput
    if ($sceneResult -notmatch 'M2_SCENE PASS assertions=') { throw 'M2 场景测试未输出成功标记，请查看 build 日志。' }
    Write-Host 'PASS e) events.json 格式与存档读写一致性（含坏档、非法事件、写入失败）'
    $passed++
    $step = 'f) M3 数据格式与第一幕流程'
    $chapterResult = Invoke-CheckedProcess $config.Godot @('--headless','--path',$ProjectRoot,'--fixed-fps','60','--script',(Join-Path $PSScriptRoot 'verify_m3.gd'),'--quit-after','3000') 'M3 无头流程验证' 60 -GodotOutput
    if ($chapterResult -notmatch 'M3_TEST PASS assertions=') { throw 'M3 测试未输出成功标记，请查看 build 日志。' }
    Write-Host 'PASS f) M3 数据格式与第一幕流程（序章、迁移、事件、浆果、气味、触控）'
    $passed++
    $step = 'g) M4 数据格式与第二幕分支'
    $act2Result = Invoke-CheckedProcess $config.Godot @('--headless','--path',$ProjectRoot,'--fixed-fps','60','--script',(Join-Path $PSScriptRoot 'verify_m4.gd'),'--quit-after','6000') 'M4 无头分支验证' 60 -GodotOutput
    if ($act2Result -notmatch 'M4_TEST PASS assertions=') { throw 'M4 测试未输出成功标记，请查看 build 日志。' }
    Write-Host 'PASS g) M4 数据格式与第二幕分支（选择、存读档、迁移、触控与路线）'
    $passed++
    $step = 'h) 发现知识数据与队列'
    $discoveryResult = Invoke-CheckedProcess $config.Godot @('--headless','--path',$ProjectRoot,'--fixed-fps','60','--script',(Join-Path $PSScriptRoot 'verify_discoveries.gd'),'--quit-after','3000') '发现系统无头验证' 60 -GodotOutput
    if ($discoveryResult -notmatch 'DISCOVERY_TEST PASS assertions=') { throw '发现测试未输出成功标记，请查看 build 日志。' }
    $discoveryResult -split '\r?\n' | Where-Object { $_ -match '^WARN .*未核对' } | ForEach-Object { Write-Host $_ }
    Write-Host 'PASS h) 发现知识（格式、去重、存档迁移、纸条排队与输入）'
    $passed++
    $step = 'i) M5 数据格式与第三幕捕猎分支'
    $act3Result = Invoke-CheckedProcess $config.Godot @('--headless','--path',$ProjectRoot,'--fixed-fps','60','--script',(Join-Path $PSScriptRoot 'verify_m5.gd'),'--quit-after','6000') 'M5 无头捕猎验证' 60 -GodotOutput
    if ($act3Result -notmatch 'M5_TEST PASS assertions=') { throw 'M5 测试未输出成功标记，请查看 build 日志。' }
    Write-Host 'PASS i) M5 数据格式与第三幕（捕猎时序、重试、四分支、存档迁移与路线）'
    $passed++
    $step = 'j) M6 主页数据、个人档案与导航'
    $homeResult = Invoke-CheckedProcess $config.Godot @('--headless','--path',$ProjectRoot,'--fixed-fps','60','--script',(Join-Path $PSScriptRoot 'verify_m6.gd'),'--quit-after','6000') 'M6 无头档案验证' 60 -GodotOutput
    if ($homeResult -notmatch 'M6_TEST PASS assertions=') { throw 'M6 测试未输出成功标记，请查看 build 日志。' }
    Write-Host 'PASS j) M6（世界/卡片格式、档案迁移、重开隔离、坏档、导航与卡片）'
    $passed++
    $step = 'k) 本地数据清除事务与真实磁盘回滚'
    $clearResult = Invoke-CheckedProcess $config.Godot @('--headless','--path',$ProjectRoot,'--fixed-fps','60','--script',(Join-Path $PSScriptRoot 'verify_clear.gd'),'--quit-after','3000') '清除事务真盘验证' 60 -GodotOutput
    if ($clearResult -notmatch 'CLEAR_TEST PASS assertions=') { throw '清除事务测试未输出成功标记，请查看 build 日志。' }
     Write-Host 'PASS k) 清除事务（正常清除、逐层失败、回滚、未来版本、隔离副本、重启）'
     $passed++
     $step = 'l) 界面外壳（路由、返回键、弹层、入口状态）'
     $uiResult = Invoke-CheckedProcess $config.Godot @('--headless','--path',$ProjectRoot,'--fixed-fps','60','--script',(Join-Path $PSScriptRoot 'verify_ui.gd'),'--quit-after','30000') '界面外壳无头验证' 60 -GodotOutput
     if ($uiResult -notmatch 'UI_TEST PASS assertions=') { throw '界面外壳测试未输出成功标记，请查看 build 日志。' }
      Write-Host 'PASS l) 界面外壳（五页预加载、路由栈、返回键顺序、弹层、soon 入口、连点稳定）'
      $passed++
      $step = 'm) 世界目录数据化（meta.json、货架扫描、夹具世界）'
      $worldResult = Invoke-CheckedProcess $config.Godot @('--headless','--path',$ProjectRoot,'--fixed-fps','60','--script',(Join-Path $PSScriptRoot 'verify_worlds.gd'),'--quit-after','1000') '世界目录无头验证' 30 -GodotOutput
      if ($worldResult -notmatch 'WORLD_TEST PASS assertions=') { throw '世界目录测试未输出成功标记，请查看 build 日志。' }
      Write-Host 'PASS m) 世界目录（meta 校验、旧 id 归一、夹具世界入货架不改代码）'
      $passed++
    $step = 'n) World Engine 协议、独立存档与动态体验'
    foreach ($huiTest in @(@('verify_world_engine.gd','WORLD_ENGINE_TEST'),@('verify_world_session.gd','ENGINE_SESSION_TEST'),@('verify_dynamic_experience.gd','DYNAMIC_TEST'))) {
        $huiResult = Invoke-CheckedProcess $config.Godot @('--headless','--path',$ProjectRoot,'--script',(Join-Path $PSScriptRoot $huiTest[0])) $huiTest[1] 30 -GodotOutput
        if ($huiResult -notmatch ($huiTest[1] + ' PASS assertions=')) { throw "$($huiTest[1]) 未通过" }
    }
    Write-Host 'PASS n) World Engine（协议、旧档迁移、备份保护、动态事件、选择去重与频率限制）'
    $passed++
    if ($Release) {
        $step = '正式包知识来源审核'
        $null = Invoke-CheckedProcess $config.Godot @('--headless','--path',$ProjectRoot,'--script',(Join-Path $PSScriptRoot 'check_release.gd')) 'Release 知识检查' 30 -GodotOutput
        Write-Host 'PASS Release：全部知识有来源且已人工核对'
    }
    Write-Host 'PASS 汇总：14/14 检查通过'
    exit 0
} catch {
    Write-Host "FAIL $step`n$_"
    Write-Host "FAIL 汇总：$passed/14 已通过，后续检查已停止"
    exit 1
}

finally {
    $env:APPDATA = $oldAppData
    $env:LOCALAPPDATA = $oldLocalData
}
