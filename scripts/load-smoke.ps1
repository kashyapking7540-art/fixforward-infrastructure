param(
    [string]$BaseUrl = "http://127.0.0.1:8086",
    [int]$Requests = 100,
    [int]$Concurrency = 10
)

$ErrorActionPreference = "Stop"
if ($Requests -lt 1 -or $Concurrency -lt 1) {
    throw "Requests and Concurrency must be positive integers."
}

$results = 1..$Requests | ForEach-Object -Parallel {
    $target = $using:BaseUrl + "/api/v1/identity/health"
    $timer = [System.Diagnostics.Stopwatch]::StartNew()
    try {
        $response = Invoke-WebRequest -Uri $target -UseBasicParsing -TimeoutSec 10 -SkipHttpErrorCheck
        [PSCustomObject]@{
            success = $response.StatusCode -ge 200 -and $response.StatusCode -lt 400
            durationMs = $timer.Elapsed.TotalMilliseconds
        }
    } catch {
        [PSCustomObject]@{
            success = $false
            durationMs = $timer.Elapsed.TotalMilliseconds
        }
    }
} -ThrottleLimit $Concurrency

$failures = @($results | Where-Object { -not $_.success }).Count
$sorted = @($results.durationMs | Sort-Object)
$p95Index = [Math]::Ceiling($sorted.Count * 0.95) - 1
$p95Index = [Math]::Max(0, [Math]::Min($sorted.Count - 1, $p95Index))
$average = ($sorted | Measure-Object -Average).Average
$p95 = $sorted[$p95Index]

[PSCustomObject]@{
    requests = $Requests
    concurrency = $Concurrency
    failures = $failures
    failureRate = if ($Requests -gt 0) { $failures / $Requests } else { 1 }
    averageMs = [Math]::Round($average, 2)
    p95Ms = [Math]::Round($p95, 2)
    throughputPerSecond = [Math]::Round($Requests / (($sorted | Measure-Object -Sum).Sum / 1000), 2)
} | ConvertTo-Json

if ($failures -gt 0) {
    exit 1
}
