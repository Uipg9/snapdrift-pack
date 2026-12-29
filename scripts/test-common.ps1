<#
.SYNOPSIS
  Pester-free checks for common.ps1 helpers that touch nothing outside %TEMP%. Exits 1 on failure.
#>
$McVersion = "26.4.1"; $LoaderVersion = "0.20.1"; $Minecraft = $env:TEMP; $Root = $env:TEMP
. (Join-Path $PSScriptRoot "common.ps1")
$failures = 0
function Assert-True([bool]$ok, [string]$what) {
	if ($ok) { "ok   $what" } else { "FAIL $what"; $script:failures++ }
}

$overrides = @{ renderDistance = "20"; simulationDistance = "6" }
$cases = [ordered]@{
	"empty base"      = @()
	"null base"       = $null
	"one-line base"   = @("renderDistance:12")
	"multi-line base" = @("version:4000", "renderDistance:12", "key_key.jump:key.keyboard.space")
}
foreach ($name in $cases.Keys) {
	$file = Join-Path $env:TEMP "snapdrift-test-options-$PID.txt"
	try {
		Write-Options $file $cases[$name] $overrides
		$lines = @(Get-Content $file)
		foreach ($k in $overrides.Keys) {
			$hits = @($lines | Where-Object { $_ -like "${k}:*" })
			Assert-True ($hits.Count -eq 1 -and $hits[0] -eq "${k}:$($overrides[$k])") "$name : exactly one '${k}:$($overrides[$k])' line"
		}
		$kept = @($cases[$name] | Where-Object { $_ -and -not $overrides.ContainsKey($_.Split(":", 2)[0]) })
		Assert-True ($lines.Count -eq $kept.Count + $overrides.Count) "$name : $($kept.Count + $overrides.Count) lines"
		foreach ($l in $kept) { Assert-True ($lines -contains $l) "$name : keeps '$l'" }
	} finally {
		Remove-Item -ErrorAction SilentlyContinue $file
	}
}

$jar = Get-SnapdriftJar
$props = Get-Content (Join-Path $PSScriptRoot "..\..\snapdrift\gradle.properties") | Where-Object { $_ -match '^\s*version\s*=' }
Assert-True ($jar -like "*snapdrift-$($props.Split('=', 2)[1].Trim()).jar") "Get-SnapdriftJar reads the version ($jar)"

$pinned = Get-PinnedMods
if ($pinned) {
	Assert-True (@($pinned | Where-Object { -not ($_.Url -and $_.FileName -and $_.Sha1) }).Count -eq 0) "pinned mods have url, file name and sha1 ($($pinned.Count))"
}

if ($failures) { "$failures check(s) failed"; exit 1 }
"all checks passed"
