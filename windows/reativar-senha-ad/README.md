# Reativar-SenhaAD

Script PowerShell que verifica se a senha de usuários do Active Directory está expirada e permite **reativar a senha atual** ou **definir uma nova**.

## Funcionalidades

- Processa um usuário, uma lista ou um arquivo de texto
- Mostra a data da última definição de senha e se ela está expirada
- Para senhas expiradas, pergunta: reativar, alterar ou pular
- Oferece desbloquear contas bloqueadas
- Avisa sobre contas desabilitadas ou expiradas (sem alterá-las)
- Exibe um resumo ao final

## Requisitos

- Windows com PowerShell 5.1 ou superior
- Módulo `ActiveDirectory` (RSAT)
- Conta com permissão para redefinir senhas, alterar `pwdLastSet` e desbloquear contas

Para instalar o RSAT no Windows 10/11 (como administrador):

```powershell
Add-WindowsCapability -Online -Name Rsat.ActiveDirectory.DS-LDS.Tools~~~~0.0.1.0
```

## Uso

```powershell
.\Reativar-SenhaAD.ps1 -Usuario joao.silva
.\Reativar-SenhaAD.ps1 -Usuario joao.silva,maria.souza
.\Reativar-SenhaAD.ps1 -Arquivo .\usuarios.txt
.\Reativar-SenhaAD.ps1
```

O arquivo deve ter um login (`sAMAccountName`) por linha. Veja `usuarios.exemplo.txt`.

## Como funciona a reativação

O script grava `pwdLastSet = 0` e em seguida `pwdLastSet = -1`. O AD passa a considerar que a senha foi definida agora, e a contagem de validade reinicia.

## Avisos de segurança

- Reativar mantém a mesma senha e contorna a política de expiração. Use como medida temporária e de acordo com a política da sua empresa.
- Se houver suspeita de vazamento, altere a senha em vez de reativar.
- Não publique arquivos com logins reais. O `.gitignore` já ignora `usuarios.txt`.
- Teste com um usuário de teste antes de usar em produção.

## Licença

Distribuído sob a licença [MIT](../../LICENSE), a mesma do repositório.
