[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$KnowledgeRoot,

    [Parameter(Mandatory = $true)]
    [string]$Query,

    [string]$Area = "",

    [ValidateRange(1, 500)]
    [int]$MaxResults = 40,

    [switch]$Regex,

    [switch]$IncludeExtractedText
)

$ErrorActionPreference = "Stop"

$resolvedRoot = (Resolve-Path -LiteralPath $KnowledgeRoot).Path
$helpRoot = Join-Path $resolvedRoot "01-plant-simulation-help"
if (-not (Test-Path -LiteralPath $helpRoot -PathType Container)) {
    if ((Split-Path -Leaf $resolvedRoot) -eq "01-plant-simulation-help") {
        $helpRoot = $resolvedRoot
    }
    else {
        throw "KnowledgeRoot must be the repository root or its 01-plant-simulation-help directory."
    }
}

$searchRoot = $helpRoot
if ($Area) {
    $candidate = Join-Path $helpRoot $Area
    $searchRoot = (Resolve-Path -LiteralPath $candidate).Path
    $rootPrefix = $helpRoot.TrimEnd('\') + '\'
    if ($searchRoot -ne $helpRoot -and -not $searchRoot.StartsWith($rootPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Area must stay inside 01-plant-simulation-help."
    }
}

$rg = Get-Command rg -ErrorAction SilentlyContinue
if (-not $rg) {
    throw "ripgrep (rg) is required for fast knowledge-base search."
}

$arguments = @("--line-number", "--no-heading", "--color", "never", "--ignore-case")
if (-not $Regex) {
    $arguments += "--fixed-strings"
}
$arguments += @("--glob", "*.md")
if ($IncludeExtractedText) {
    $arguments += @("--glob", "*.txtx")
}
$arguments += @("--", $Query, ".")

Push-Location -LiteralPath $searchRoot
try {
    $matches = @(& $rg.Source @arguments)
    $exitCode = $LASTEXITCODE
}
finally {
    Pop-Location
}

if ($exitCode -gt 1) {
    throw "rg failed with exit code $exitCode."
}

$selected = @($matches | Select-Object -First $MaxResults)
Write-Output "SOURCE: $resolvedRoot"
Write-Output "AREA: $($searchRoot.Substring($helpRoot.Length).TrimStart('\'))"
Write-Output "QUERY: $Query"
Write-Output "MATCHES: $($selected.Count)$(if ($matches.Count -gt $selected.Count) { ' (truncated)' } else { '' })"
$selected | ForEach-Object { Write-Output $_ }

if ($selected.Count -eq 0) {
    exit 1
}
