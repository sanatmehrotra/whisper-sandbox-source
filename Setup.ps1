$ErrorActionPreference = 'Stop'
$runtime = Join-Path $PSScriptRoot '.runtime'
New-Item -ItemType Directory -Force -Path $runtime | Out-Null

function Save-Download($Url, $Path, $Sha256) {
    if ((Test-Path -LiteralPath $Path) -and
        (!$Sha256 -or (Get-FileHash -LiteralPath $Path).Hash -eq $Sha256)) {
        return
    }

    $partial = "$Path.part"
    try {
        curl.exe -fLsS --retry 2 --connect-timeout 15 --max-time 180 $Url -o $partial
        if ($LASTEXITCODE -ne 0) { throw "Could not download $(Split-Path $Path -Leaf)." }
        if ($Sha256 -and (Get-FileHash -LiteralPath $partial).Hash -ne $Sha256) {
            throw "Checksum mismatch for $(Split-Path $Path -Leaf)."
        }
        Move-Item -LiteralPath $partial -Destination $Path -Force
    }
    finally {
        if (Test-Path -LiteralPath $partial) { Remove-Item -LiteralPath $partial }
    }
}

$binary = Join-Path $runtime 'whisper\Release\whisper-server.exe'
if (!(Test-Path -LiteralPath $binary)) {
    $archive = Join-Path $runtime 'whisper-bin-x64.zip'
    Save-Download 'https://github.com/ggml-org/whisper.cpp/releases/download/b5907/whisper-bin-x64.zip' $archive 'ecca07b277d943e9b9f4712856a144b857271a6b333104e511e1988e80db582b'
    Expand-Archive -LiteralPath $archive -DestinationPath (Join-Path $runtime 'whisper') -Force
    Remove-Item -LiteralPath $archive
    if (!(Test-Path -LiteralPath $binary)) { throw 'The archive did not contain whisper-server.exe.' }
}

Save-Download 'https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-tiny.bin' (Join-Path $runtime 'ggml-tiny.bin') 'be07e048e1e599ad46341c8d2a135645097a538221678b7acdd1b1919c6e1b21'
Save-Download 'https://raw.githubusercontent.com/ggml-org/whisper.cpp/b5907/samples/jfk.wav' (Join-Path $runtime 'jfk.wav') ''
Write-Host 'Whisper is installed. Double-click Start sandbox.cmd.'

Copy-Item -LiteralPath (Join-Path $PSScriptRoot "samples/hinglish.wav") -Destination (Join-Path $runtime "hinglish.wav") -Force
