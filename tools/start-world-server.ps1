$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSHOME 'Modules/Microsoft.PowerShell.Management/Microsoft.PowerShell.Management.psd1') -ErrorAction Stop
$huiRoot = Split-Path $PSScriptRoot -Parent
Write-Host 'HUI 世界生成服务：仅监听本机 127.0.0.1:8788。关闭此窗口将停止服务。'
& python -X utf8 -u (Join-Path $huiRoot 'server/world_server.py')
