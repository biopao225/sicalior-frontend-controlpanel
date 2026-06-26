param(
    [string]$Stage = "dev"
)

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
npx serverless deploy --stage $Stage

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

$ServerlessJson = npx serverless print --stage $Stage --format json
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
    --exclude "config.json"

aws s3 cp build/web/index.html "s3://$BucketName/index.html" `
    --cache-control "no-cache"

if ($LASTEXITCODE -ne 0) {
    Write-Error "S3 upload failed"
    exit 1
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
