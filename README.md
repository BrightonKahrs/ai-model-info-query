# Azure AI Model Deployment Info Query

A PowerShell script that inventories all Azure OpenAI and AI Services model deployments across your subscriptions, including model version and upgrade option.

## Output Columns

| Column | Description |
|---|---|
| Subscription | Azure subscription name |
| ResourceGroup | Resource group containing the AI resource |
| Resource | Cognitive Services / OpenAI account name |
| Kind | Resource type (`OpenAI`, `AIServices`, or `CognitiveServices`) |
| Deployment | Model deployment name |
| Model | Model name and version |
| UpgradeOption | Version upgrade policy (e.g., `OnceNewDefaultVersionAvailable`, `NoAutoUpgrade`, `OnceCurrentVersionExpired`) |

## Prerequisites

- An Azure account with **Reader** access to the target subscriptions
- [Azure Cloud Shell](https://portal.azure.com/#cloudshell/) (PowerShell mode) — no local installs needed

## Running in Azure Cloud Shell

### 1. Open Cloud Shell

Go to [https://shell.azure.com](https://shell.azure.com) or click the Cloud Shell icon (`>_`) in the Azure portal toolbar.

> **Important:** Make sure you are in **PowerShell** mode, not Bash. If you see a Bash prompt, click **"Switch to PowerShell"** in the toolbar.

### 2. Upload the script

Click **"Manage files" → "Upload"** in the Cloud Shell toolbar and select `get-azure-model-info.ps1`.

The file will be uploaded to your home directory (`~/`).

### 3. Run the script

**Scan all enabled subscriptions:**

```powershell
./get-azure-model-info.ps1
```

**Scan a single subscription:**

```powershell
./get-azure-model-info.ps1 -SubscriptionId "00000000-0000-0000-0000-000000000000"
```

The script will display a table of results in the terminal and save a CSV to `~/deployment_upgrade_report.csv`.

### 4. Download the CSV

After the script completes, download the report using the built-in Cloud Shell command:

```powershell
download deployment_upgrade_report.csv
```

This will trigger a browser download dialog for the file.

## Notes

- The script is **read-only** — it does not create, modify, or delete any Azure resources.
- Accounts that can't be queried (e.g., due to permissions) are skipped with a warning.
- Only resource kinds that support model deployments are queried: `OpenAI`, `AIServices`, and `CognitiveServices`.
