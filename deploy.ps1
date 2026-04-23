param(
    [string]$Stage = "dev"
)

Write-Host "Deploy stage: $Stage" -ForegroundColor Cyan

# Nome stack (coerente con Serverless)
$StackName = "sicalior-controlpanel-frontend-$Stage"

# 1. Deploy Serverless
Write-Host "Deploying Serverless..." -ForegroundColor Yellow
npx serverless deploy --stage $Stage

if ($LASTEXITCODE -ne 0) {
    Write-Error "Serverless deploy failed"
    exit 1
}

# 2. Recupero CONFIG URL da CloudFormation
Write-Host "Fetching Config URL from CloudFormation..." -ForegroundColor Yellow

$ConfigUrl = aws cloudformation describe-stacks `
    --stack-name $StackName `
    --query "Stacks[0].Outputs[?OutputKey=='FrontendConfigUrl'].OutputValue" `
    --output text

if (-not $ConfigUrl) {
    Write-Error "Config URL not found in stack outputs"
    exit 1
}

Write-Host "Config URL: $ConfigUrl" -ForegroundColor Green

# 2b. Generazione dinamica del config.json
Write-Host "Generating config.json for $Stage..." -ForegroundColor Yellow

# Definisci i valori in base allo stage (coerenti con il tuo serverless.yml)
if ($Stage -eq "prod") {
    $BaseUrl = "https://z5e5v5fxjl.execute-api.eu-west-1.amazonaws.com"
    $CognitoPool = "eu-west-1_JtPfK9Baj"
} else {
    $BaseUrl = "https://z5e5v5fxjl.execute-api.eu-west-1.amazonaws.com" # Cambia se hai una api dev
    $CognitoPool = "eu-west-1_JtPfK9Baj"
}

$ConfigContent = @{
    baseUrl = $BaseUrl
    frontUrl = "https://www.sicaliorazio.com"
    loginUrl = "https://controlpanel.sicaliorazio.com"
    dateBookingUrl = "https://sicali.euromaster-pneumatici.it/prenota-appuntamento"
    cognitoUserPoolId = $CognitoPool
    cognitoClientId = "s8e1p3digsrbcqh032mp49i57"
} | ConvertTo-Json

# Salva il file nella cartella di build (o in una temp)
$ConfigFilePath = "build/web/config.json"
if (!(Test-Path "build/web")) { New-Item -ItemType Directory -Force -Path "build/web" }
$ConfigContent | Out-File -FilePath $ConfigFilePath -Encoding utf8

# 3. Build Flutter
Write-Host "Building Flutter Web..." -ForegroundColor Yellow

if ($Stage -eq "dev") {
    Write-Host "Building without service worker (dev mode)..." -ForegroundColor DarkYellow
    flutter build web `
        --pwa-strategy=none `
        --dart-define=CONFIG_URL=$ConfigUrl
}
else {
    Write-Host "Building with default PWA strategy (prod mode)..." -ForegroundColor DarkYellow
    flutter build web `
        --dart-define=CONFIG_URL=$ConfigUrl
}

if ($LASTEXITCODE -ne 0) {
    Write-Error "Flutter build failed"
    exit 1
}

if ($LASTEXITCODE -ne 0) {
    Write-Error "Flutter build failed"
    exit 1
}

# 4. Recupero nome bucket da CloudFormation
Write-Host "Fetching S3 bucket name..." -ForegroundColor Yellow

$BucketName = aws cloudformation describe-stacks `
    --stack-name $StackName `
    --query "Stacks[0].Outputs[?OutputKey=='FrontendBucketName'].OutputValue" `
    --output text

if (-not $BucketName) {
    Write-Error "Bucket name not found"
    exit 1
}

Write-Host "Bucket: $BucketName" -ForegroundColor Green

# 5. Upload su S3
Write-Host "Uploading build to S3..." -ForegroundColor Yellow

aws s3 sync build/web "s3://$BucketName" `
    --delete `
    --cache-control "max-age=31536000,public" `
    --exclude "index.html" `
    --exclude "config.json" 

# index.html senza cache
aws s3 cp build/web/index.html "s3://$BucketName/index.html" `
    --cache-control "no-cache"

if ($LASTEXITCODE -ne 0) {
    Write-Error "S3 upload failed"
    exit 1
}

# 6. Recupero CloudFront Distribution ID
Write-Host "Fetching CloudFront Distribution ID..." -ForegroundColor Yellow

$DistributionId = aws cloudformation describe-stacks `
    --stack-name $StackName `
    --query "Stacks[0].Outputs[?OutputKey=='FrontendDistributionId'].OutputValue" `
    --output text

if ($DistributionId) {
    Write-Host "Invalidating CloudFront cache..." -ForegroundColor Yellow

    aws cloudfront create-invalidation `
        --distribution-id $DistributionId `
        --paths "/*"
}
else {
    Write-Warning "Distribution ID not found, skipping invalidation"
}

Write-Host "Deploy completed successfully" -ForegroundColor Green