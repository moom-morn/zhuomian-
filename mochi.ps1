function Send-MochiEvent {
    param([ValidateSet('building','success','failure','commit','codex')] [string]$Name)
    try {
        $signal = [System.Threading.EventWaitHandle]::OpenExisting("Local\MochiCat.$Name")
        try { [void]$signal.Set() } finally { $signal.Dispose() }
    } catch [System.Threading.WaitHandleCannotBeOpenedException] { }
}

function Invoke-MochiBuild {
    $program, $arguments = $args
    if (-not $program) { throw 'Usage: Invoke-MochiBuild npm run build' }
    Send-MochiEvent building
    $result = 'failure'
    try {
        & $program @arguments
        if ($? -and $LASTEXITCODE -eq 0) { $result = 'success' }
    } finally { Send-MochiEvent $result }
}

function Invoke-MochiCommit {
    $before = git rev-parse --verify --quiet HEAD
    git commit @args
    if ($LASTEXITCODE -eq 0 -and (git rev-parse HEAD) -ne $before) {
        Send-MochiEvent commit
    }
}
