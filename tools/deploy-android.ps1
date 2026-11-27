param([string]$Serial = '', [switch]$Release)
. (Join-Path $PSScriptRoot 'common.ps1')
$step = '读取配置'
try {
    $config = Read-LocalConfig
    $step = '自动检查及正式包门禁'
    $checkArguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $PSScriptRoot 'check.ps1'))
    if ($Release) { $checkArguments += '-Release' }
    & powershell.exe @checkArguments
    if ($LASTEXITCODE) { throw '请先修复 check.ps1 报告的问题；Release 必须通过知识来源门禁。' }
    $step = 'Android 环境检查'
    if (-not $config.Sdk -or -not $config.Java) { throw '请在 config.local.ps1 填写已确认的 AndroidSdkPath 和 JavaSdkPath。SDK 安装尚未完成时请先完成 Android Studio 配置。' }
    $adb = Join-Path $config.Sdk 'platform-tools/adb.exe'
    if (-not (Test-Path $adb) -or -not (Test-Path (Join-Path $config.Java 'bin/java.exe'))) { throw '找不到 adb.exe 或 java.exe。请安装 SDK Platform-Tools，并检查 SDK 和 JDK 路径。' }
    $step = '设备授权'
    $devices = Invoke-CheckedProcess $adb @('devices') $step
    $ready = @($devices -split '\r?\n' | Where-Object { $_ -match '^\S+\s+device$' } | ForEach-Object { ($_ -split '\s+')[0] })
    if (-not $Serial) { $Serial = $config.Serial }
    if ($ready.Count -eq 0) { throw "没有已授权设备。请连接 USB 数据线，开启手机开发者选项和 USB 调试，在手机上允许本机调试。offline 时重新连接。`n$devices" }
    if (-not $Serial -and $ready.Count -eq 1) { $Serial = $ready[0] }
    if (-not $Serial -or $ready -notcontains $Serial) { throw "请用 -Serial 指定已授权设备，或填写 DeviceSerial。`n$devices" }
    $step = if ($Release) { '导出 Release APK' } else { '导出 debug APK' }
    $sdk = $config.Sdk.Replace('\','/').Replace('"','\"')
    $java = $config.Java.Replace('\','/').Replace('"','\"')
    $version = Invoke-CheckedProcess $config.Godot @('--version') '读取引擎版本'
    if ($version -notmatch '^(\d+\.\d+)') { throw '无法识别 Godot 版本，请检查 GodotPath。' }
    $settingsFile = Join-Path $env:APPDATA "Godot/editor_settings-$($Matches[1]).tres"
    $backup = if (Test-Path $settingsFile) { [IO.File]::ReadAllBytes($settingsFile) } else { $null }
    try {
        New-Item -ItemType Directory -Force (Split-Path $settingsFile) | Out-Null
        @(
            '[gd_resource type="EditorSettings" format=3]'
            ''
            '[resource]'
            ('export/android/android_sdk_path = "' + $sdk + '"')
            ('export/android/java_sdk_path = "' + $java + '"')
        ) | Set-Content -Encoding UTF8 $settingsFile
        $apk = Join-Path $BuildRoot $(if ($Release) { 'hui-release.apk' } else { 'hui-debug.apk' })
        if (Test-Path $apk) { Remove-Item -LiteralPath $apk }
        $exportMode = if ($Release) { '--export-release' } else { '--export-debug' }
        $null = Invoke-CheckedProcess $config.Godot @('--headless','--path',$ProjectRoot,$exportMode,'Android',$apk) $step 180 -GodotOutput
        if (-not (Test-Path $apk)) { throw '没有生成 APK。请安装匹配版本的导出模板，并检查 SDK 组件和 debug 签名。' }
    } finally {
        if ($null -ne $backup) { [IO.File]::WriteAllBytes($settingsFile, $backup) }
        elseif (Test-Path $settingsFile) { Remove-Item -LiteralPath $settingsFile }
    }
    $step = '安装 APK'
    $null = Invoke-CheckedProcess $adb @('-s',$Serial,'install','-r',$apk) $step 120
    if (-not $Release) {
        try {
            $huiHealth = Invoke-RestMethod -Uri 'http://127.0.0.1:8788/health' -TimeoutSec 2
            if ($huiHealth.ok -and $huiHealth.configured) {
                $null = Invoke-CheckedProcess $adb @('-s',$Serial,'reverse','tcp:8788','tcp:8788') '连接本机AI服务'
                Write-Host 'PASS 调试版通过USB连接本机AI服务；密钥仍在Windows服务端。'
            } else { Write-Host 'INFO 本机AI服务未配置，仍可使用离线示例。' }
        } catch { Write-Host 'INFO 本机AI服务未连接，仍可使用离线示例。' }
    }
    $preset = Get-Content (Join-Path $ProjectRoot 'export_presets.cfg') -Raw -Encoding UTF8
    if ($preset -notmatch '(?m)^package/unique_name="([\w.]+)"') { throw '请检查 export_presets.cfg 中的包名。' }
    $package = $Matches[1]
    $step = '启动应用'
    $resolved = Invoke-CheckedProcess $adb @('-s',$Serial,'shell','cmd','package','resolve-activity','--brief',$package) $step
    $activity = $resolved -split '\r?\n' | Where-Object { $_ -match '^[\w.]+/[\w.$]+$' } | Select-Object -Last 1
    if (-not $activity) { throw '找不到启动界面，请检查包名和 APK 安装结果。' }
    $null = Invoke-CheckedProcess $adb @('-s',$Serial,'shell','am','force-stop',$package) '停止旧进程'
    $started = Invoke-CheckedProcess $adb @('-s',$Serial,'shell','am','start','-W','-n',$activity) $step
    if ($started -match 'Error:|Exception') { throw $started }
    Start-Sleep -Seconds 4
    $appPid = (Invoke-CheckedProcess $adb @('-s',$Serial,'shell','pidof',$package) '确认应用存活').Trim()
    if ($appPid -notmatch '^\d+$') { throw '应用未正常运行，请检查 Android 崩溃日志。' }
    $step = '手机截图'
    $target = Join-Path $ProjectRoot ('docs/screenshots/android-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.png')
    New-Item -ItemType Directory -Force (Split-Path $target) | Out-Null
    $remote = '/sdcard/hui-tool-screenshot.png'
    $null = Invoke-CheckedProcess $adb @('-s',$Serial,'shell','screencap','-p',$remote) $step
    $null = Invoke-CheckedProcess $adb @('-s',$Serial,'pull',$remote,$target) $step
    $null = Invoke-CheckedProcess $adb @('-s',$Serial,'shell','rm',$remote) '清理截图'
    $step = '应用错误日志'
    $errors = Invoke-CheckedProcess $adb @('-s',$Serial,'logcat','-d',"--pid=$appPid",'*:E') $step
    Write-Host "应用 Error/Fatal 日志：`n$errors"
    if ($errors -match '(?m)^\d\d-\d\d.*\sF\s|\sE\s+(godot|AndroidRuntime)\s*:') {
        throw '检测到引擎错误或致命异常，请检查上方日志。'
    }
    if ($errors -match '(?m)^\d\d-\d\d.*\sE\s') {
        Write-Host 'WARN 进程内存在系统组件 Error 日志，已完整输出，请人工复核。部署完成不代表日志全部无错。'
    }
    Write-Host "PASS 部署完成，截图：$target"
    exit 0
} catch {
    Write-Host "FAIL $step`n$_`n请处理上面的问题后重试。签名冲突时先确认存档是否需保留，再手动处理旧应用。"
    exit 1
}
