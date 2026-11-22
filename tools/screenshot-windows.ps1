. (Join-Path $PSScriptRoot 'common.ps1')
try {
    $config = Read-LocalConfig
    $target = Join-Path $ProjectRoot ('docs/screenshots/windows-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.png')
    New-Item -ItemType Directory -Force (Split-Path $target) | Out-Null
    $capture = Join-Path $BuildRoot 'capture.gd'
    $outputPath = $target.Replace('\','/').Replace('"','\"')
    @'
extends SceneTree

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	if change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene")) != OK:
		push_error("Cannot load main scene")
		quit(1)
		return
	await scene_changed
	await create_timer(3.0).timeout
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if frame.is_empty():
		push_error("Empty screenshot")
		quit(2)
		return
	quit(0 if frame.save_png("__OUTPUT__") == OK else 3)
'@ | ForEach-Object { $_.Replace('__OUTPUT__', $outputPath) } | Set-Content -Encoding UTF8 $capture
    $null = Invoke-CheckedProcess $config.Godot @('--path',$ProjectRoot,'--script',$capture) 'Windows 运行截图' 30 -GodotOutput
    if (-not (Test-Path $target)) { throw '截图未生成，请检查显卡驱动和图形运行环境。' }
    Write-Host "PASS Windows 实际渲染截图：$target"
    exit 0
} catch {
    Write-Host "FAIL Windows 截图：$_"
    exit 1
}
