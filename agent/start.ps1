# Start the modeling agent in the existing Codex CLI environment.
[CmdletBinding(DefaultParameterSetName = 'Text')]
param(
    [Parameter(Mandatory, Position = 0, ParameterSetName = 'Text')]
    [string]$Task,
    [Parameter(Mandatory, ParameterSetName = 'File')]
    [string]$TaskFile
)

$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
if ($PSCmdlet.ParameterSetName -eq 'File') {
    $Task = Get-Content -LiteralPath $TaskFile -Raw -Encoding UTF8
}
if ([string]::IsNullOrWhiteSpace($Task)) { throw 'Provide a non-empty task.' }
$codex = Get-Command codex -CommandType Application | Select-Object -First 1
$instructions = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'plant-modeling.md') -Raw -Encoding UTF8
$OutputEncoding = [Text.UTF8Encoding]::new($false)
"$instructions`n`n<user_task>`n$Task`n</user_task>" |
    & $codex.Source exec --cd $repo --sandbox workspace-write -
exit $LASTEXITCODE
