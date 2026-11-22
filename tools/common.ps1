$ErrorActionPreference = 'Stop'
$ProjectRoot = Split-Path $PSScriptRoot -Parent
$BuildRoot = Join-Path $ProjectRoot 'build'
New-Item -ItemType Directory -Force $BuildRoot | Out-Null

function Read-LocalConfig {
    $path = Join-Path $PSScriptRoot 'config.local.ps1'
    if (-not (Test-Path $path)) {
        throw '缺少 tools/config.local.ps1。请复制 config.example.ps1 并填写本机路径。'
    }
    . $path
    if (-not $GodotPath -or -not (Test-Path -LiteralPath $GodotPath -PathType Leaf)) {
        throw 'GodotPath 无效。请在 config.local.ps1 填写 Godot 可执行文件的完整路径。'
    }
    [pscustomobject]@{
        Godot = $GodotPath
        Sdk = $AndroidSdkPath
        Java = $JavaSdkPath
        Serial = $DeviceSerial
    }
}

function Invoke-CheckedProcess {
    param(
        [string]$File,
        [string[]]$Arguments,
        [string]$Step,
        [int]$TimeoutSeconds = 60,
        [switch]$GodotOutput
    )
    $id = [Guid]::NewGuid().ToString('N')
    $stdout = Join-Path $BuildRoot "$id.out.log"
    $stderr = Join-Path $BuildRoot "$id.err.log"
    # Windows 文件名不能包含双引号；为带空格的路径保留参数边界。
    $quoted = @($Arguments | ForEach-Object { '"' + $_.Replace('"', '\"') + '"' })
    $process = Start-Process -FilePath $File -ArgumentList $quoted -PassThru -WindowStyle Hidden -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    try {
        $null = $process.Handle
        if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
            Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue
            throw "$Step 超时。请检查工具是否卡住，关闭相关进程后重试。"
        }
        $process.WaitForExit()
        $output = ((Get-Content $stdout -Raw -Encoding UTF8 -ErrorAction SilentlyContinue) + "`n" + (Get-Content $stderr -Raw -Encoding UTF8 -ErrorAction SilentlyContinue)).Trim()
        if ($process.ExitCode -ne 0 -or ($GodotOutput -and $output -match '(?im)^\s*(ERROR:|SCRIPT ERROR:|.*Parse Error:|.*Failed to load script)')) {
            throw "$Step 失败，退出码 $($process.ExitCode)。请根据下面日志修正后重试。`n$output"
        }
        return $output
    } finally {
        if (-not $process.HasExited) { Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue }
        $process.Dispose()
    }
}
