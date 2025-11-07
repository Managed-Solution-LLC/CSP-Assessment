#!/usr/bin/env pwsh
# Final Azure Assessment Script - Fixed Version
# No string interpolation errors

param(
    [Parameter(Mandatory=$true)]
    [string]$ClientName,
    
    [Parameter(Mandatory=$false)]
    [string]$SubscriptionId = (Get-AzContext).Subscription.Id
)

# Initialize
$timestamp = Get-Date -Format "yyyyMMdd-HHmm"
$baseOutputPath = "$HOME/clouddrive/AzureAssessments"
$clientOutputPath = "$baseOutputPath/${ClientName}-Complete-$timestamp"
New-Item -ItemType Directory -Path $clientOutputPath -Force | Out-Null

# Simple variables for calculations (no complex objects)
$totalMonthlySavings = 0
$totalAnnualSavings = 0
$criticalIssuesCount = 0
$criticalIssuesList = @()
$quickWinsList = @()

# Cost tracking variables
$diskCost = 0
$diskCount = 0
$diskTotalGB = 0
$ipCost = 0
$ipCount = 0
$vmCost = 0
$vmCount = 0
$ahbSavings = 0
$ahbCount = 0

# Security tracking
$backupIssueCount = 0
$nsgRuleCount = 0
$storageInsecureCount = 0
$monitoringIssueCount = 0

Write-Host ""
Write-Host "╔══════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║       Complete Azure Assessment - $ClientName         ║" -ForegroundColor Cyan
Write-Host "╚══════════════════════════════════════════════════════╝" -ForegroundColor Cyan
Write-Host ""

#region SECURITY & OPERATIONAL REVIEW

Write-Host "━━━ PART 1: SECURITY & OPERATIONAL REVIEW ━━━" -ForegroundColor Yellow
Write-Host ""

# Check Backup Coverage
Write-Host "Checking backup coverage..." -ForegroundColor Gray
$allVMs = Get-AzVM
$vaults = Get-AzRecoveryServicesVault
$protectedVMs = @()

foreach ($vault in $vaults | Select-Object -First 5) {
    try {
        Set-AzRecoveryServicesVaultContext -Vault $vault
        $items = Get-AzRecoveryServicesBackupItem -BackupManagementType AzureVM -WorkloadType AzureVM -ErrorAction SilentlyContinue
        $protectedVMs += $items.Name
    } catch {
        # Skip
    }
}

$unprotectedVMs = $allVMs | Where-Object { $_.Name -notin $protectedVMs }
$backupIssueCount = $unprotectedVMs.Count

if ($backupIssueCount -gt 0) {
    $criticalIssuesList += "No backup on $backupIssueCount VMs"
    $criticalIssuesCount++
    Write-Host "  Found $backupIssueCount VMs without backup" -ForegroundColor Red
    
    $unprotectedVMs | Select-Object Name, ResourceGroupName, Location | 
        Export-Csv "$clientOutputPath/VMs-Without-Backup.csv" -NoTypeInformation
}

# Check NSG Rules
Write-Host "Checking network security..." -ForegroundColor Gray
$nsgs = Get-AzNetworkSecurityGroup
$riskyRules = @()
$riskyPorts = @('22', '3389', '445', '1433', '3306', '5432', '27017')

foreach ($nsg in $nsgs) {
    $badRules = $nsg.SecurityRules | Where-Object {
        $_.Direction -eq 'Inbound' -and
        $_.Access -eq 'Allow' -and
        $_.SourceAddressPrefix -in @('*', 'Internet', '0.0.0.0/0') -and
        $_.DestinationPortRange -in $riskyPorts
    }
    
    foreach ($rule in $badRules) {
        $riskyRules += [PSCustomObject]@{
            NSGName = $nsg.Name
            RuleName = $rule.Name
            Port = $rule.DestinationPortRange
            Source = $rule.SourceAddressPrefix
        }
    }
}

$nsgRuleCount = $riskyRules.Count
if ($nsgRuleCount -gt 0) {
    $criticalIssuesList += "$nsgRuleCount NSG rules exposing sensitive ports"
    $criticalIssuesCount++
    Write-Host "  Found $nsgRuleCount risky NSG rules" -ForegroundColor Red
    
    $riskyRules | Export-Csv "$clientOutputPath/Risky-NSG-Rules.csv" -NoTypeInformation
}

# Check Storage Security
Write-Host "Checking storage security..." -ForegroundColor Gray
$storageAccounts = Get-AzStorageAccount
$insecureStorage = $storageAccounts | Where-Object { -not $_.EnableHttpsTrafficOnly }
$storageInsecureCount = $insecureStorage.Count

if ($storageInsecureCount -gt 0) {
    Write-Host "  Found $storageInsecureCount insecure storage accounts" -ForegroundColor Yellow
    $insecureStorage | Select-Object StorageAccountName, ResourceGroupName | 
        Export-Csv "$clientOutputPath/Insecure-Storage.csv" -NoTypeInformation
}

# Check Monitoring
Write-Host "Checking monitoring status..." -ForegroundColor Gray
$vmsWithoutMonitoring = @()

foreach ($vm in $allVMs | Select-Object -First 10) {
    $extensions = Get-AzVMExtension -ResourceGroupName $vm.ResourceGroupName -VMName $vm.Name -ErrorAction SilentlyContinue
    if (-not ($extensions | Where-Object { $_.Publisher -like '*Monitor*' })) {
        $vmsWithoutMonitoring += $vm
    }
}

$monitoringIssueCount = $vmsWithoutMonitoring.Count
if ($monitoringIssueCount -gt 0) {
    Write-Host "  Found $monitoringIssueCount+ VMs without monitoring" -ForegroundColor Yellow
}

#endregion

#region COST ANALYSIS

Write-Host ""
Write-Host "━━━ PART 2: COST OPTIMIZATION ANALYSIS ━━━" -ForegroundColor Yellow
Write-Host ""

# 1. UNATTACHED DISKS
Write-Host "Analyzing unattached disk costs..." -ForegroundColor Gray
$disks = Get-AzDisk | Where-Object { $_.ManagedBy -eq $null }
$diskDetails = @()

foreach ($disk in $disks) {
    $cost = 0
    if ($disk.Sku.Name -like "*Premium*") {
        if ($disk.DiskSizeGB -le 32) { $cost = 6 }
        elseif ($disk.DiskSizeGB -le 64) { $cost = 11 }
        elseif ($disk.DiskSizeGB -le 128) { $cost = 22 }
        elseif ($disk.DiskSizeGB -le 256) { $cost = 42 }
        elseif ($disk.DiskSizeGB -le 512) { $cost = 80 }
        elseif ($disk.DiskSizeGB -le 1024) { $cost = 154 }
        else { $cost = 295 }
    }
    elseif ($disk.Sku.Name -like "*StandardSSD*") {
        if ($disk.DiskSizeGB -le 32) { $cost = 3 }
        elseif ($disk.DiskSizeGB -le 64) { $cost = 6 }
        elseif ($disk.DiskSizeGB -le 128) { $cost = 11 }
        elseif ($disk.DiskSizeGB -le 256) { $cost = 21 }
        elseif ($disk.DiskSizeGB -le 512) { $cost = 40 }
        elseif ($disk.DiskSizeGB -le 1024) { $cost = 77 }
        else { $cost = 150 }
    }
    else {
        $cost = [int]($disk.DiskSizeGB * 0.04)
    }
    
    $diskCost += $cost
    $diskTotalGB += $disk.DiskSizeGB
    
    $diskDetails += [PSCustomObject]@{
        Name = $disk.Name
        ResourceGroup = $disk.ResourceGroupName
        Type = $disk.Sku.Name
        SizeGB = $disk.DiskSizeGB
        DaysOld = [int]((Get-Date) - $disk.TimeCreated).Days
        MonthlyCost = $cost
    }
}

$diskCount = $disks.Count
if ($diskCount -gt 0) {
    $quickWinsList += "Delete $diskCount unattached disks - Save `$$diskCost/month"
    Write-Host "  Found $diskCount unattached disks costing `$$diskCost/month" -ForegroundColor Yellow
    $diskDetails | Export-Csv "$clientOutputPath/Unattached-Disks.csv" -NoTypeInformation
}

# 2. UNUSED PUBLIC IPs
Write-Host "Analyzing unused public IPs..." -ForegroundColor Gray
$ips = Get-AzPublicIpAddress | Where-Object { $_.IpConfiguration -eq $null -and $_.NatGateway -eq $null }
$ipDetails = @()

foreach ($ip in $ips) {
    $cost = 4
    $ipCost += $cost
    
    $ipDetails += [PSCustomObject]@{
        Name = $ip.Name
        ResourceGroup = $ip.ResourceGroupName
        Type = $ip.Sku.Name
        MonthlyCost = $cost
    }
}

$ipCount = $ips.Count
if ($ipCount -gt 0) {
    $quickWinsList += "Remove $ipCount unused IPs - Save `$$ipCost/month"
    Write-Host "  Found $ipCount unused IPs costing `$$ipCost/month" -ForegroundColor Yellow
    $ipDetails | Export-Csv "$clientOutputPath/Unused-PublicIPs.csv" -NoTypeInformation
}

# 3. STOPPED VMs
Write-Host "Checking stopped VMs..." -ForegroundColor Gray
$stoppedVMs = Get-AzVM -Status | Where-Object { $_.PowerState -eq 'VM stopped' }
$vmDetails = @()

foreach ($vm in $stoppedVMs) {
    $cost = 50
    $vmCost += $cost
    
    $vmDetails += [PSCustomObject]@{
        Name = $vm.Name
        ResourceGroup = $vm.ResourceGroupName
        Size = $vm.HardwareProfile.VmSize
        MonthlyCost = $cost
    }
}

$vmCount = $stoppedVMs.Count
if ($vmCount -gt 0) {
    $quickWinsList += "Deallocate $vmCount stopped VMs - Save `$$vmCost/month"
    Write-Host "  Found $vmCount stopped VMs costing `$$vmCost/month" -ForegroundColor Yellow
    $vmDetails | Export-Csv "$clientOutputPath/Stopped-VMs.csv" -NoTypeInformation
}

# 4. AZURE HYBRID BENEFIT
Write-Host "Checking Azure Hybrid Benefit opportunities..." -ForegroundColor Gray
$windowsVMs = Get-AzVM | Where-Object { 
    $_.StorageProfile.OsDisk.OsType -eq 'Windows' -and 
    $_.LicenseType -ne 'Windows_Server' 
}
$ahbDetails = @()

foreach ($vm in $windowsVMs) {
    $savings = 40
    if ($vm.HardwareProfile.VmSize -like "*D4*" -or $vm.HardwareProfile.VmSize -like "*E4*") { 
        $savings = 60 
    }
    if ($vm.HardwareProfile.VmSize -like "*D8*" -or $vm.HardwareProfile.VmSize -like "*E8*") { 
        $savings = 120 
    }
    
    $ahbSavings += $savings
    
    $ahbDetails += [PSCustomObject]@{
        Name = $vm.Name
        ResourceGroup = $vm.ResourceGroupName
        Size = $vm.HardwareProfile.VmSize
        MonthlySavings = $savings
    }
}

$ahbCount = $windowsVMs.Count
if ($ahbCount -gt 0) {
    Write-Host "  Found $ahbCount VMs eligible for AHB - Save `$$ahbSavings/month" -ForegroundColor Green
    $ahbDetails | Export-Csv "$clientOutputPath/Azure-HybridBenefit.csv" -NoTypeInformation
}

# Calculate totals
$totalMonthlySavings = $diskCost + $ipCost + $vmCost + $ahbSavings
$totalAnnualSavings = $totalMonthlySavings * 12

# Calculate specific values for report
$quickWinSavings = $diskCost + $ipCost + $vmCost
$diskAnnualCost = $diskCost * 12
$ipAnnualCost = $ipCost * 12
$vmAnnualCost = $vmCost * 12
$ahbAnnualSavings = $ahbSavings * 12
$paybackMonths = if ($totalMonthlySavings -gt 0) { [int](1500 / $totalMonthlySavings) } else { 0 }
$threeYearBenefit = ($totalAnnualSavings * 3) - 1500

#endregion

#region GENERATE REPORT

Write-Host ""
Write-Host "━━━ PART 3: GENERATING REPORTS ━━━" -ForegroundColor Yellow
Write-Host ""

# Build the report with simple variables (no complex interpolation)
$reportContent = @"
# Complete Azure Assessment Report

**Client:** $ClientName  
**Date:** $(Get-Date -Format "yyyy-MM-dd HH:mm")  
**Subscription:** $((Get-AzContext).Subscription.Name)  
**Tenant:** $((Get-AzContext).Tenant.Id)

---

## 📊 Executive Summary

### Financial Impact
- **Total Monthly Savings Identified:** `$$totalMonthlySavings
- **Total Annual Savings Identified:** `$$totalAnnualSavings
- **ROI:** Payback in $paybackMonths months

### Critical Issues Found
$(if ($criticalIssuesList.Count -gt 0) {
    ($criticalIssuesList | ForEach-Object { "- ⚠️ $_" }) -join "`n"
} else {
    "- ✅ No critical issues found"
})

### Quick Wins (Implement This Week)
$(if ($quickWinsList.Count -gt 0) {
    ($quickWinsList | ForEach-Object { "- 💰 $_" }) -join "`n"
} else {
    "- No quick wins identified"
})

---

## 💰 Cost Optimization Findings

$(if ($diskCount -gt 0) {
"### Unattached Disks
- **Count:** $diskCount disks
- **Total Size:** $diskTotalGB GB
- **Monthly Cost:** `$$diskCost
- **Annual Waste:** `$$diskAnnualCost
- **Action:** Delete disks older than 30 days
"})

$(if ($ipCount -gt 0) {
"### Unused Public IPs
- **Count:** $ipCount IPs
- **Monthly Cost:** `$$ipCost
- **Annual Waste:** `$$ipAnnualCost
- **Action:** Remove immediately
"})

$(if ($vmCount -gt 0) {
"### Stopped VMs (Not Deallocated)
- **Count:** $vmCount VMs
- **Monthly Cost:** `$$vmCost
- **Annual Waste:** `$$vmAnnualCost
- **Action:** Deallocate or delete
"})

$(if ($ahbCount -gt 0) {
"### Azure Hybrid Benefit
- **Eligible VMs:** $ahbCount
- **Monthly Savings:** `$$ahbSavings
- **Annual Savings:** `$$ahbAnnualSavings
- **Action:** Enable AHB or purchase licenses
"})

---

## 🔒 Security Findings

$(if ($nsgRuleCount -gt 0) {
"### Network Security Groups
- **Finding:** High-Risk NSG Rules
- **Count:** $nsgRuleCount rules
- **Impact:** Critical
- **Risk:** Security breach risk
- **Action:** Restrict access to specific IPs or use Just-In-Time VM access
"})

$(if ($storageInsecureCount -gt 0) {
"### Storage Security
- **Finding:** Storage Accounts Without HTTPS
- **Count:** $storageInsecureCount accounts
- **Impact:** High
- **Action:** Enable 'Secure transfer required' on all storage accounts
"})

---

## 🔧 Operational Findings

$(if ($backupIssueCount -gt 0) {
"### Backup Coverage
- **Finding:** VMs Without Backup
- **Impact:** High
- **Details:** $backupIssueCount of $($allVMs.Count) VMs lack backup protection
- **Risk:** Data loss risk
- **Action:** Enable Azure Backup for all production VMs immediately
"})

$(if ($monitoringIssueCount -gt 0) {
"### Monitoring Coverage
- **Finding:** VMs Without Monitoring
- **Count:** $monitoringIssueCount+ VMs
- **Impact:** Medium
- **Action:** Deploy Azure Monitor agents
"})

---

## 📋 Implementation Roadmap

### Phase 1: Quick Wins (Week 1)
**Time Required:** 2-4 hours  
**Savings:** `$$quickWinSavings/month

1. Delete unattached disks older than 30 days
2. Remove all unused public IP addresses
3. Deallocate stopped VMs
4. Document changes for audit trail

### Phase 2: Security Remediation (Week 2)
**Time Required:** 4-6 hours  
**Risk Mitigation:** Critical

1. Fix NSG rules exposing sensitive ports
2. Enable HTTPS on all storage accounts
3. Configure VM backups
4. Enable monitoring agents

### Phase 3: Optimization (Week 3-4)
**Time Required:** 8-12 hours  
**Savings:** `$$ahbSavings/month

1. Enable Azure Hybrid Benefit
2. Implement VM right-sizing
3. Configure auto-shutdown policies
4. Set up cost alerts

---

## 💵 Return on Investment

- **Implementation Cost:** ~`$1,500 (10 hours professional services)
- **Monthly Savings:** `$$totalMonthlySavings
- **Annual Savings:** `$$totalAnnualSavings
- **Payback Period:** $paybackMonths months
- **3-Year Net Benefit:** `$$threeYearBenefit

---

## ✅ Recommendations

### Immediate Actions (This Week)
1. Approve and implement all quick wins
2. Schedule security remediation work
3. Enable VM backup for all unprotected VMs
4. Set up cost alerts at 80% and 100% of budget

### Short-Term (Next 30 Days)
1. Complete security remediation
2. Implement Azure Hybrid Benefit
3. Deploy monitoring across all resources
4. Document disaster recovery procedures

### Long-Term (Next Quarter)
1. Implement disaster recovery solution
2. Evaluate reserved instances
3. Consider PaaS migration for applicable workloads
4. Schedule quarterly optimization reviews

---

## 📎 Attachments

The following CSV files contain detailed information:
- **Unattached-Disks.csv** - All disks to be deleted
- **Unused-PublicIPs.csv** - IP addresses to remove
- **Stopped-VMs.csv** - VMs to deallocate
- **Azure-HybridBenefit.csv** - VMs eligible for AHB
- **VMs-Without-Backup.csv** - VMs requiring backup
- **Risky-NSG-Rules.csv** - Security rules to fix
- **Insecure-Storage.csv** - Storage accounts to secure

---

*Assessment Generated: $(Get-Date -Format "yyyy-MM-dd HH:mm")*  
*Next Review Recommended: $(Get-Date (Get-Date).AddMonths(3) -Format "yyyy-MM-dd")*
"@

# Save the report
$reportContent | Out-File "$clientOutputPath/Master-Assessment-Report.md"

# Create a summary JSON with simple values
$summaryData = @{
    ClientName = $ClientName
    AssessmentDate = Get-Date -Format "yyyy-MM-dd HH:mm"
    Subscription = (Get-AzContext).Subscription.Name
    TotalMonthlySavings = $totalMonthlySavings
    TotalAnnualSavings = $totalAnnualSavings
    UnattachedDisks = @{
        Count = $diskCount
        TotalGB = $diskTotalGB
        MonthlyCost = $diskCost
    }
    UnusedIPs = @{
        Count = $ipCount
        MonthlyCost = $ipCost
    }
    StoppedVMs = @{
        Count = $vmCount
        MonthlyCost = $vmCost
    }
    AzureHybridBenefit = @{
        Count = $ahbCount
        MonthlySavings = $ahbSavings
    }
    SecurityIssues = @{
        BackupGaps = $backupIssueCount
        RiskyNSGRules = $nsgRuleCount
        InsecureStorage = $storageInsecureCount
    }
}

$summaryData | ConvertTo-Json -Depth 3 | Out-File "$clientOutputPath/summary.json"

#endregion

#region CREATE ZIP FILE

Write-Host "Creating zip archive..." -ForegroundColor Gray

$zipPath = "$baseOutputPath/${ClientName}-Assessment-$timestamp.zip"

if (Get-Command Compress-Archive -ErrorAction SilentlyContinue) {
    Compress-Archive -Path "$clientOutputPath/*" -DestinationPath $zipPath -Force
} else {
    Add-Type -Assembly System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::CreateFromDirectory($clientOutputPath, $zipPath)
}

#endregion

# Display summary
Write-Host ""
Write-Host "╔══════════════════════════════════════════════════════╗" -ForegroundColor Green
Write-Host "║                 ASSESSMENT COMPLETE                    ║" -ForegroundColor Green
Write-Host "╚══════════════════════════════════════════════════════╝" -ForegroundColor Green
Write-Host ""
Write-Host "📊 FINDINGS SUMMARY:" -ForegroundColor Cyan
Write-Host "   Monthly Savings: `$$totalMonthlySavings" -ForegroundColor Green
Write-Host "   Annual Savings:  `$$totalAnnualSavings" -ForegroundColor Green
Write-Host "   Critical Issues: $criticalIssuesCount" -ForegroundColor $(if ($criticalIssuesCount -gt 0) { 'Yellow' } else { 'Green' })
Write-Host ""
Write-Host "📦 ZIP FILE READY:" -ForegroundColor Cyan
Write-Host "   $zipPath" -ForegroundColor Yellow
Write-Host ""
Write-Host "💾 TO DOWNLOAD:" -ForegroundColor Cyan
Write-Host ""
Write-Host "   Copy and run this command:" -ForegroundColor White
Write-Host "   download '$zipPath'" -ForegroundColor Green
Write-Host ""
Write-Host "✅ All reports packaged and ready!" -ForegroundColor Green

# Output download command for easy copying
Write-Output "download '$zipPath'"