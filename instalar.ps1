# RAG Manuais Agro - instalar e verificar (Windows)
# Abra com dois cliques em "Instalar e verificar.bat".
# Mostra uma janela com o que esta pronto e o que falta; cada item que falta tem um botao que resolve.
# Autor: Carlos Milon Silva - github.com/CarlosMilonSilva

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()
Set-Location $PSScriptRoot

# ---------- utilidades ----------
function Update-Path {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
                [Environment]::GetEnvironmentVariable('Path', 'User')
}

function Invoke-Console([string]$titulo, [string]$comando) {
    # Roda o comando numa janela de console visível (mostra o progresso) e espera terminar
    # sem travar a janela principal.
    $linha = "/c title $titulo & $comando & echo. & echo Concluido. Esta janela fecha em 5 segundos. & timeout /t 5 >nul"
    $p = Start-Process -FilePath 'cmd.exe' -ArgumentList $linha -WorkingDirectory $PSScriptRoot -PassThru
    while (-not $p.HasExited) { [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 200 }
    Update-Path
}

function Get-ExitCode([string]$arquivo, [string]$argumentos) {
    try {
        $p = Start-Process -FilePath $arquivo -ArgumentList $argumentos -NoNewWindow -Wait -PassThru `
             -RedirectStandardOutput "$env:TEMP\rag_saida.txt" -RedirectStandardError "$env:TEMP\rag_erro.txt"
        return $p.ExitCode
    } catch { return -1 }
}

function Get-Ollama {
    $c = Get-Command ollama -ErrorAction SilentlyContinue
    if ($c) { return $c.Source }
    $p = "$env:LOCALAPPDATA\Programs\Ollama\ollama.exe"
    if (Test-Path $p) { return $p }
    return $null
}

function Get-ModelosOllama {
    try {
        $r = Invoke-RestMethod -Uri 'http://localhost:11434/api/tags' -TimeoutSec 3
        return @($r.models | ForEach-Object { ($_.name -split ':')[0] })
    } catch { return $null }
}

function Start-Ollama {
    $app = "$env:LOCALAPPDATA\Programs\Ollama\ollama app.exe"
    if (Test-Path $app) { Start-Process $app }
    else { $o = Get-Ollama; if ($o) { Start-Process $o -ArgumentList 'serve' -WindowStyle Hidden } }
    for ($i = 0; $i -lt 20; $i++) {
        if ($null -ne (Get-ModelosOllama)) { return }
        [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Seconds 1
    }
}

$aceitar = '--accept-package-agreements --accept-source-agreements'

# ---------- itens verificados ----------
# Depende = índice do item que precisa estar OK antes deste.
$script:itens = @(
    @{ Nome = 'Instalador de aplicativos (winget)'; Botao = 'Abrir Microsoft Store'; Depende = $null
       Teste = { [bool](Get-Command winget -ErrorAction SilentlyContinue) }
       Acao  = { Start-Process 'ms-windows-store://pdp/?productid=9NBLGGH4NNS1' } },

    @{ Nome = 'Python 3.9 ou mais novo'; Botao = 'Instalar Python'; Depende = 0
       Teste = { (Get-Command py -ErrorAction SilentlyContinue) -and
                 ((Get-ExitCode 'py' '-3 -c "import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)"') -eq 0) }
       Acao  = { Invoke-Console 'Instalando Python' "winget install -e --id Python.Python.3.12 $aceitar" } },

    @{ Nome = 'Pacotes Python (numpy, pypdf, requests)'; Botao = 'Instalar pacotes'; Depende = 1
       Teste = { (Get-ExitCode 'py' '-3 -c "import numpy, pypdf, requests, tkinter"') -eq 0 }
       Acao  = { Invoke-Console 'Instalando pacotes' 'py -3 -m pip install -r requirements.txt' } },

    @{ Nome = 'Ollama instalado'; Botao = 'Instalar Ollama'; Depende = 0
       Teste = { [bool](Get-Ollama) }
       Acao  = { Invoke-Console 'Instalando Ollama' "winget install -e --id Ollama.Ollama $aceitar" } },

    @{ Nome = 'Ollama aberto'; Botao = 'Abrir Ollama'; Depende = 3
       Teste = { $null -ne (Get-ModelosOllama) }
       Acao  = { Start-Ollama } },

    @{ Nome = 'Modelo nomic-embed-text (busca)'; Botao = 'Baixar modelo'; Depende = 4
       Teste = { (Get-ModelosOllama) -contains 'nomic-embed-text' }
       Acao  = { Invoke-Console 'Baixando nomic-embed-text' ('"' + (Get-Ollama) + '" pull nomic-embed-text') } },

    @{ Nome = 'Modelo llama3.2 (respostas, cerca de 2 GB)'; Botao = 'Baixar modelo'; Depende = 4
       Teste = { (Get-ModelosOllama) -contains 'llama3.2' }
       Acao  = { Invoke-Console 'Baixando llama3.2' ('"' + (Get-Ollama) + '" pull llama3.2') } }
)

# ---------- janela ----------
$form = New-Object Windows.Forms.Form
$form.Text = 'RAG Manuais Agro - instalar e verificar'
$form.ClientSize = New-Object Drawing.Size(620, (130 + 42 * $script:itens.Count))
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.Font = New-Object Drawing.Font('Segoe UI', 10)

$titulo = New-Object Windows.Forms.Label
$titulo.Text = 'Clique nos botões de cima para baixo até tudo ficar verde.'
$titulo.Location = New-Object Drawing.Point(20, 15)
$titulo.Size = New-Object Drawing.Size(580, 25)
$form.Controls.Add($titulo)

$script:linhas = @()
for ($i = 0; $i -lt $script:itens.Count; $i++) {
    $y = 50 + 42 * $i
    $sinal = New-Object Windows.Forms.Label
    $sinal.Location = New-Object Drawing.Point(20, ($y + 4)); $sinal.Size = New-Object Drawing.Size(30, 25)
    $sinal.Font = New-Object Drawing.Font('Segoe UI Symbol', 12, [Drawing.FontStyle]::Bold)
    $nome = New-Object Windows.Forms.Label
    $nome.Text = $script:itens[$i].Nome
    $nome.Location = New-Object Drawing.Point(55, ($y + 6)); $nome.Size = New-Object Drawing.Size(360, 25)
    $botao = New-Object Windows.Forms.Button
    $botao.Text = $script:itens[$i].Botao; $botao.Tag = $i
    $botao.Location = New-Object Drawing.Point(425, $y); $botao.Size = New-Object Drawing.Size(175, 32)
    $botao.Add_Click({
        param($s, $e)
        $form.UseWaitCursor = $true; $form.Enabled = $false
        try { & $script:itens[$s.Tag].Acao } catch { [Windows.Forms.MessageBox]::Show("Erro: $_") | Out-Null }
        $form.Enabled = $true; $form.UseWaitCursor = $false
        Atualizar
    })
    $form.Controls.AddRange(@($sinal, $nome, $botao))
    $script:linhas += , @($sinal, $botao)
}

$yBase = 60 + 42 * $script:itens.Count
$verificar = New-Object Windows.Forms.Button
$verificar.Text = 'Verificar de novo'; $verificar.Location = New-Object Drawing.Point(20, $yBase)
$verificar.Size = New-Object Drawing.Size(170, 36); $verificar.Add_Click({ Atualizar })
$abrir = New-Object Windows.Forms.Button
$abrir.Text = 'Abrir o programa'; $abrir.Location = New-Object Drawing.Point(225, $yBase)
$abrir.Size = New-Object Drawing.Size(170, 36)
$abrir.Add_Click({
    Start-Process 'pyw' -ArgumentList ('"' + (Join-Path $PSScriptRoot 'rag_gui.py') + '"') -WorkingDirectory $PSScriptRoot
    $form.Close()
})
$fechar = New-Object Windows.Forms.Button
$fechar.Text = 'Fechar'; $fechar.Location = New-Object Drawing.Point(430, $yBase)
$fechar.Size = New-Object Drawing.Size(170, 36); $fechar.Add_Click({ $form.Close() })
$form.Controls.AddRange(@($verificar, $abrir, $fechar))

function Atualizar {
    $form.UseWaitCursor = $true
    [System.Windows.Forms.Application]::DoEvents()
    $ok = @()
    for ($i = 0; $i -lt $script:itens.Count; $i++) {
        $item = $script:itens[$i]; $sinal = $script:linhas[$i][0]; $botao = $script:linhas[$i][1]
        $dep = $item.Depende
        if ($null -ne $dep -and -not $ok[$dep]) {
            $ok += $false
            $sinal.Text = [char]0x2014; $sinal.ForeColor = [Drawing.Color]::Gray
            $botao.Enabled = $false
            continue
        }
        $passou = [bool](& $item.Teste)
        $ok += $passou
        if ($passou) { $sinal.Text = [char]0x2714; $sinal.ForeColor = [Drawing.Color]::FromArgb(27, 127, 59) }
        else         { $sinal.Text = [char]0x2718; $sinal.ForeColor = [Drawing.Color]::FromArgb(179, 38, 30) }
        $botao.Enabled = -not $passou
        [System.Windows.Forms.Application]::DoEvents()
    }
    $abrir.Enabled = -not ($ok -contains $false)
    $form.UseWaitCursor = $false
}

$form.Add_Shown({ Atualizar })
[void]$form.ShowDialog()
