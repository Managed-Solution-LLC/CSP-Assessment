# Azure Tenant Review Script - Cloud Shell Optimized Version
# This version is optimized for running in Azure Cloud Shell

<#
.SYNOPSIS
    Automated Azure Tenant Review Script for Azure Cloud Shell
    Optimized for browser-based execution

.DESCRIPTION
    This script runs directly in Azure Cloud Shell without requiring local module installation.
    Results are saved to your cloud drive for persistence.

.EXAMPLE
    # Run from Azure Cloud Shell:
    ./Azure-ReviewCloudShell.ps1 -ClientName "Contoso" -SubscriptionId "xxxx-xxxx"
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory=$false)]
    [string]$TenantId = (Get-AzContext).Tenant.Id,  # Auto-detect from current context
    
    [Parameter(Mandatory=$false)]
    [string]$SubscriptionId = (Get-AzContext).Subscription.Id,  # Default to current subscription
    
    [Parameter(Mandatory=$false)]
    [string]$OutputPath = "$HOME/clouddrive/AzureReviews",  # Use cloud drive for persistence
    
    [Parameter(Mandatory=$true)]
    [string]$ClientName,
    
    [Parameter(Mandatory=$false)]
    [switch]$QuickScan  # Lighter scan for Cloud Shell timeout limitations
)

# Script Configuration for Cloud Shell
$script:ReviewDate = Get-Date -Format "yyyy-MM-dd-HHmm"
$script:ReportPath = Join-Path $OutputPath "$ClientName-Review-$ReviewDate"
$script:Findings = @{
    CostOptimization = @()
    OperationalExcellence = @()
    Performance = @()
    Security = @()
    Strategic = @()
}

# Create output directory in cloud drive
if (!(Test-Path $script:ReportPath)) {
    New-Item -ItemType Directory -Path $script:ReportPath -Force | Out-Null
    Write-Host "Created output directory: $script:ReportPath" -ForegroundColor Green
}

#region Helper Functions

function Write-Log {
    param(
        [string]$Message,
        [ValidateSet('Info','Warning','Error','Success','Progress')]
        [string]$Level = 'Info'
    )
    
    $timestamp = Get-Date -Format "HH:mm:ss"
    
    switch ($Level) {
        'Info'     { Write-Host "[$timestamp] $Message" -ForegroundColor Cyan }
        'Warning'  { Write-Host "[$timestamp] ⚠ $Message" -ForegroundColor Yellow }
        'Error'    { Write-Host "[$timestamp] ✗ $Message" -ForegroundColor Red }
        'Success'  { Write-Host "[$timestamp] ✓ $Message" -ForegroundColor Green }
        'Progress' { Write-Host "[$timestamp] ► $Message" -ForegroundColor Magenta }
    }
    
    # Also write to log file
    "[$timestamp] [$Level] $Message" | Out-File -FilePath "$script:ReportPath/review-log.txt" -Append
}

function Test-CloudShellEnvironment {
    Write-Log "Checking Cloud Shell environment..." -Level Info
    
    # Check if running in Cloud Shell
    if ($env:AZUREPS_HOST_ENVIRONMENT -eq "cloud-shell/1.0") {
        Write-Log "Running in Azure Cloud Shell" -Level Success
    } else {
        Write-Log "Not running in Cloud Shell, but continuing..." -Level Warning
    }
    
    # Check current context
    $context = Get-AzContext
    if ($context) {
        Write-Log "Connected to Tenant: $($context.Tenant.Id)" -Level Success
        Write-Log "Current Subscription: $($context.Subscription.Name)" -Level Success
    } else {
        Write-Log "No Azure context found. Please run Connect-AzAccount" -Level Error
        throw "Not connected to Azure"
    }
    
    # Test write access to cloud drive
    try {
        $testFile = "$script:ReportPath/test.txt"
        "test" | Out-File $testFile
        Remove-Item $testFile
        Write-Log "Cloud drive is writable" -Level Success
    } catch {
        Write-Log "Cannot write to cloud drive: $_" -Level Error
        throw
    }
}

function Add-Finding {
    param(
        [string]$Category,
        [string]$Finding,
        [string]$Details,
        [string]$Recommendation,
        [string]$Impact = 'Medium',
        [decimal]$CostImpact = 0
    )
    
    $script:Findings[$Category] += [PSCustomObject]@{
        Finding = $Finding
        Details = $Details
        Recommendation = $Recommendation
        Impact = $Impact
        CostImpact = $CostImpact
    }
}

function Export-FindingsToJson {
    # JSON export works better in Cloud Shell than HTML
    $jsonReport = $script:Findings | ConvertTo-Json -Depth 10
    $jsonReport | Out-File -FilePath "$script:ReportPath/findings.json"
    Write-Log "JSON report saved to findings.json" -Level Success
}

function Export-FindingsToMarkdown {
    # Markdown format for easy viewing in Cloud Shell or Azure DevOps
    $markdown = @"
# Azure Tenant Review Report

**Client:** $ClientName  
**Date:** $script:ReviewDate  
**Subscription:** $((Get-AzContext).Subscription.Name)  

## Executive Summary

Total findings across all categories: $(($script:Findings.Values | ForEach-Object { $_.Count }) | Measure-Object -Sum).Sum

"@

    foreach ($category in $script:Findings.Keys | Sort-Object) {
        $findings = $script:Findings[$category]
        $markdown += "`n## $category`n`n"
        
        if ($findings.Count -eq 0) {
            $markdown += "_No issues found in this category._`n"
        } else {
            $markdown += "| Finding | Details | Impact | Recommendation |`n"
            $markdown += "|---------|---------|--------|----------------|`n"
            
            foreach ($finding in $findings) {
                $markdown += "| $($finding.Finding) | $($finding.Details) | **$($finding.Impact)** | $($finding.Recommendation) |`n"
            }
        }
    }
    
    $markdown | Out-File -FilePath "$script:ReportPath/Review-Report.md"
    Write-Log "Markdown report saved to Review-Report.md" -Level Success
}

#endregion

#region Optimized Review Functions for Cloud Shell

function Get-QuickCostAnalysis {
    Write-Log "Running quick cost analysis..." -Level Progress
    
    $costFindings = @()
    
    # Unattached Disks (simplified query)
    Write-Log "  Checking for unattached disks..." -Level Info
    $unattachedDisks = Get-AzDisk | Where-Object { $_.ManagedBy -eq $null } | Select-Object -First 20
    
    if ($unattachedDisks.Count -gt 0) {
        $totalSize = ($unattachedDisks | Measure-Object -Property DiskSizeGB -Sum).Sum
        $estimatedCost = $totalSize * 0.05  # Rough estimate
        
        Add-Finding -Category 'CostOptimization' `
                   -Finding "Unattached Disks" `
                   -Details "$($unattachedDisks.Count) disks ($totalSize GB total)" `
                   -Recommendation "Delete or archive unattached disks" `
                   -Impact 'High' `
                   -CostImpact $estimatedCost
        
        # Export list
        $unattachedDisks | Select-Object Name, ResourceGroupName, DiskSizeGB, TimeCreated | 
            Export-Csv -Path "$script:ReportPath/UnattachedDisks.csv" -NoTypeInformation
    }
    
    # Unassociated Public IPs
    Write-Log "  Checking for unassociated public IPs..." -Level Info
    $unusedIPs = Get-AzPublicIpAddress | Where-Object { $_.IpConfiguration -eq $null }
    
    if ($unusedIPs.Count -gt 0) {
        $ipCost = $unusedIPs.Count * 3.65  # Approximate monthly cost per IP
        
        Add-Finding -Category 'CostOptimization' `
                   -Finding "Unused Public IPs" `
                   -Details "$($unusedIPs.Count) unassociated public IP addresses" `
                   -Recommendation "Remove unused public IP addresses" `
                   -Impact 'Medium' `
                   -CostImpact $ipCost
    }
    
    # Check for stopped VMs (still incurring charges)
    Write-Log "  Checking for deallocated VMs..." -Level Info
    $vms = Get-AzVM -Status
    $stoppedVMs = $vms | Where-Object { $_.PowerState -eq 'VM deallocated' }
    
    if ($stoppedVMs.Count -gt 0) {
        Add-Finding -Category 'CostOptimization' `
                   -Finding "Deallocated VMs" `
                   -Details "$($stoppedVMs.Count) VMs are stopped but still incurring storage costs" `
                   -Recommendation "Consider removing unused VMs or converting to snapshots" `
                   -Impact 'Medium'
    }
    
    Write-Log "  Cost analysis complete" -Level Success
}

function Get-QuickSecurityCheck {
    Write-Log "Running quick security check..." -Level Progress
    
    # Check NSGs for risky rules (simplified)
    Write-Log "  Checking network security..." -Level Info
    
    $riskyPorts = @('22', '3389', '445', '1433', '3306')
    $nsgs = Get-AzNetworkSecurityGroup
    $riskyRules = 0
    
    foreach ($nsg in $nsgs) {
        $badRules = $nsg.SecurityRules | Where-Object {
            $_.Direction -eq 'Inbound' -and
            $_.Access -eq 'Allow' -and
            $_.SourceAddressPrefix -in @('*', 'Internet', '0.0.0.0/0') -and
            $_.DestinationPortRange -in $riskyPorts
        }
        $riskyRules += $badRules.Count
    }
    
    if ($riskyRules -gt 0) {
        Add-Finding -Category 'Security' `
                   -Finding "Risky NSG Rules" `
                   -Details "$riskyRules rules allowing Internet access to sensitive ports" `
                   -Recommendation "Restrict access to specific IP addresses or use Just-In-Time VM access" `
                   -Impact 'High'
    }
    
    # Check for public storage accounts
    Write-Log "  Checking storage account security..." -Level Info
    $storageAccounts = Get-AzStorageAccount
    $publicStorage = $storageAccounts | Where-Object { 
        $_.PublicNetworkAccess -eq 'Enabled' -and 
        -not $_.EnableHttpsTrafficOnly 
    }
    
    if ($publicStorage.Count -gt 0) {
        Add-Finding -Category 'Security' `
                   -Finding "Insecure Storage Accounts" `
                   -Details "$($publicStorage.Count) storage accounts without HTTPS enforcement" `
                   -Recommendation "Enable 'Secure transfer required' on all storage accounts" `
                   -Impact 'High'
    }
    
    Write-Log "  Security check complete" -Level Success
}

function Get-QuickOperationalCheck {
    Write-Log "Running quick operational check..." -Level Progress
    
    # Check backup status (simplified)
    Write-Log "  Checking backup coverage..." -Level Info
    
    $vaults = Get-AzRecoveryServicesVault
    $protectedVMs = 0
    
    foreach ($vault in $vaults | Select-Object -First 5) {  # Limit for performance
        Set-AzRecoveryServicesVaultContext -Vault $vault
        $items = Get-AzRecoveryServicesBackupItem -BackupManagementType AzureVM -WorkloadType AzureVM
        $protectedVMs += $items.Count
    }
    
    $totalVMs = (Get-AzVM).Count
    $unprotectedVMs = $totalVMs - $protectedVMs
    
    if ($unprotectedVMs -gt 0) {
        Add-Finding -Category 'OperationalExcellence' `
                   -Finding "VMs Without Backup" `
                   -Details "$unprotectedVMs of $totalVMs VMs lack backup protection" `
                   -Recommendation "Enable Azure Backup for all production VMs" `
                   -Impact 'High'
    }
    
    Write-Log "  Operational check complete" -Level Success
}

#endregion

#region Main Execution for Cloud Shell

function Start-CloudShellReview {
    Write-Host "`n" -NoNewline
    Write-Host "╔════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "║        Azure Tenant Review - Cloud Shell Edition        ║" -ForegroundColor Cyan
    Write-Host "╚════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
    Write-Host "`n" -NoNewline
    
    Write-Log "Starting review for: $ClientName" -Level Success
    Write-Log "Output location: $script:ReportPath" -Level Info
    
    # Test environment
    Test-CloudShellEnvironment
    
    # Set subscription context if different
    if ($SubscriptionId -and $SubscriptionId -ne (Get-AzContext).Subscription.Id) {
        Write-Log "Switching to subscription: $SubscriptionId" -Level Info
        Set-AzContext -SubscriptionId $SubscriptionId | Out-Null
    }
    
    Write-Host "`n━━━ Review Progress ━━━" -ForegroundColor Yellow
    
    # Run review sections
    if ($QuickScan) {
        Write-Log "Running QUICK SCAN mode..." -Level Warning
        Get-QuickCostAnalysis
        Get-QuickSecurityCheck
        Get-QuickOperationalCheck
    } else {
        # Run fuller scan (but still optimized for Cloud Shell)
        Write-Log "Running STANDARD scan..." -Level Info
        
        # Cost
        Get-QuickCostAnalysis
        
        # Security
        Get-QuickSecurityCheck
        
        # Operational
        Get-QuickOperationalCheck
        
        # Additional checks (simplified versions)
        Write-Log "Checking for Azure Advisor recommendations..." -Level Progress
        try {
            $recommendations = Get-AzAdvisorRecommendation -Category Cost | Select-Object -First 10
            if ($recommendations.Count -gt 0) {
                Add-Finding -Category 'CostOptimization' `
                           -Finding "Azure Advisor Recommendations" `
                           -Details "$($recommendations.Count) cost optimization recommendations available" `
                           -Recommendation "Review Azure Advisor for detailed recommendations" `
                           -Impact 'Medium'
            }
        } catch {
            Write-Log "  Could not retrieve Advisor recommendations" -Level Warning
        }
    }
    
    # Generate reports
    Write-Host "`n━━━ Generating Reports ━━━" -ForegroundColor Yellow
    
    Export-FindingsToJson
    Export-FindingsToMarkdown
    
    # Create summary CSV
    $summary = $script:Findings.Values | ForEach-Object { $_ } | 
               Select-Object Category, Finding, Impact, CostImpact
    $summary | Export-Csv -Path "$script:ReportPath/Summary.csv" -NoTypeInformation
    
    # Display summary
    Write-Host "`n╔════════════════════════════════════════════════════════╗" -ForegroundColor Green
    Write-Host "║                    REVIEW COMPLETE                      ║" -ForegroundColor Green
    Write-Host "╚════════════════════════════════════════════════════════╝" -ForegroundColor Green
    
    Write-Host "`nSummary:" -ForegroundColor Cyan
    Write-Host "  • Total Findings: $(($script:Findings.Values | ForEach-Object { $_.Count }) | Measure-Object -Sum).Sum" -ForegroundColor White
    
    foreach ($category in $script:Findings.Keys | Sort-Object) {
        $count = $script:Findings[$category].Count
        if ($count -gt 0) {
            Write-Host "  • ${category}: $count findings" -ForegroundColor White
        }
    }
    
    Write-Host "`nReports saved to:" -ForegroundColor Cyan
    Write-Host "  $script:ReportPath" -ForegroundColor Yellow
    
    Write-Host "`nTo download reports:" -ForegroundColor Cyan
    Write-Host "  1. Click the 'Upload/Download files' button in Cloud Shell toolbar" -ForegroundColor White
    Write-Host "  2. Choose 'Download' and enter: $script:ReportPath/Review-Report.md" -ForegroundColor White
    Write-Host "  3. Or use: " -NoNewline -ForegroundColor White
    Write-Host "download '$script:ReportPath/Review-Report.md'" -ForegroundColor Yellow
    
    Write-Host "`n✓ Review complete!`n" -ForegroundColor Green
}

# Execute the review
try {
    Start-CloudShellReview
} catch {
    Write-Log "Error during review: $_" -Level Error
    throw
}

#endregion
