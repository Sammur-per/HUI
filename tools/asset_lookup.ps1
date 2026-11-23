# HUI 素材检索与目录校验（PowerShell 5.1 可用，无第三方依赖）
# 用法：
#   tools/asset_lookup.ps1 -Query 狐狸
#   tools/asset_lookup.ps1 -Status review -Category 角色
#   tools/asset_lookup.ps1 -Validate
#   tools/asset_lookup.ps1 -Query fox -Json
param(
    [string]$Query = '',
    [string]$Status = '',
    [string]$Category = '',
    [string]$Source = '',
    [switch]$Validate,
    [switch]$Json
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$catalogPath = Join-Path $root 'docs/ASSET_CATALOG.json'
$states = @('incoming', 'review', 'approved', 'rejected')
$sources = @('AI_GENERATED', 'LICENSED', 'COMMISSIONED', 'MODIFIED', 'PROCEDURAL', 'UNKNOWN')
$uses = @('allowed', 'not_allowed', 'unconfirmed')

if (-not (Test-Path -LiteralPath $catalogPath)) {
    Write-Host "FAIL 找不到资产目录：docs/ASSET_CATALOG.json"
    exit 1
}
try {
    $raw = Get-Content -LiteralPath $catalogPath -Raw -Encoding UTF8
    $catalog = $raw | ConvertFrom-Json -ErrorAction Stop
} catch {
    Write-Host "FAIL 资产目录 JSON 无法解析：$_"
    exit 1
}

function Get-Entries {
    $list = @()
    if ($catalog.assets) { $list += $catalog.assets }
    if ($catalog.procedural) { $list += $catalog.procedural }
    return $list
}

if ($Validate) {
    $fail = 0
    $entries = @(Get-Entries)
    if ($entries.Count -eq 0) { Write-Host "FAIL 目录为空"; exit 1 }

    if (-not $catalog.schema_version) { Write-Host "FAIL 缺少 schema_version"; $fail++ }
    if (-not $catalog.conventions) { Write-Host "FAIL 缺少 conventions"; $fail++ }

    # 1) 编号唯一且符合格式
    $seen = @{}
    foreach ($entry in $entries) {
        $id = [string]$entry.id
        if ($id -notmatch '^HUI-(FOX|SHARED|PROC)-[A-Z]{2,8}-\d{4}$') {
            Write-Host "FAIL 编号格式不合法：$id"
            $fail++
        }
        if ($seen.ContainsKey($id)) {
            Write-Host "FAIL 编号重复：$id"
            $fail++
        }
        $seen[$id] = $true
    }

    # 2) 状态 / 来源 / 商用三态合法
    foreach ($entry in $entries) {
        if ($states -notcontains [string]$entry.status) {
            Write-Host "FAIL 状态非法：$($entry.id) -> $($entry.status)"
            $fail++
        }
        if ($sources -notcontains [string]$entry.source_type) {
            Write-Host "FAIL 来源类型非法：$($entry.id) -> $($entry.source_type)"
            $fail++
        }
        if ($uses -notcontains [string]$entry.commercial_use) {
            Write-Host "FAIL 商用状态非法：$($entry.id) -> $($entry.commercial_use)"
            $fail++
        }
    }

    # 3) 核心政策：未确认授权不得 approved
    foreach ($entry in $entries) {
        if ([string]$entry.status -eq 'approved' -and [string]$entry.commercial_use -ne 'allowed') {
            Write-Host "FAIL 未确认授权却标记 approved：$($entry.id)（commercial_use=$($entry.commercial_use)）"
            $fail++
        }
    }

    # 4) 文件真实存在
    foreach ($entry in $entries) {
        $rel = [string]$entry.path
        if (-not $rel) {
            if ([string]$entry.source_type -ne 'PROCEDURAL') {
                Write-Host "FAIL 缺少 path：$($entry.id)"
                $fail++
            }
            continue
        }
        $full = Join-Path $root ($rel -replace '/', '\')
        if (-not (Test-Path -LiteralPath $full)) {
            Write-Host "FAIL 文件不存在：$($entry.id) -> $rel"
            $fail++
        }
    }

    # 5) used_by 必须是真实存在的 res:// 路径
    foreach ($entry in $entries) {
        foreach ($ref in @($entry.used_by)) {
            if (-not $ref) { continue }
            $rel = ([string]$ref) -replace '^res://', ''
            $full = Join-Path $root ($rel -replace '/', '\')
            if (-not (Test-Path -LiteralPath $full)) {
                Write-Host "FAIL used_by 指向不存在的文件：$($entry.id) -> $ref"
                $fail++
            }
        }
    }

    # 6) 世界档案
    if ($catalog.worlds) {
        $worldIds = @{}
        foreach ($world in $catalog.worlds) {
            if ($worldIds.ContainsKey([string]$world.id)) {
                Write-Host "FAIL 世界 id 重复：$($world.id)"
                $fail++
            }
            $worldIds[[string]$world.id] = $true
            if (-not $world.style_profile) {
                Write-Host "FAIL 世界缺少 style_profile：$($world.id)"
                $fail++
            }
        }
    } else {
        Write-Host "FAIL 缺少 worlds"
        $fail++
    }

    if ($fail -eq 0) {
        Write-Host ("PASS 资产目录校验通过：{0} 项素材，{1} 个世界，未发现未授权 approved 条目" -f $entries.Count, @($catalog.worlds).Count)
        exit 0
    }
    Write-Host ("FAIL 资产目录校验失败：{0} 处问题" -f $fail)
    exit 1
}

$filtered = @(Get-Entries)
if ($Status) {
    $filtered = @($filtered | Where-Object { [string]$_.status -eq $Status })
}
if ($Category) {
    $filtered = @($filtered | Where-Object { ([string]$_.category) -like "*$Category*" })
}
if ($Source) {
    $filtered = @($filtered | Where-Object { [string]$_.source_type -eq $Source })
}
if ($Query) {
    $filtered = @($filtered | Where-Object {
        $hay = @([string]$_.id, [string]$_.name, [string]$_.category, [string]$_.notes,
                 ([string]$_.tags -join ' '), ([string]$_.path)) -join ' '
        $hay -like "*$Query*"
    })
}

if ($Json) {
    $filtered | ConvertTo-Json -Depth 6
    exit 0
}

if ($filtered.Count -eq 0) {
    Write-Host "没有匹配的素材。"
    exit 0
}

$filtered |
    Select-Object @{n = '编号'; e = { $_.id } },
                  @{n = '名称'; e = { $_.name } },
                  @{n = '类目'; e = { $_.category } },
                  @{n = '来源'; e = { $_.source_type } },
                  @{n = '状态'; e = { $_.status } },
                  @{n = '商用'; e = { $_.commercial_use } },
                  @{n = '路径'; e = { $_.path } } |
    Format-Table -AutoSize
Write-Host ("共 {0} 项。资产目录：docs/ASSET_CATALOG.json" -f $filtered.Count)
