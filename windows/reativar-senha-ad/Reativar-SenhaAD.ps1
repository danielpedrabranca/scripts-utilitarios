<#
.SYNOPSIS
    Verifica se a senha de usuarios do AD esta expirada e permite reativar ou alterar.
.EXAMPLE
    .\Reativar-SenhaAD.ps1 -Usuario joao.silva
.EXAMPLE
    .\Reativar-SenhaAD.ps1 -Usuario joao.silva,maria.souza
.EXAMPLE
    .\Reativar-SenhaAD.ps1 -Arquivo .\usuarios.txt      # um login por linha
.EXAMPLE
    .\Reativar-SenhaAD.ps1                              # pergunta os logins
#>
[CmdletBinding()]
param(
    [string[]]$Usuario,
    [string]$Arquivo
)

try {
    Import-Module ActiveDirectory -ErrorAction Stop
} catch {
    Write-Error "Modulo ActiveDirectory nao encontrado. Instale o RSAT."
    exit 1
}

# Monta a lista de logins
$lista = @($Usuario)
if ($Arquivo) {
    try {
        $lista += Get-Content -Path $Arquivo -ErrorAction Stop
    } catch {
        Write-Error "Nao foi possivel ler o arquivo: $Arquivo"
        exit 1
    }
}
if (-not ($lista | Where-Object { $_ })) {
    $lista = @(Read-Host "Informe o(s) usuario(s), separados por virgula")
}
$lista = @($lista -split '[,;]' | ForEach-Object { $_.Trim() } | Where-Object { $_ } | Select-Object -Unique)

$propriedades = 'PasswordExpired', 'PasswordLastSet', 'PasswordNeverExpires',
                'CannotChangePassword', 'LockedOut', 'Enabled', 'AccountExpirationDate'
$resumo = @()

foreach ($login in $lista) {
    Write-Host "`n===== $login =====" -ForegroundColor Cyan
    $resultado = 'Nenhuma acao'

    try {
        $ad = Get-ADUser -Identity $login -Properties $propriedades -ErrorAction Stop

        Write-Host "Nome               : $($ad.Name)"
        Write-Host "Senha definida em  : $(if ($ad.PasswordLastSet) { $ad.PasswordLastSet } else { 'troca obrigatoria no proximo logon / nunca definida' })"
        Write-Host "Senha expirada     : $($ad.PasswordExpired)"

        # Outros motivos que impedem o logon
        if (-not $ad.Enabled) {
            Write-Warning "Conta DESABILITADA (o script nao habilita)."
        }
        if ($ad.AccountExpirationDate -and $ad.AccountExpirationDate -lt (Get-Date)) {
            Write-Warning "CONTA expirada em $($ad.AccountExpirationDate) (o script nao altera)."
        }
        if ($ad.LockedOut) {
            Write-Warning "Conta BLOQUEADA."
            if ((Read-Host "Desbloquear? (S/N)") -eq 'S') {
                Unlock-ADAccount -Identity $ad -ErrorAction Stop
                Write-Host "Conta desbloqueada." -ForegroundColor Green
                $resultado = 'Desbloqueada'
            }
        }

        if (-not $ad.PasswordExpired) {
            Write-Host "Senha OK, nada a fazer com ela." -ForegroundColor Green
        }
        else {
            do {
                $opcao = (Read-Host "[R] Reativar senha atual  [A] Alterar senha  [P] Pular").Trim().ToUpper()
            } until ($opcao -in 'R', 'A', 'P')

            switch ($opcao) {
                'R' {
                    Set-ADUser -Identity $ad -Replace @{pwdLastSet = 0} -ErrorAction Stop
                    Set-ADUser -Identity $ad -Replace @{pwdLastSet = -1} -ErrorAction Stop
                    Write-Host "Senha reativada." -ForegroundColor Green
                    $resultado = 'Senha reativada'
                }
                'A' {
                    $senha = Read-Host "Nova senha" -AsSecureString
                    $confirma = Read-Host "Confirme a senha" -AsSecureString
                    $texto1 = (New-Object System.Net.NetworkCredential('', $senha)).Password
                    $texto2 = (New-Object System.Net.NetworkCredential('', $confirma)).Password

                    if ($texto1 -cne $texto2) {
                        Write-Warning "As senhas nao conferem. Nada foi alterado."
                        $resultado = 'Falha: senhas diferentes'
                    }
                    else {
                        Set-ADAccountPassword -Identity $ad -Reset -NewPassword $senha -ErrorAction Stop
                        Write-Host "Senha alterada." -ForegroundColor Green
                        $resultado = 'Senha alterada'

                        if ($ad.CannotChangePassword) {
                            Write-Warning "Usuario nao pode trocar a propria senha; troca no logon nao exigida."
                        }
                        elseif ((Read-Host "Exigir troca no proximo logon? (S/N)") -eq 'S') {
                            Set-ADUser -Identity $ad -ChangePasswordAtLogon $true -ErrorAction Stop
                            $resultado = 'Senha alterada (troca no logon)'
                        }
                    }
                }
                'P' { $resultado = 'Pulado' }
            }
        }
    }
    catch {
        Write-Warning "Erro em '$login': $($_.Exception.Message)"
        $resultado = "Erro: $($_.Exception.Message)"
    }

    $resumo += [pscustomobject]@{ Usuario = $login; Resultado = $resultado }
}

Write-Host "`n===== RESUMO =====" -ForegroundColor Cyan
$resumo | Format-Table -AutoSize -Wrap
