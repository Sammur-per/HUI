param(
    [ValidateSet('Check','Run','Capture','Verify')]
    [string]$Action = 'Run'
)
. (Join-Path $PSScriptRoot 'common.ps1')
$config = Read-LocalConfig
switch ($Action) {
    'Check' { & (Join-Path $PSScriptRoot 'check.ps1'); exit $LASTEXITCODE }
    'Run' {
        & $config.Godot --path $ProjectRoot --scene res://scenes/agent_smoke.tscn --log-file (Join-Path $BuildRoot 'agent-run.log')
        exit $LASTEXITCODE
    }
    'Capture' {
        $result = Invoke-CheckedProcess $config.Godot @('--path',$ProjectRoot,'--fixed-fps','60','--script','res://tools/verify_agent_smoke.gd','--','--capture') 'Agent rendered behavior test' 40 -GodotOutput
        if ($result -notmatch 'HUI_AGENT_SMOKE PASS') { throw 'Behavior test did not complete' }
        Write-Host $result
        Write-Host (Join-Path $BuildRoot 'agent-smoke.png')
    }
    'Verify' {
        $result = Invoke-CheckedProcess $config.Godot @('--headless','--path',$ProjectRoot,'--fixed-fps','60','--script','res://tools/verify_agent_smoke.gd') 'Agent behavior test' 30 -GodotOutput
        if ($result -notmatch 'HUI_AGENT_SMOKE PASS') { throw 'Behavior test did not complete' }
        Write-Host $result
    }
}
