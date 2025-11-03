# Azure Cloud Shell Tenant Review Script - Quick Start Guide

## 📋 Prerequisites

- Azure subscription with at least **Reader** access
- Web browser with access to [portal.azure.com](https://portal.azure.com)
- 5-10 minutes for initial setup and run

## 🚀 5-Minute Setup & Run

### Step 1: Open Azure Cloud Shell

1. Navigate to [portal.azure.com](https://portal.azure.com)
2. Click the **Cloud Shell** icon `>_` in the top navigation bar
3. Select **PowerShell** (not Bash)
4. If first time using Cloud Shell:
   - Choose your subscription
   - Select "Create storage" (one-time setup)
   - Wait for initialization (~1 minute)

### Step 2: Download the Script

Choose one of these methods:

#### Option A: Download from GitHub (Recommended)
```powershell
# Download the script directly from GitHub
wget https://raw.githubusercontent.com/Managed-Solution-LLC/CSP-Assessment/main/Azure-ReviewCloudShell.ps1 -O Azure-Review.ps1
```

#### Option B: Clone the Repository
```powershell
# Clone the entire assessment repository
git clone https://github.com/Managed-Solution-LLC/CSP-Assessment.git

# Navigate to the script
cd CSP-Assessment
```

#### Option C: Create Manually
```powershell
# Open the Cloud Shell editor
code Azure-Review.ps1

# View the script on GitHub and copy content:
# https://github.com/Managed-Solution-LLC/CSP-Assessment/blob/main/Azure-ReviewCloudShell.ps1

# Paste the script content in the editor
# Press Ctrl+S to save
# Press Ctrl+Q to exit editor
```

#### Option D: Upload from Local
1. Click the **Upload/Download** button in Cloud Shell toolbar
2. Choose **Upload**
3. Select your local script file

### Step 3: Run the Review

```powershell
# Basic run for current subscription
./Azure-Review.ps1 -ClientName "YourClientName"

# Quick scan mode (faster, recommended for first run)
./Azure-Review.ps1 -ClientName "YourClientName" -QuickScan

# Specific subscription
./Azure-Review.ps1 -ClientName "YourClientName" -SubscriptionId "xxxx-xxxx-xxxx"

# Multiple subscriptions (run for each)
Get-AzSubscription | ForEach-Object {
    ./Azure-Review.ps1 -ClientName $_.Name -SubscriptionId $_.Id -QuickScan
}
```

## 📊 What Gets Analyzed

| Category | Checks Performed | Potential Findings |
|----------|-----------------|-------------------|
| **💰 Cost Optimization** | • Unattached managed disks<br>• Unused public IPs<br>• Stopped but not deallocated VMs<br>• Right-sizing recommendations<br>• Azure Hybrid Benefit opportunities | Save 20-40% on monthly costs |
| **🔒 Security** | • Network security group rules<br>• Storage account encryption<br>• Public access settings<br>• Microsoft Defender status<br>• Disk encryption status | Critical security gaps |
| **💾 Backup & DR** | • VM backup coverage<br>• Failed backup jobs<br>• Disaster recovery configuration<br>• Recovery vault health | Data loss risks |
| **⚡ Performance** | • Accelerated networking<br>• Disk caching configuration<br>• VM sizing issues<br>• Network bottlenecks | Performance improvements |
| **📈 Strategic** | • Legacy OS versions<br>• Modernization opportunities<br>• PaaS migration candidates | Future planning |

## 📁 Understanding the Output

### File Structure
```
~/clouddrive/AzureReviews/
└── ClientName-Review-2024-01-15-1423/
    ├── Review-Report.md          # Main report (human-readable)
    ├── findings.json             # Structured data (for automation)
    ├── Summary.csv               # Executive summary
    ├── UnattachedDisks.csv       # Detailed resource lists
    ├── SecurityIssues.csv        # Security findings
    └── review-log.txt            # Execution log
```

### Report Sections
- **Executive Summary**: High-level findings and savings
- **Cost Optimization**: Immediate cost-saving opportunities
- **Security Issues**: Critical security gaps to address
- **Operational Gaps**: Backup, monitoring, and DR issues
- **Recommendations**: Prioritized action items

## 📥 Retrieving Your Results

### Method 1: View in Cloud Shell
```powershell
# View the main report
cat ~/clouddrive/AzureReviews/*/Review-Report.md

# View specific findings
cat ~/clouddrive/AzureReviews/*/UnattachedDisks.csv

# List all generated files
ls -la ~/clouddrive/AzureReviews/*/
```

### Method 2: Download Files
1. Click **'Upload/Download files'** button (folder icon) in toolbar
2. Choose **'Download'**
3. Enter path: `clouddrive/AzureReviews/ClientName-Review-*/Review-Report.md`
4. File downloads to your local Downloads folder

### Method 3: Copy to Storage Account
```powershell
# Upload to Azure Storage for team access
$storageAccount = "yourstorageaccount"
$containerName = "reports"
$resourceGroup = "your-rg"

# Get storage context
$ctx = (Get-AzStorageAccount -Name $storageAccount -ResourceGroupName $resourceGroup).Context

# Upload all reports
Get-ChildItem ~/clouddrive/AzureReviews/* -File | 
    Set-AzStorageBlobContent -Container $containerName -Context $ctx
```

### Method 4: Email Results
```powershell
# Copy report content
$report = Get-Content ~/clouddrive/AzureReviews/*/Review-Report.md -Raw

# Display for copying
Write-Host $report

# Or save to variable for automation
$findings = Get-Content ~/clouddrive/AzureReviews/*/findings.json | ConvertFrom-Json
```

## ⏱️ Expected Runtime

| Scan Type | Resources | Estimated Time |
|-----------|-----------|----------------|
| QuickScan | < 100 | 2-3 minutes |
| QuickScan | 100-500 | 3-5 minutes |
| Standard | < 100 | 5-8 minutes |
| Standard | 100-500 | 10-15 minutes |
| Standard | 500+ | 15-20 minutes |

## 🎯 Sample Output

```
============================================
  Azure Tenant Review - Contoso Corp
============================================

[14:23:15] Starting review for: Contoso Corp
[14:23:15] Subscription: Contoso-Production

Running assessments...

[14:23:18] Checking for unattached resources...
[14:23:22] ⚠ Found 5 unattached disks
[14:23:24] ⚠ Found 3 unused public IPs

[14:23:26] Checking security configuration...
[14:23:30] ⚠ Found 2 risky NSG rules
[14:23:32] ⚠ Found 4 storage accounts without HTTPS

[14:23:35] Checking backup coverage...
[14:23:38] ⚠ Found 8 VMs without backup

============================================
            REVIEW COMPLETE
============================================

Summary:
  Total Findings: 22
  CostOptimization: 8 findings
  Security: 6 findings
  OperationalExcellence: 5 findings
  Performance: 3 findings

💰 Potential Monthly Savings: $1,234.56
💰 Potential Annual Savings: $14,814.72

Reports saved to:
  ~/clouddrive/AzureReviews/Contoso-Review-2024-01-15-1423
```

## ⚠️ Troubleshooting

| Issue | Cause | Solution |
|-------|-------|----------|
| "Not connected to Azure" | Session expired | Run `Connect-AzAccount` |
| "Cannot find subscription" | Wrong subscription context | Run `Get-AzSubscription` to list available |
| Script timeout | Too many resources | Use `-QuickScan` parameter |
| "Access denied" | Insufficient permissions | Need at least Reader role |
| Can't find reports | Wrong path | Check `ls ~/clouddrive/AzureReviews/` |
| Parser error with `:` | PowerShell syntax issue | Use the fixed version of script |

## 💡 Pro Tips

### For Best Results
- ✅ Run **quarterly** as part of regular reviews
- ✅ Use `-QuickScan` for daily monitoring
- ✅ Review findings with stakeholders before changes
- ✅ Export CSVs for detailed analysis in Excel
- ✅ Keep reports for compliance and trending

### Advanced Usage
```powershell
# Run for all subscriptions and save summary
$results = @()
Get-AzSubscription | ForEach-Object {
    Set-AzContext -SubscriptionId $_.Id
    ./Azure-Review.ps1 -ClientName $_.Name -QuickScan
    $results += Get-Content ~/clouddrive/AzureReviews/*/findings.json -Raw | ConvertFrom-Json
}

# Create consolidated report
$results | ConvertTo-Json | Out-File ~/clouddrive/AzureReviews/Consolidated-Report.json
```

### Scheduling Regular Reviews
Consider setting up:
- **Azure Automation Runbook** for scheduled execution
- **Azure DevOps Pipeline** for CI/CD integration
- **Logic App** for automated email reports

## 🔧 Customization Options

Edit the script to adjust:
- **Thresholds**: Cost limits, security rules
- **Scope**: Number of resources to check
- **Depth**: QuickScan vs Full analysis
- **Output**: Add custom export formats

## 📊 Understanding Finding Priorities

| Impact Level | Description | Action Required |
|--------------|-------------|-----------------|
| **🔴 Critical** | Immediate security or availability risk | Address within 24 hours |
| **🟠 High** | Significant cost or security impact | Address within 1 week |
| **🟡 Medium** | Notable optimization opportunity | Address within 1 month |
| **🟢 Low** | Minor improvement | Address as time permits |

## 📚 Additional Resources

- [Script Repository - Managed Solution LLC](https://github.com/Managed-Solution-LLC/CSP-Assessment)
- [Azure Advisor Documentation](https://docs.microsoft.com/azure/advisor/)
- [Azure Cost Management](https://docs.microsoft.com/azure/cost-management-billing/)
- [Azure Security Center](https://docs.microsoft.com/azure/security-center/)
- [Azure Well-Architected Framework](https://docs.microsoft.com/azure/architecture/framework/)

## 🤝 Next Steps After Review

1. **Prioritize** findings by impact and effort
2. **Create** action plan with timelines
3. **Assign** owners for each remediation
4. **Schedule** follow-up review in 30 days
5. **Track** cost savings and improvements

## 📧 Support

For issues or questions:
1. Check the execution log: `cat ~/clouddrive/AzureReviews/*/review-log.txt`
2. Report issues on GitHub: [CSP-Assessment Issues](https://github.com/Managed-Solution-LLC/CSP-Assessment/issues)
3. View latest script updates: [Azure-ReviewCloudShell.ps1](https://github.com/Managed-Solution-LLC/CSP-Assessment/blob/main/Azure-ReviewCloudShell.ps1)
4. Contact your Azure administrator

---

**🚀 Ready to optimize your Azure environment?** Run the script now and discover your savings opportunities!

*Script Source: [Managed Solution LLC - CSP Assessment Tools](https://github.com/Managed-Solution-LLC/CSP-Assessment)*  
*Last updated: January 2024 | Compatible with Azure Cloud Shell PowerShell 7.x*
