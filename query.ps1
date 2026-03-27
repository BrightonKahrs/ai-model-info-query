Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Test-CommandAvailable {
    param(
        [Parameter(Mandatory)]
        [string]$Name
    )

    return $null -ne (Get-Command -Name $Name -ErrorAction SilentlyContinue)
}

function Invoke-AzureCliJson {
    param(
        [Parameter(Mandatory)]
        [string[]]$Arguments
    )

    $output = & az @Arguments --output json --only-show-errors
    if ($LASTEXITCODE -ne 0) {
        throw "Azure CLI command failed: az $($Arguments -join ' ')"
    }

    if ([string]::IsNullOrWhiteSpace($output)) {
        return $null
    }

    return $output | ConvertFrom-Json
}

function Get-UpgradeOptionValue {
    param(
        [AllowNull()]$Value
    )

    if ([string]::IsNullOrWhiteSpace([string]$Value)) {
        return 'null (OnceCurrentVersionExpired)'
    }

    return [string]$Value
}

function Get-DeploymentReportViaAzPowerShell {
    $results = New-Object System.Collections.Generic.List[object]
    $subscriptions = Get-AzSubscription

    foreach ($subscription in $subscriptions) {
        Set-AzContext -SubscriptionId $subscription.Id | Out-Null
        $accounts = Get-AzCognitiveServicesAccount

        foreach ($account in $accounts) {
            try {
                $deployments = Get-AzCognitiveServicesAccountDeployment `
                    -ResourceGroupName $account.ResourceGroupName `
                    -AccountName $account.AccountName
            }
            catch {
                Write-Warning "Skipping account '$($account.AccountName)' in resource group '$($account.ResourceGroupName)': $($_.Exception.Message)"
                continue
            }

            foreach ($deployment in $deployments) {
                $results.Add([PSCustomObject]@{
                    Subscription  = $subscription.Name
                    ResourceGroup = $account.ResourceGroupName
                    Account       = $account.AccountName
                    Deployment    = $deployment.Name
                    Model         = $deployment.Properties.Model.Name
                    Version       = $deployment.Properties.Model.Version
                    UpgradeOption = Get-UpgradeOptionValue -Value $deployment.Properties.VersionUpgradeOption
                })
            }
        }
    }

    return $results
}

function Get-DeploymentReportViaAzureCli {
    try {
        $null = Invoke-AzureCliJson -Arguments @('account', 'show')
    }
    catch {
        throw "Azure CLI is installed but not signed in. Run 'az login' and then rerun this script."
    }

    $results = New-Object System.Collections.Generic.List[object]
    $subscriptions = Invoke-AzureCliJson -Arguments @('account', 'list', '--all')

    foreach ($subscription in ($subscriptions | Where-Object { $_.state -eq 'Enabled' })) {
        $accounts = Invoke-AzureCliJson -Arguments @(
            'cognitiveservices', 'account', 'list',
            '--subscription', $subscription.id
        )

        foreach ($account in $accounts) {
            try {
                $deployments = Invoke-AzureCliJson -Arguments @(
                    'cognitiveservices', 'account', 'deployment', 'list',
                    '--resource-group', $account.resourceGroup,
                    '--name', $account.name,
                    '--subscription', $subscription.id
                )
            }
            catch {
                Write-Warning "Skipping account '$($account.name)' in resource group '$($account.resourceGroup)': $($_.Exception.Message)"
                continue
            }

            foreach ($deployment in $deployments) {
                $results.Add([PSCustomObject]@{
                    Subscription  = $subscription.name
                    ResourceGroup = $account.resourceGroup
                    Account       = $account.name
                    Deployment    = $deployment.name
                    Model         = $deployment.properties.model.name
                    Version       = $deployment.properties.model.version
                    UpgradeOption = Get-UpgradeOptionValue -Value $deployment.properties.versionUpgradeOption
                })
            }
        }
    }

    return $results
}

if (Test-CommandAvailable -Name 'Get-AzSubscription') {
    $results = Get-DeploymentReportViaAzPowerShell
}
elseif (Test-CommandAvailable -Name 'az') {
    $results = Get-DeploymentReportViaAzureCli
}
else {
    throw "Neither Az PowerShell nor Azure CLI is available. Install the Az module with 'Install-Module Az -Scope CurrentUser' or install Azure CLI and sign in with 'az login'."
}

$reportPath = Join-Path -Path $PSScriptRoot -ChildPath 'deployment_upgrade_report.csv'

$results | Format-Table
$results | Export-Csv -Path $reportPath -NoTypeInformation

Write-Host "Report exported to $reportPath"