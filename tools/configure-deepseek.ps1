$ErrorActionPreference = 'Stop'
Write-Host 'HUI DeepSeek：本机安全配置' -ForegroundColor Cyan
Write-Host 'API Key 只在此窗口输入，请勿发到聊天中。输入时不会显示内容。'
$huiSecureKey = Read-Host '请输入 DeepSeek API Key' -AsSecureString
if ($huiSecureKey.Length -lt 16) { throw '密钥长度不足，未保存。' }
$huiCredentialFolder = Join-Path $env:LOCALAPPDATA 'HUI\credentials'
New-Item -ItemType Directory -Force -Path $huiCredentialFolder | Out-Null
$huiCredentialPath = Join-Path $huiCredentialFolder 'deepseek.dpapi'
$huiEncryptedKey = ConvertFrom-SecureString -SecureString $huiSecureKey
[System.IO.File]::WriteAllText($huiCredentialPath, $huiEncryptedKey, [System.Text.UTF8Encoding]::new($false))
$huiIdentity = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
$huiAcl = [System.Security.AccessControl.FileSecurity]::new()
$huiAcl.SetAccessRuleProtection($true, $false)
$huiRule = [System.Security.AccessControl.FileSystemAccessRule]::new($huiIdentity, 'FullControl', 'Allow')
$huiAcl.AddAccessRule($huiRule)
Set-Acl -LiteralPath $huiCredentialPath -AclObject $huiAcl
$huiSecureKey.Dispose()
Remove-Variable huiEncryptedKey -ErrorAction SilentlyContinue
Write-Host '已加密保存，仅当前 Windows 账户可读取。此步骤没有进行 API 调用。' -ForegroundColor Green
Write-Host '可以关闭本窗口，并在聊天中回复“已配置”。不要发送密钥。'
