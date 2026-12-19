# Azure Translator F0 (gratuito) - como obter as credenciais

1. Entre em <https://portal.azure.com> com uma conta Microsoft. Conta nova: "Free account" (pede cartao so para verificar identidade; o tier F0 do Translator **nao cobra**).
2. Pesquise **Translator** (Azure AI services) -> **Create**.
3. Preencha: Subscription = *Free Trial* ou *Pay-As-You-Go*; Resource group = novo (ex.: `rg-aprovaura-i18n`); Region = `Brazil South` (ou `Global`); Name = `aprovaura-translator`; **Pricing tier = Free F0** (2 M de caracteres/mes).
4. *Review + create* -> *Create*. Abra o recurso -> **Keys and Endpoint**.
5. Copie **KEY 1** e **Location/Region** (o endpoint de texto e `https://api.cognitive.microsofttranslator.com`).
6. Guarde no cofre (a chave via stdin, nunca na linha de comando):

```powershell
$vault = "$env:USERPROFILE\.config\claude-secrets\vault.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -File $vault add --service azure-translator --project aprovaura --environment production --purpose key --stdin
powershell -NoProfile -ExecutionPolicy Bypass -File $vault add --service azure-translator --project aprovaura --environment production --purpose region --stdin
```

7. Execucao (injeta direto no processo, sem imprimir):

```powershell
$v = "$env:USERPROFILE\.config\claude-secrets\vault.ps1"
$env:AZURE_TRANSLATOR_KEY    = (powershell -NoProfile -File $v get --service azure-translator --project aprovaura --environment production --purpose key | Select-Object -Last 1).Trim()
$env:AZURE_TRANSLATOR_REGION = (powershell -NoProfile -File $v get --service azure-translator --project aprovaura --environment production --purpose region | Select-Object -Last 1).Trim()
python tool\translation_engine\run_te.py plan --provider azure
```

**Protecao contra cobranca:** o F0 bloqueia sozinho ao esgotar (HTTP 403, sem cobrar) e o engine para em 90% (1,8 M). **Nao troque para S1**: quem cobra e o tier pago. Se um dia criar o recurso em S1, o engine continua limitado, mas a Azure passaria a cobrar acima de 2 M.
