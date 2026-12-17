param(
    [ValidateSet('dev', 'prod')]
    [string]$Stage = "dev"
)

$NomeServizio = 'sicalior-controlpanel-frontend'

# ==========================================================================
# BLOCCO COMUNE - sessione AWS (identico in tutti i deploy.ps1 di sicalior)
# --------------------------------------------------------------------------
# Dal 05/12/2026 sul PC non ci sono chiavi fisse: si usa la sessione
# "aws login" del profilo paolo (con MFA). Il blocco:
#   1. controlla la sessione di paolo e, se manca o e' scaduta, lancia
#      "aws login" (si apre il browser per l'MFA);
#   2. controlla che l'account sia quello di sicalior;
#   3. in prod chiede di scrivere "prod" per confermare;
#   4. definisce Invoke-Serverless: esporta credenziali temporanee fresche
#      (durano circa 15 minuti) solo per la durata di ogni comando
#      serverless, perche' l'SDK JS v2 di serverless non legge le sessioni
#      di "aws login".
# Le chiamate "aws" del resto dello script usano il profilo paolo tramite
# AWS_PROFILE (l'aws-cli rinnova da solo la sessione). Alla fine
# Restore-AmbienteAws rimette le variabili d'ambiente com'erano.
# ==========================================================================

$AwsProfilo = 'paolo'
$AwsAccount = '710960565234'

$VariabiliAws = @('AWS_PROFILE', 'AWS_ACCESS_KEY_ID', 'AWS_SECRET_ACCESS_KEY', 'AWS_SESSION_TOKEN', 'AWS_CREDENTIAL_EXPIRATION')
$AmbienteAwsIniziale = @{}
foreach ($v in $VariabiliAws) { $AmbienteAwsIniziale[$v] = [Environment]::GetEnvironmentVariable($v, 'Process') }

function Restore-AmbienteAws {
    foreach ($v in $VariabiliAws) { [Environment]::SetEnvironmentVariable($v, $AmbienteAwsIniziale[$v], 'Process') }
}

function Remove-CredenzialiAws {
    foreach ($v in 'AWS_ACCESS_KEY_ID', 'AWS_SECRET_ACCESS_KEY', 'AWS_SESSION_TOKEN', 'AWS_CREDENTIAL_EXPIRATION') {
        [Environment]::SetEnvironmentVariable($v, $null, 'Process')
    }
}

function Get-IdentitaAws {
    $json = aws sts get-caller-identity --profile $AwsProfilo --output json 2>$null
    if ($LASTEXITCODE -ne 0 -or -not $json) { return $null }
    return (($json -join "`n") | ConvertFrom-Json)
}

function Initialize-SessioneAws {
    Remove-CredenzialiAws
    $env:AWS_PROFILE = $AwsProfilo

    $identita = Get-IdentitaAws
    if (-not $identita) {
        Write-Host "Sessione di $AwsProfilo assente o scaduta: avvio aws login (serve l'MFA)..." -ForegroundColor Yellow
        aws login --profile $AwsProfilo | Out-Host
        $identita = Get-IdentitaAws
    }
    if (-not $identita) {
        Write-Error "Nessuna sessione valida per il profilo $AwsProfilo. Riprova con: aws login --profile $AwsProfilo"
        return $false
    }
    if ($identita.Account -ne $AwsAccount) {
        Write-Error "Account sbagliato: $($identita.Account) invece di $AwsAccount ($($identita.Arn))"
        return $false
    }
    Write-Host "Credenziali: $($identita.Arn)" -ForegroundColor Green

    $branch = git rev-parse --abbrev-ref HEAD 2>$null
    $commit = git rev-parse --short HEAD 2>$null
    Write-Host "Servizio: $NomeServizio - stage: $Stage - git: $branch $commit" -ForegroundColor Cyan
    if (git status --porcelain 2>$null) {
        Write-Warning "Ci sono modifiche non committate: verranno deployate anche quelle."
    }

    if ($Stage -eq 'prod') {
        $risposta = Read-Host "Deploy di $NomeServizio in PRODUZIONE. Scrivi prod per confermare"
        if ($risposta -ne 'prod') {
            Write-Host "Deploy annullato." -ForegroundColor Yellow
            return $false
        }
    }
    return $true
}

function Invoke-Serverless {
    $json = aws configure export-credentials --profile $AwsProfilo --format process
    if ($LASTEXITCODE -ne 0 -or -not $json) {
        throw "Export delle credenziali di $AwsProfilo non riuscito: rifai aws login --profile $AwsProfilo"
    }
    $cred = ($json -join "`n") | ConvertFrom-Json
    try {
        [Environment]::SetEnvironmentVariable('AWS_PROFILE', $null, 'Process')
        $env:AWS_ACCESS_KEY_ID = $cred.AccessKeyId
        $env:AWS_SECRET_ACCESS_KEY = $cred.SecretAccessKey
        $env:AWS_SESSION_TOKEN = $cred.SessionToken
        $env:AWS_CREDENTIAL_EXPIRATION = $cred.Expiration
        # npx.cmd e non npx: npx.ps1 rilegge il testo della riga chiamante e
        # perderebbe @args (serverless partirebbe senza comando ne' --stage)
        & npx.cmd serverless @args
    }
    finally {
        Remove-CredenzialiAws
        $env:AWS_PROFILE = $AwsProfilo
    }
}
# ===================== FINE BLOCCO COMUNE =================================

try {
    if (-not (Initialize-SessioneAws)) { exit 1 }

    Write-Host "Deploy stage: $Stage" -ForegroundColor Cyan

    $FrontendStackName = "sicalior-controlpanel-frontend-$Stage"
    $BackendStackName  = "sicalior-backend-$Stage"
    $IdentityStackName = "sicalior-identity-$Stage"

    # Dominio API dedicato al control panel (solo prod). In dev si usa l'endpoint
    # grezzo del backend.
    $ControlPanelApiUrl = "https://api.controlpanel.sicaliorazio.com"

    # ==========================================
    # 1. Deploy infrastruttura Frontend
    # ==========================================

    Write-Host "Deploying Serverless infrastructure..." -ForegroundColor Yellow
    Invoke-Serverless deploy --stage $Stage

    if ($LASTEXITCODE -ne 0) {
        Write-Error "Serverless deploy failed"
        exit 1
    }

    # ==========================================
    # 2. Recupero output Backend + Identity
    # ==========================================

    Write-Host "Fetching backend/identity outputs..." -ForegroundColor Yellow

    $BackendUrl = aws cloudformation describe-stacks `
        --stack-name $BackendStackName `
        --query "Stacks[0].Outputs[?OutputKey=='BackendHttpApiUrl'].OutputValue" `
        --output text

    $UserPoolId = aws cloudformation describe-stacks `
        --stack-name $IdentityStackName `
        --query "Stacks[0].Outputs[?OutputKey=='CognitoUserPoolId'].OutputValue" `
        --output text

    $UserPoolClientId = aws cloudformation describe-stacks `
        --stack-name $IdentityStackName `
        --query "Stacks[0].Outputs[?OutputKey=='CognitoUserPoolClientId'].OutputValue" `
        --output text

    if (-not $BackendUrl -or -not $UserPoolId -or -not $UserPoolClientId) {
        Write-Error "Failed to fetch backend/identity outputs"
        exit 1
    }

    # In prod il control panel usa il proprio dominio API; in dev l'endpoint grezzo.
    if ($Stage -eq "prod") {
        $BaseUrl = $ControlPanelApiUrl
    } else {
        $BaseUrl = $BackendUrl
    }

    # ==========================================
    # 3. Configurazione stage da serverless.yml
    # ==========================================

    Write-Host "Reading stage configuration from serverless..." -ForegroundColor Yellow

    $ServerlessJson = Invoke-Serverless print --stage $Stage --format json
    $ServerlessConfig = $ServerlessJson | ConvertFrom-Json

    $FrontUrl = $ServerlessConfig.custom.appConfig.$Stage.frontUrl
    $DateBookingUrl = $ServerlessConfig.custom.appConfig.$Stage.dateBookingUrl
    $ShowOnlyPrimaryClassification = $ServerlessConfig.custom.appConfig.$Stage.showOnlyPrimaryClassification

    if ($null -eq $ShowOnlyPrimaryClassification) {
        $ShowOnlyPrimaryClassification = $false
    }

    # ==========================================
    # 4. URL pubblico Frontend
    # ==========================================

    $FrontendPublicUrl = aws cloudformation describe-stacks `
        --stack-name $FrontendStackName `
        --query "Stacks[0].Outputs[?OutputKey=='FrontendPublicUrl'].OutputValue" `
        --output text

    if (-not $FrontendPublicUrl) {
        Write-Error "Failed to fetch FrontendPublicUrl"
        exit 1
    }

    # ==========================================
    # 5. Build Flutter
    # ==========================================

    Write-Host "Building Flutter Web..." -ForegroundColor Yellow

    if ($Stage -eq "dev") {
        flutter build web --pwa-strategy=none
    }
    else {
        flutter build web
    }

    if ($LASTEXITCODE -ne 0) {
        Write-Error "Flutter build failed"
        exit 1
    }

    # Versione negli indirizzi dei file JS di avvio: l'invalidazione di
    # CloudFront non svuota la cache dei browser, un indirizzo nuovo si'.
    # Le regex accettano anche un ?v= gia' presente (build non rigenerata).
    $BuildVersion = Get-Date -Format 'yyyyMMddHHmmss'
    $WebDir = (Resolve-Path 'build/web').Path
    $Sostituzioni = @(
        @{ File = 'index.html'; Cerca = 'src="flutter_bootstrap\.js(\?v=\d+)?"'; Nuovo = "src=`"flutter_bootstrap.js?v=$BuildVersion`"" },
        @{ File = 'flutter_bootstrap.js'; Cerca = '"mainJsPath":"main\.dart\.js(\?v=\d+)?"'; Nuovo = "`"mainJsPath`":`"main.dart.js?v=$BuildVersion`"" }
    )
    foreach ($s in $Sostituzioni) {
        $percorso = Join-Path $WebDir $s.File
        $testo = [IO.File]::ReadAllText($percorso)
        if ([regex]::Matches($testo, $s.Cerca).Count -ne 1) {
            Write-Error "Versione non applicabile a $($s.File): riferimento atteso non trovato"
            exit 1
        }
        [IO.File]::WriteAllText($percorso, [regex]::Replace($testo, $s.Cerca, $s.Nuovo))
    }
    Write-Host "Versione build: $BuildVersion" -ForegroundColor Green

    # ==========================================
    # 6. Recupero bucket S3
    # ==========================================

    Write-Host "Fetching S3 bucket name..." -ForegroundColor Yellow

    $BucketName = aws cloudformation describe-stacks `
        --stack-name $FrontendStackName `
        --query "Stacks[0].Outputs[?OutputKey=='FrontendBucketName'].OutputValue" `
        --output text

    if (-not $BucketName) {
        Write-Error "Bucket name not found"
        exit 1
    }

    Write-Host "Bucket: $BucketName" -ForegroundColor Green

    # ==========================================
    # 7. Generazione config.json
    # ==========================================

    Write-Host "Generating config.json..." -ForegroundColor Yellow

    $configObject = @{
        baseUrl = $BaseUrl
        frontUrl = $FrontUrl
        loginUrl = $FrontendPublicUrl
        dateBookingUrl = $DateBookingUrl
        cognitoUserPoolId = $UserPoolId
        cognitoClientId = $UserPoolClientId
        showOnlyPrimaryClassification = $ShowOnlyPrimaryClassification
    }

    $configObject | ConvertTo-Json -Depth 3 | Out-File -Encoding utf8 config.json

    # ==========================================
    # 8. Upload build su S3
    # ==========================================

    Write-Host "Uploading Flutter build to S3..." -ForegroundColor Yellow

    aws s3 sync build/web "s3://$BucketName" `
        --delete `
        --cache-control "max-age=31536000,public" `
        --exclude "index.html" `
        --exclude "config.json" `
        --exclude "main.dart.js" `
        --exclude "flutter_bootstrap.js" `
        --exclude "flutter_service_worker.js" `
        --exclude "version.json"

    if ($LASTEXITCODE -ne 0) {
        Write-Error "S3 upload failed"
        exit 1
    }

    # File che cambiano a ogni build: il browser deve sempre ricontrollarli.
    # index.html va per ultimo, quando i file a cui punta sono gia' online.
    foreach ($file in 'main.dart.js', 'flutter_bootstrap.js', 'flutter_service_worker.js', 'version.json', 'index.html') {
        aws s3 cp "build/web/$file" "s3://$BucketName/$file" `
            --cache-control "no-cache"

        if ($LASTEXITCODE -ne 0) {
            Write-Error "S3 upload failed: $file"
            exit 1
        }
    }

    # ==========================================
    # 9. Upload config.json
    # ==========================================

    Write-Host "Uploading config.json..." -ForegroundColor Yellow

    aws s3 cp config.json "s3://$BucketName/config.json" `
        --cache-control "no-store, no-cache, must-revalidate, max-age=0" `
        --content-type "application/json"

    Remove-Item config.json

    if ($LASTEXITCODE -ne 0) {
        Write-Error "config.json upload failed"
        exit 1
    }

    # ==========================================
    # 10. Invalidation CloudFront
    # ==========================================

    Write-Host "Fetching CloudFront Distribution ID..." -ForegroundColor Yellow

    $DistributionId = aws cloudformation describe-stacks `
        --stack-name $FrontendStackName `
        --query "Stacks[0].Outputs[?OutputKey=='FrontendDistributionId'].OutputValue" `
        --output text

    if ($DistributionId) {
        Write-Host "Invalidating CloudFront cache..." -ForegroundColor Yellow

        aws cloudfront create-invalidation `
            --distribution-id $DistributionId `
            --paths "/*"
    }

    Write-Host "Deploy completed successfully" -ForegroundColor Green
}
finally {
    Restore-AmbienteAws
}
