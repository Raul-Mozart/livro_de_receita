# Chave de upload da Play (Livro de Receitas)

Mesmo padrão do Controle de Finanças (T-382, revisado pelo revisor-seguranca: SEC-T382-01/02).
O release usa a chave de upload quando ela existe e, sem ela, a de debug (só para testar no aparelho).
O pacote da Play (`flutter build appbundle`) não sai sem a chave: o build para com erro.
A chave e as senhas ficam **fora** do repositório e da pasta do projeto (o espelho do OneDrive copia a pasta).
Configuração em `android/app/build.gradle.kts` (`uploadKey`).

## Antes de tudo: o app que já está no seu celular

O app instalado hoje no celular foi assinado com a chave de debug deste PC. A versão da Play vem com outra assinatura,
então o Android **não atualiza** um sobre o outro: é preciso desinstalar o antigo, e desinstalar apaga as fotos das
receitas, que só existem no aparelho. Copie as fotos antes (roteiro do dono, junto com o T-411).

## Criar (uma vez, pelo dono)

No PowerShell:

```powershell
New-Item -ItemType Directory -Force "$HOME\.keys\livro_de_receitas"
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkeypair -v `
  -keystore "$HOME\.keys\livro_de_receitas\upload.jks" `
  -storetype PKCS12 -keyalg RSA -keysize 4096 -validity 10000 -alias upload
```

O `keytool` pede uma senha (use uma forte, do gerenciador de senhas) e nome/organização (pode ser "Mozart Labs").
Com PKCS12, a senha da chave é a mesma do arquivo. Use uma chave por app (não reaproveite a do Finanças).

Depois crie `$HOME\.keys\livro_de_receitas\key.properties` com:

```
storeFile=C:/Users/<seu usuário>/.keys/livro_de_receitas/upload.jks
storePassword=<a senha>
keyAlias=upload
keyPassword=<a mesma senha>
```

Só o seu usuário lê a pasta:

```powershell
icacls "$HOME\.keys" /inheritance:r /grant:r "${env:USERNAME}:(OI)(CI)F"
```

Confira que `$HOME\.keys` não está em nenhuma pasta sincronizada (OneDrive, Drive).

Outro lugar: aponte a variável de ambiente `LIVRO_KEY_PROPERTIES` para o `key.properties`.

## Guardar

- Copie `upload.jks` e a senha para um lugar seguro fora do computador (gerenciador de senhas ou pendrive).
  Perder a chave de upload tem conserto pela Play (pedido de troca), mas demora dias.
- Na Play, ative a **Assinatura de apps do Google Play**: o Google guarda a chave do app; a sua é só a de upload.
- Nunca enviar o `.jks` ou o `key.properties` para o git, nuvem pública ou conversa.

## Conferir

`flutter build appbundle --release` sem o aviso "Sem chave de upload" no log, e
`keytool -printcert -jarfile build/app/outputs/bundle/release/app-release.aab` mostra o certificado `upload`.

## Depois da 1ª subida na Play

As impressões digitais SHA-1 e SHA-256 da chave de upload e da chave de assinatura do Google (Play Console > Testar e
lançar > Integridade do app) entram no app Android do Firebase (Configurações do projeto) e na restrição da chave de
API no Google Cloud (T-198). O login por e-mail e senha não depende delas, mas a restrição por app Android depende.
