param(
    [string]$Arg = ''
)

try {
    $versionName = $null

    # 若工作流传入了合法的 tag（如 v2.2.3 或 2.2.3），优先使用其作为主版本号
    $tagVersion = $null
    if (-not [string]::IsNullOrWhiteSpace($env:BUILD_TAG)) {
        $cleanedTag = $env:BUILD_TAG.Trim() -replace '^[vV]', ''
        if ($cleanedTag -match '^(\d+(?:\.\d+)+)') {
            $tagVersion = $matches[1]
        }
    }

    $versionCode = [int](git rev-list --count HEAD).Trim()

    $commitHash = (git rev-parse HEAD).Trim()

    $updatedContent = foreach ($line in (Get-Content -Path 'pubspec.yaml' -Encoding UTF8)) {
        if ($line -match '^\s*version:\s*([\d\.]+)') {
            $versionName = if ($null -ne $tagVersion) { $tagVersion } else { $matches[1] }
            if ($Arg -eq 'android') {
                $versionName += '-' + $commitHash.Substring(0, 9)
            }
            "version: $versionName+$versionCode"
        }
        else {
            $line
        }
    }

    if ($null -eq $versionName) {
        throw 'version not found'
    }

    $updatedContent | Set-Content -Path 'pubspec.yaml' -Encoding UTF8

    $buildTime = [int]([DateTimeOffset]::Now.ToUnixTimeSeconds())

    $data = @{
        'pili.name' = $versionName
        'pili.code' = $versionCode
        'pili.hash' = $commitHash
        'pili.time' = $buildTime
    }

    $data | ConvertTo-Json -Compress | Out-File 'pili_release.json' -Encoding UTF8

    Add-Content -Path $env:GITHUB_ENV -Value "version=$versionName+$versionCode"
}
catch {
    Write-Error "Prebuild Error: $($_.Exception.Message)"
    exit 1
}