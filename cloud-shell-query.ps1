<#
.SYNOPSIS
    Lists all Cognitive Services / OpenAI model deployments with upgrade options.
.DESCRIPTION
    Queries across all subscriptions (or a specific one) for AI model deployments.
    Designed for Azure Cloud Shell (PowerShell).
.PARAMETER SubscriptionId
    Optional. Scope to a single subscription ID. If omitted, queries all enabled subscriptions.
.EXAMPLE
    ./cloud-shell-query.ps1
    ./cloud-shell-query.ps1 -SubscriptionId "00000000-0000-0000-0000-000000000000"
#>
param(
    [string]$SubscriptionId
)

$ErrorActionPreference = 'Stop'

if ($SubscriptionId) {
    $subs = @(Get-AzSubscription -SubscriptionId $SubscriptionId)
} else {
    $subs = Get-AzSubscription | Where-Object { $_.State -eq 'Enabled' }
}

$results = foreach ($sub in $subs) {
    Set-AzContext -SubscriptionId $sub.Id | Out-Null
    $accounts = Get-AzCognitiveServicesAccount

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
