<#
.SYNOPSIS
    Lists all Azure OpenAI / AI Services model deployments with upgrade options.
.DESCRIPTION
    Queries across all subscriptions (or a specific one) for AI model deployments
    from OpenAI, AIServices, and CognitiveServices resource kinds.
    Designed for Azure Cloud Shell (PowerShell).
.PARAMETER SubscriptionId
    Optional. Scope to a single subscription ID. If omitted, queries all enabled subscriptions.
.EXAMPLE
    ./get-azure-model-info.ps1
    ./get-azure-model-info.ps1 -SubscriptionId "00000000-0000-0000-0000-000000000000"
#>
param(
    [string]$SubscriptionId
)

$ErrorActionPreference = 'Stop'

# Resource kinds that support model deployments
$DeploymentKinds = @('OpenAI', 'AIServices', 'CognitiveServices')

if ($SubscriptionId) {
    $subs = @(Get-AzSubscription -SubscriptionId $SubscriptionId)
} else {
    $subs = Get-AzSubscription | Where-Object { $_.State -eq 'Enabled' }
}

$results = foreach ($sub in $subs) {
    Set-AzContext -SubscriptionId $sub.Id | Out-Null
    Write-Host "Scanning subscription: $($sub.Name)..." -ForegroundColor Yellow
    $accounts = Get-AzCognitiveServicesAccount |
        Where-Object { $_.AccountType -in $DeploymentKinds }

    foreach ($acct in $accounts) {
        try {
            $deployments = Get-AzCognitiveServicesAccountDeployment `
                -ResourceGroupName $acct.ResourceGroupName `
                -AccountName $acct.AccountName
        } catch {
            Write-Warning "Skipping $($acct.AccountName): $_"
            continue
        }

        foreach ($d in $deployments) {
            $upgrade = $d.Properties.VersionUpgradeOption
            if ([string]::IsNullOrWhiteSpace($upgrade)) { $upgrade = 'OnceCurrentVersionExpired' }

            [PSCustomObject]@{
                Subscription  = $sub.Name
                ResourceGroup = $acct.ResourceGroupName
                Resource      = $acct.AccountName
                Kind          = $acct.AccountType
                Deployment    = $d.Name
                Model         = "$($d.Properties.Model.Name) ($($d.Properties.Model.Version))"
                UpgradeOption = $upgrade
            }
        }
    }
}

$results | Format-Table -AutoSize

$csvPath = "$HOME/deployment_upgrade_report.csv"
$results | Export-Csv -Path $csvPath -NoTypeInformation
Write-Host "`nCSV saved to $csvPath" -ForegroundColor Green
Write-Host "To download, run:  download deployment_upgrade_report.csv" -ForegroundColor Cyan
