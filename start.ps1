$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$interpreter = Join-Path $PSScriptRoot '.runtime/tools/python.exe'
if (-not (Test-Path -LiteralPath $interpreter)) {
    $archive = Join-Path ([IO.Path]::GetTempPath()) ('cybersentinel-' + [guid]::NewGuid() + '.zip')
    try {
        Invoke-WebRequest -UseBasicParsing -Uri 'https://api.nuget.org/v3-flatcontainer/python/3.12.10/python.3.12.10.nupkg' -OutFile $archive
        if ((Get-FileHash -LiteralPath $archive).Hash -ne '0EB85C2DFCCCCF1B17352DE4C397F69194035B7D37149EACC16F1147D93DE3B8') { throw 'Python package checksum mismatch' }
        Expand-Archive -LiteralPath $archive -DestinationPath '.runtime' -Force
    } finally {
        if (Test-Path -LiteralPath $archive) { Remove-Item -LiteralPath $archive }
    }
}
$requirementsHash = (Get-FileHash -LiteralPath requirements.txt).Hash
$marker = '.runtime/dependencies.txt'
if (!(Test-Path $marker) -or (Get-Content $marker -Raw).Trim() -ne $requirementsHash) {
    & $interpreter -m pip install --disable-pip-version-check -r requirements.txt
    if ($LASTEXITCODE -ne 0) { throw 'Dependency installation failed. Run again to retry.' }
    Set-Content $marker $requirementsHash
}
if (!(Test-Path '.runtime/llm/qwen.gguf') -or !(Test-Path '.runtime/llm/llama-cli.exe')) {
    & $interpreter setup_llm.py
    if ($LASTEXITCODE -ne 0) { Write-Warning 'AI download incomplete. The offline dashboard is available.' }
}
& $interpreter -m streamlit run app.py --server.address 127.0.0.1 --browser.gatherUsageStats false
exit $LASTEXITCODE
