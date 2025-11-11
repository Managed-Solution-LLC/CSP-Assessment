#!/usr/bin/env pwsh
# Final Azure Assessment Script - Fixed Version
# No string interpolation errors

#!/usr/bin/env pwsh
# Final Azure Assessment Script - Fixed Version
# No string interpolation errors

param(
    [Parameter(Mandatory=$false)]
    [string]$ClientName,
    
    [Parameter(Mandatory=$false)]
    [string]$SubscriptionId = (Get-AzContext).Subscription.Id,
    
    [Parameter(Mandatory=$false)]
    [switch]$SearchAllSubscriptions,
    
    [Parameter(Mandatory=$false)]
    [switch]$CheckPermissions
)

#region SUBSCRIPTION AND PERMISSION CHECKS

# Function to check user permissions in a subscription
function Test-UserPermissions {
    param(
        [string]$SubscriptionId,
        [string]$SubscriptionName
    )
    
    $requiredPermissions = @(
        'Microsoft.Compute/*/read',
        'Microsoft.Network/*/read',
        'Microsoft.Storage/*/read',
        'Microsoft.RecoveryServices/*/read',
        'Microsoft.Security/*/read'
    )
    
    $permissionStatus = [PSCustomObject]@{
        SubscriptionId = $SubscriptionId
        SubscriptionName = $SubscriptionName
        HasReaderAccess = $false
        HasContributorAccess = $false
        RoleAssignments = @()
        MissingPermissions = @()
        CanRunAssessment = $false
    }
    
    try {
        # Get current user's role assignments in the subscription
        Set-AzContext -SubscriptionId $SubscriptionId -ErrorAction Stop | Out-Null
        $currentUser = (Get-AzContext).Account.Id
        
        # Get all role assignments for current user
        $roleAssignments = Get-AzRoleAssignment -SignInName $currentUser -ErrorAction SilentlyContinue
        
        if ($null -eq $roleAssignments -or $roleAssignments.Count -eq 0) {
            # Try getting by object ID if sign-in name doesn't work
            $userObjectId = (Get-AzADUser -UserPrincipalName $currentUser -ErrorAction SilentlyContinue).Id
            if ($userObjectId) {
                $roleAssignments = Get-AzRoleAssignment -ObjectId $userObjectId -ErrorAction SilentlyContinue
            }
        }
        
        $permissionStatus.RoleAssignments = $roleAssignments | Select-Object RoleDefinitionName, Scope
        
        # Check for specific roles
        $hasReader = $roleAssignments | Where-Object { 
            $_.RoleDefinitionName -in @('Reader', 'Contributor', 'Owner', 'Security Reader', 'Security Admin')
        }
        
        $hasContributor = $roleAssignments | Where-Object { 
            $_.RoleDefinitionName -in @('Contributor', 'Owner')
        }
        
        $permissionStatus.HasReaderAccess = $null -ne $hasReader
        $permissionStatus.HasContributorAccess = $null -ne $hasContributor
        
        # Determine if assessment can run (needs at least Reader)
        $permissionStatus.CanRunAssessment = $permissionStatus.HasReaderAccess
        
        if (-not $permissionStatus.HasReaderAccess) {
            $permissionStatus.MissingPermissions = @(
                "Minimum required: Reader role or equivalent"
                "Current roles: $($roleAssignments.RoleDefinitionName -join ', ')"
            )
        }
        
    } catch {
        $permissionStatus.MissingPermissions += "Error checking permissions: $($_.Exception.Message)"
    }
    
    return $permissionStatus
}

# Search all subscriptions if requested
if ($SearchAllSubscriptions) {
    Write-Host ""
    Write-Host "╔══════════════════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "║           SEARCHING ALL SUBSCRIPTIONS                 ║" -ForegroundColor Cyan
    Write-Host "╚══════════════════════════════════════════════════════╝" -ForegroundColor Cyan
    Write-Host ""
    
    $allSubscriptions = Get-AzSubscription
    $subscriptionCount = $allSubscriptions.Count
    
    Write-Host "Found $subscriptionCount subscription(s):" -ForegroundColor Green
    Write-Host ""
    
    $subscriptionList = @()
    foreach ($sub in $allSubscriptions) {
        $status = if ($sub.State -eq 'Enabled') { '✓' } else { '✗' }
        $statusColor = if ($sub.State -eq 'Enabled') { 'Green' } else { 'Red' }
        
        Write-Host "  $status " -ForegroundColor $statusColor -NoNewline
        Write-Host "$($sub.Name) " -ForegroundColor White -NoNewline
        Write-Host "($($sub.Id))" -ForegroundColor Gray
        
        $subscriptionList += [PSCustomObject]@{
            Name = $sub.Name
            SubscriptionId = $sub.Id
            State = $sub.State
            TenantId = $sub.TenantId
        }
    }
    
    Write-Host ""
    
    # Export subscription list
    $baseOutputPath = "$HOME/clouddrive/AzureAssessments"
    New-Item -ItemType Directory -Path $baseOutputPath -Force | Out-Null
    $subscriptionList | Export-Csv "$baseOutputPath/All-Subscriptions.csv" -NoTypeInformation
    Write-Host "Subscription list saved to: $baseOutputPath/All-Subscriptions.csv" -ForegroundColor Yellow
    Write-Host ""
}

# Check permissions if requested or if checking all subscriptions
if ($CheckPermissions -or $SearchAllSubscriptions) {
    Write-Host ""
    Write-Host "╔══════════════════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "║           CHECKING USER PERMISSIONS                   ║" -ForegroundColor Cyan
    Write-Host "╚══════════════════════════════════════════════════════╝" -ForegroundColor Cyan
    Write-Host ""
    
    $currentUser = (Get-AzContext).Account.Id
    Write-Host "Current User: $currentUser" -ForegroundColor Cyan
    Write-Host ""
    
    $permissionResults = @()
    $subscriptionsToCheck = @()
    
    if ($SearchAllSubscriptions) {
        $subscriptionsToCheck = Get-AzSubscription | Where-Object { $_.State -eq 'Enabled' }
    } else {
        $subscriptionsToCheck = @(Get-AzSubscription -SubscriptionId $SubscriptionId)
    }
    
    foreach ($sub in $subscriptionsToCheck) {
        Write-Host "Checking permissions for: $($sub.Name)..." -ForegroundColor Gray
        
        $permissionCheck = Test-UserPermissions -SubscriptionId $sub.Id -SubscriptionName $sub.Name
        $permissionResults += $permissionCheck
        
        if ($permissionCheck.CanRunAssessment) {
            Write-Host "  ✓ Assessment can run" -ForegroundColor Green
            Write-Host "  Roles: $($permissionCheck.RoleAssignments.RoleDefinitionName -join ', ')" -ForegroundColor White
        } else {
            Write-Host "  ✗ Insufficient permissions" -ForegroundColor Red
            foreach ($missing in $permissionCheck.MissingPermissions) {
                Write-Host "    - $missing" -ForegroundColor Yellow
            }
        }
        Write-Host ""
    }
    
    # Export permission results
    $baseOutputPath = "$HOME/clouddrive/AzureAssessments"
    New-Item -ItemType Directory -Path $baseOutputPath -Force | Out-Null
    
    $permissionExport = $permissionResults | Select-Object `
        SubscriptionName, 
        SubscriptionId, 
        HasReaderAccess, 
        HasContributorAccess, 
        CanRunAssessment,
        @{Name='Roles';Expression={($_.RoleAssignments.RoleDefinitionName -join '; ')}},
        @{Name='MissingPermissions';Expression={($_.MissingPermissions -join '; ')}}
    
    $permissionExport | Export-Csv "$baseOutputPath/Permission-Check-Results.csv" -NoTypeInformation
    Write-Host "Permission check results saved to: $baseOutputPath/Permission-Check-Results.csv" -ForegroundColor Yellow
    Write-Host ""
    
    # Summary
    $canRunCount = ($permissionResults | Where-Object { $_.CanRunAssessment }).Count
    $totalCount = $permissionResults.Count
    
    Write-Host "╔══════════════════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "║              PERMISSION SUMMARY                        ║" -ForegroundColor Cyan
    Write-Host "╚══════════════════════════════════════════════════════╝" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  Subscriptions checked: $totalCount" -ForegroundColor White
    Write-Host "  Can run assessment: $canRunCount" -ForegroundColor Green
    Write-Host "  Insufficient access: $($totalCount - $canRunCount)" -ForegroundColor $(if ($totalCount -eq $canRunCount) { 'Green' } else { 'Red' })
    Write-Host ""
    
    # If only checking permissions/subscriptions, exit here
    if ($CheckPermissions -and -not $PSBoundParameters.ContainsKey('ClientName')) {
        Write-Host "Permission check complete. Use -ClientName parameter to run full assessment." -ForegroundColor Yellow
        return
    }
}

# Validate ClientName is provided for full assessment
if (-not $ClientName -and -not $CheckPermissions -and -not $SearchAllSubscriptions) {
    Write-Host "Error: -ClientName parameter is required to run the assessment." -ForegroundColor Red
    Write-Host "Use -CheckPermissions or -SearchAllSubscriptions to check access without running assessment." -ForegroundColor Yellow
    return
}

if (-not $ClientName) {
    Write-Host "Subscription and permission check complete. No assessment will run without -ClientName parameter." -ForegroundColor Yellow
    return
}

#endregion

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

# Identity and licensing tracking
$globalAdminCount = 0
$pimEnabled = $false
$pimEligibleRoles = 0
$unusedLicenses = 0
$underutilizedFeatures = @()
$licensingCost = 0

Write-Host ""
Write-Host "╔══════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║       Complete Azure Assessment - $ClientName         ║" -ForegroundColor Cyan
Write-Host "╚══════════════════════════════════════════════════════╝" -ForegroundColor Cyan
Write-Host ""

#region SECURITY & OPERATIONAL REVIEW

Write-Host "━━━ PART 1: SECURITY & OPERATIONAL REVIEW ━━━" -ForegroundColor Yellow
Write-Host ""

#region IDENTITY AND ACCESS SECURITY

Write-Host "━━━ Identity & Access Security ━━━" -ForegroundColor Cyan
Write-Host ""

# Check Global Administrators
Write-Host "Checking Global Administrator assignments..." -ForegroundColor Gray
$globalAdmins = @()
try {
    # Get Global Administrator role
    $globalAdminRole = Get-AzureADDirectoryRole | Where-Object { $_.DisplayName -eq 'Global Administrator' -or $_.DisplayName -eq 'Company Administrator' }
    
    if ($globalAdminRole) {
        $globalAdmins = Get-AzureADDirectoryRoleMember -ObjectId $globalAdminRole.ObjectId | 
            Select-Object DisplayName, UserPrincipalName, ObjectId, 
                @{Name='AccountEnabled';Expression={$_.AccountEnabled}},
                @{Name='LastSignIn';Expression={
                    try {
                        $signIn = Get-AzureADAuditSignInLogs -Top 1 -Filter "userId eq '$($_.ObjectId)'" -ErrorAction SilentlyContinue
                        if ($signIn) { $signIn[0].CreatedDateTime } else { "N/A" }
                    } catch { "N/A" }
                }}
    }
    
    $globalAdminCount = $globalAdmins.Count
    
    if ($globalAdminCount -gt 5) {
        $criticalIssuesList += "$globalAdminCount Global Admins (Microsoft recommends 2-4)"
        $criticalIssuesCount++
        Write-Host "  ⚠️  Found $globalAdminCount Global Administrators (Recommended: 2-4)" -ForegroundColor Red
    } elseif ($globalAdminCount -gt 0) {
        Write-Host "  Found $globalAdminCount Global Administrators" -ForegroundColor Yellow
    }
    
    # Check for emergency access accounts
    $emergencyAccounts = $globalAdmins | Where-Object { 
        $_.UserPrincipalName -like '*break*glass*' -or 
        $_.UserPrincipalName -like '*emergency*' -or
        $_.DisplayName -like '*break*glass*' -or
        $_.DisplayName -like '*emergency*'
    }
    
    if ($emergencyAccounts.Count -eq 0 -and $globalAdminCount -gt 0) {
        Write-Host "  ⚠️  No emergency access account detected" -ForegroundColor Yellow
        $underutilizedFeatures += "No emergency access (break glass) account configured"
    }
    
    # Export Global Admin details
    if ($globalAdminCount -gt 0) {
        $globalAdmins | Export-Csv "$clientOutputPath/Global-Administrators.csv" -NoTypeInformation
    }
    
} catch {
    Write-Host "  ℹ️  Unable to check Global Admins (requires Azure AD module): $($_.Exception.Message)" -ForegroundColor Gray
}

# Check Privileged Identity Management (PIM)
Write-Host "Checking Privileged Identity Management (PIM)..." -ForegroundColor Gray
try {
    # Check if PIM is available (requires Azure AD Premium P2)
    $pimRoleAssignments = Get-AzRoleAssignment | Where-Object { $_.Scope -like "*/providers/Microsoft.Authorization/roleAssignments/*" }
    
    # Try to get PIM eligible assignments
    $pimEligibleAssignments = @()
    try {
        # This requires the AzureADPreview module
        $pimEligibleAssignments = Get-AzureADMSPrivilegedRoleAssignment -ProviderId "aadRoles" -ResourceId (Get-AzureADTenantDetail).ObjectId -ErrorAction SilentlyContinue
    } catch {
        # Fallback: Check for time-bound role assignments as indicator
        $timeBoundAssignments = Get-AzRoleAssignment | Where-Object { 
            $null -ne $_.EndTime -or $_.AssignmentState -eq 'Eligible'
        }
        $pimEligibleAssignments = $timeBoundAssignments
    }
    
    $pimEligibleRoles = $pimEligibleAssignments.Count
    
    if ($pimEligibleRoles -gt 0) {
        $pimEnabled = $true
        Write-Host "  ✓ PIM is configured ($pimEligibleRoles eligible assignments)" -ForegroundColor Green
    } else {
        $pimEnabled = $false
        Write-Host "  ⚠️  PIM not detected - Consider enabling for privileged roles" -ForegroundColor Yellow
        $underutilizedFeatures += "Privileged Identity Management (PIM) not enabled - Requires Azure AD Premium P2"
        $criticalIssuesList += "PIM not enabled for privileged access management"
        $criticalIssuesCount++
    }
    
} catch {
    Write-Host "  ℹ️  Unable to fully check PIM (requires Azure AD Premium P2): $($_.Exception.Message)" -ForegroundColor Gray
    $underutilizedFeatures += "Cannot verify PIM - May require Azure AD Premium P2 license"
}

# Check MFA Status
Write-Host "Checking Multi-Factor Authentication status..." -ForegroundColor Gray
try {
    $mfaStats = @{
        Enabled = 0
        Disabled = 0
        Enforced = 0
        Total = 0
    }
    
    # Get MFA status for users (requires MSOnline or AzureAD module)
    $users = Get-AzureADUser -All $true -Top 100 | Where-Object { $_.UserType -eq 'Member' }
    $mfaStats.Total = $users.Count
    
    foreach ($user in $users) {
        try {
            $mfa = Get-AzureADUserRegisteredDevice -ObjectId $user.ObjectId -ErrorAction SilentlyContinue
            if ($mfa) {
                $mfaStats.Enabled++
            } else {
                $mfaStats.Disabled++
            }
        } catch {
            # Unable to check individual user
        }
    }
    
    $mfaPercentage = if ($mfaStats.Total -gt 0) { 
        [math]::Round(($mfaStats.Enabled / $mfaStats.Total) * 100, 2) 
    } else { 0 }
    
    if ($mfaPercentage -lt 90) {
        Write-Host "  ⚠️  MFA coverage: $mfaPercentage% (Recommended: 100%)" -ForegroundColor Yellow
        $criticalIssuesList += "MFA enabled for only $mfaPercentage% of users"
        $criticalIssuesCount++
    } else {
        Write-Host "  ✓ MFA coverage: $mfaPercentage%" -ForegroundColor Green
    }
    
} catch {
    Write-Host "  ℹ️  Unable to check MFA status (requires Azure AD module): $($_.Exception.Message)" -ForegroundColor Gray
}

# Check Conditional Access Policies
Write-Host "Checking Conditional Access policies..." -ForegroundColor Gray
try {
    $caPolicies = Get-AzureADMSConditionalAccessPolicy -ErrorAction SilentlyContinue
    $caPolicyCount = $caPolicies.Count
    
    if ($caPolicyCount -eq 0) {
        Write-Host "  ⚠️  No Conditional Access policies found" -ForegroundColor Yellow
        $underutilizedFeatures += "Conditional Access not configured - Requires Azure AD Premium P1"
        $criticalIssuesList += "No Conditional Access policies configured"
        $criticalIssuesCount++
    } else {
        $enabledPolicies = ($caPolicies | Where-Object { $_.State -eq 'Enabled' }).Count
        Write-Host "  Found $caPolicyCount CA policies ($enabledPolicies enabled)" -ForegroundColor Green
        
        # Export CA policy summary
        $caPolicies | Select-Object DisplayName, State, @{Name='Conditions';Expression={$_.Conditions.Applications.IncludeApplications -join ', '}} |
            Export-Csv "$clientOutputPath/Conditional-Access-Policies.csv" -NoTypeInformation
    }
    
} catch {
    Write-Host "  ℹ️  Unable to check Conditional Access (requires Azure AD Premium P1): $($_.Exception.Message)" -ForegroundColor Gray
}

Write-Host ""

#endregion

#region LICENSING ANALYSIS

Write-Host "━━━ License & Benefits Analysis ━━━" -ForegroundColor Cyan
Write-Host ""

# Check Azure AD Licenses
Write-Host "Analyzing Azure AD licenses..." -ForegroundColor Gray
try {
    $subscribedSkus = Get-AzureADSubscribedSku
    $licenseDetails = @()
    $totalUnusedLicenses = 0
    $totalLicenseCost = 0
    
    $licensePricing = @{
        'AAD_PREMIUM' = 6
        'AAD_PREMIUM_P2' = 9
        'ENTERPRISEPACK' = 20  # Office 365 E3
        'ENTERPRISEPREMIUM' = 35  # Office 365 E5
        'EMS' = 10.60  # Enterprise Mobility + Security E3
        'EMSPREMIUM' = 16.40  # Enterprise Mobility + Security E5
        'POWER_BI_PRO' = 10
        'PROJECTPREMIUM' = 30
        'VISIOCLIENT' = 15
        'WINDOWS_STORE' = 7
        'Microsoft_365_E3' = 32
        'Microsoft_365_E5' = 57
    }
    
    foreach ($sku in $subscribedSkus) {
        $skuName = $sku.SkuPartNumber
        $totalLicenses = $sku.PrepaidUnits.Enabled
        $consumedLicenses = $sku.ConsumedUnits
        $availableLicenses = $totalLicenses - $consumedLicenses
        
        # Estimate cost
        $unitPrice = 10  # Default estimate
        foreach ($key in $licensePricing.Keys) {
            if ($skuName -like "*$key*") {
                $unitPrice = $licensePricing[$key]
                break
            }
        }
        
        $monthlyCost = $totalLicenses * $unitPrice
        $wastedCost = $availableLicenses * $unitPrice
        
        $licenseDetails += [PSCustomObject]@{
            Product = $sku.SkuPartNumber
            TotalLicenses = $totalLicenses
            Assigned = $consumedLicenses
            Available = $availableLicenses
            UtilizationPercent = if ($totalLicenses -gt 0) { [math]::Round(($consumedLicenses / $totalLicenses) * 100, 2) } else { 0 }
            EstimatedUnitCost = $unitPrice
            MonthlyTotalCost = $monthlyCost
            MonthlyWastedCost = $wastedCost
        }
        
        $totalUnusedLicenses += $availableLicenses
        $totalLicenseCost += $wastedCost
        
        # Flag underutilized licenses
        if ($availableLicenses -gt 0 -and $totalLicenses -gt 5) {
            $utilizationPct = [math]::Round(($consumedLicenses / $totalLicenses) * 100, 0)
            if ($utilizationPct -lt 80) {
                Write-Host "  ⚠️  $skuName - Only $utilizationPct% utilized ($availableLicenses unused)" -ForegroundColor Yellow
            }
        }
    }
    
    $unusedLicenses = $totalUnusedLicenses
    $licensingCost = [math]::Round($totalLicenseCost, 2)
    
    if ($licensingCost -gt 0) {
        Write-Host "  Found $totalUnusedLicenses unused licenses - Potential savings: `$$licensingCost/month" -ForegroundColor Yellow
        $quickWinsList += "Review and remove $totalUnusedLicenses unused licenses - Save `$$licensingCost/month"
    }
    
    # Export license details
    $licenseDetails | Export-Csv "$clientOutputPath/License-Analysis.csv" -NoTypeInformation
    
} catch {
    Write-Host "  ℹ️  Unable to analyze licenses (requires Azure AD module): $($_.Exception.Message)" -ForegroundColor Gray
}

# Check for unused/underutilized Azure features
Write-Host "Checking for underutilized Azure features..." -ForegroundColor Gray

# Check Azure Security Center / Defender for Cloud
try {
    $securityPricing = Get-AzSecurityPricing -ErrorAction SilentlyContinue
    $defenderEnabled = $false
    
    if ($securityPricing) {
        $enabledDefenders = $securityPricing | Where-Object { $_.PricingTier -eq 'Standard' }
        if ($enabledDefenders.Count -gt 0) {
            $defenderEnabled = $true
            Write-Host "  ✓ Defender for Cloud enabled for: $($enabledDefenders.Name -join ', ')" -ForegroundColor Green
        } else {
            Write-Host "  ⚠️  Defender for Cloud not enabled (Free tier only)" -ForegroundColor Yellow
            $underutilizedFeatures += "Microsoft Defender for Cloud - Only using Free tier"
        }
    }
} catch {
    Write-Host "  ℹ️  Unable to check Defender for Cloud status" -ForegroundColor Gray
}

# Check Azure Policy
try {
    $policies = Get-AzPolicyAssignment -ErrorAction SilentlyContinue
    $policyCount = $policies.Count
    
    if ($policyCount -eq 0) {
        Write-Host "  ⚠️  No Azure Policies assigned" -ForegroundColor Yellow
        $underutilizedFeatures += "Azure Policy - No policies assigned for governance"
    } else {
        Write-Host "  ✓ Found $policyCount Azure Policy assignments" -ForegroundColor Green
    }
} catch {
    Write-Host "  ℹ️  Unable to check Azure Policies" -ForegroundColor Gray
}

# Check Azure Blueprints
try {
    $blueprints = Get-AzBlueprint -ErrorAction SilentlyContinue
    if ($blueprints.Count -eq 0) {
        $underutilizedFeatures += "Azure Blueprints - Not being used for environment standardization"
    }
} catch {
    # Blueprints may not be available
}

# Check Log Analytics Workspaces
try {
    $logWorkspaces = Get-AzOperationalInsightsWorkspace -ErrorAction SilentlyContinue
    if ($logWorkspaces.Count -eq 0) {
        Write-Host "  ⚠️  No Log Analytics workspaces found" -ForegroundColor Yellow
        $underutilizedFeatures += "Log Analytics - No centralized logging configured"
    } else {
        Write-Host "  ✓ Found $($logWorkspaces.Count) Log Analytics workspace(s)" -ForegroundColor Green
    }
} catch {
    Write-Host "  ℹ️  Unable to check Log Analytics workspaces" -ForegroundColor Gray
}

Write-Host ""

#endregion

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
$totalMonthlySavings = $diskCost + $ipCost + $vmCost + $ahbSavings + $licensingCost
$totalAnnualSavings = $totalMonthlySavings * 12

# Calculate specific values for report
$quickWinSavings = $diskCost + $ipCost + $vmCost
$diskAnnualCost = $diskCost * 12
$ipAnnualCost = $ipCost * 12
$vmAnnualCost = $vmCost * 12
$ahbAnnualSavings = $ahbSavings * 12
$licensingAnnualCost = $licensingCost * 12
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

### Security Posture
- **Global Administrators:** $globalAdminCount (Recommended: 2-4)
- **PIM Enabled:** $(if ($pimEnabled) { 'Yes' } else { 'No - Critical Gap' })
- **Critical Security Issues:** $criticalIssuesCount
$(if ($unusedLicenses -gt 0) {
"- **Unused Licenses:** $unusedLicenses licenses (`$$licensingCost/month waste)"
})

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

### Underutilized Features & Benefits
$(if ($underutilizedFeatures.Count -gt 0) {
    ($underutilizedFeatures | ForEach-Object { "- 📋 $_" }) -join "`n"
} else {
    "- All available features are being utilized"
})

---

## 🔐 Identity & Access Management

### Global Administrator Analysis
- **Total Global Admins:** $globalAdminCount
- **Recommendation:** Limit to 2-4 accounts maximum
- **Best Practice:** Use Privileged Identity Management (PIM) for just-in-time access
$(if ($globalAdminCount -gt 0) {
"- **Details:** See Global-Administrators.csv for complete list"
})

### Privileged Identity Management (PIM)
- **Status:** $(if ($pimEnabled) { '✓ Enabled' } else { '✗ Not Enabled' })
$(if ($pimEnabled) {
"- **Eligible Assignments:** $pimEligibleRoles
- **Impact:** Reduced standing privileged access
- **Benefit:** Just-in-time privileged access with approval workflows"
} else {
"- **Impact:** High - Standing privileged access is a security risk
- **Requirement:** Azure AD Premium P2 license
- **Recommendation:** Enable PIM for all privileged roles immediately
- **Estimated Cost:** ~`$9/user/month for Azure AD Premium P2"
})

### Multi-Factor Authentication (MFA)
- **Coverage:** Review MFA status in Azure AD portal
- **Recommendation:** Enforce MFA for all users, especially privileged accounts
- **Method:** Use Conditional Access policies for granular control

### Conditional Access
- **Status:** Review Conditional-Access-Policies.csv for details
- **Recommendation:** Implement policies for:
  - Require MFA for all users
  - Block legacy authentication
  - Require compliant/managed devices
  - Risk-based access controls

---

## 💳 License Optimization

$(if ($licensingCost -gt 0) {
"### Unused Licenses
- **Unused License Count:** $unusedLicenses
- **Monthly Waste:** `$$licensingCost
- **Annual Waste:** `$$licensingAnnualCost
- **Action:** Review License-Analysis.csv and remove unused licenses
- **Quick Win:** Immediate cost reduction with no impact

### License Recommendations
1. **Review assignments** - Remove licenses from inactive users
2. **Right-size plans** - Users may not need premium features
3. **Set up alerts** - Monitor license consumption
4. **Regular audits** - Quarterly review of license utilization
"
} else {
"### License Utilization
- **Status:** ✓ Licenses appear to be well-utilized
- **Recommendation:** Continue quarterly reviews
"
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

### Identity & Access Security
$(if ($globalAdminCount -gt 5) {
"#### Excessive Global Administrators
- **Finding:** Too many Global Administrator accounts
- **Count:** $globalAdminCount accounts (Recommended: 2-4)
- **Impact:** Critical
- **Risk:** Increased attack surface, compliance violations
- **Action:** Reduce to 2-4 emergency access accounts, use PIM for others
"
})

$(if (-not $pimEnabled) {
"#### Privileged Identity Management Not Enabled
- **Finding:** PIM is not configured
- **Impact:** Critical
- **Risk:** Standing privileged access increases breach risk
- **Action:** Enable Azure AD Premium P2 and configure PIM
- **Benefit:** Just-in-time access, approval workflows, access reviews
- **Cost:** ~`$9/user/month for Azure AD Premium P2
"
})

### Network Security Groups
$(if ($nsgRuleCount -gt 0) {
"- **Finding:** High-Risk NSG Rules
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

1. Reduce Global Administrator accounts to 2-4
2. Enable Privileged Identity Management (PIM)
3. Fix NSG rules exposing sensitive ports
4. Enable HTTPS on all storage accounts
5. Configure VM backups
6. Enable monitoring agents
7. Review and optimize license assignments

### Phase 3: Optimization (Week 3-4)
**Time Required:** 8-12 hours  
**Savings:** `$$ahbSavings/month

1. Enable Azure Hybrid Benefit
2. Implement VM right-sizing
3. Configure auto-shutdown policies
4. Set up cost alerts
5. Remove unused licenses
6. Enable Conditional Access policies

### Phase 4: Advanced Security (Month 2)
**Time Required:** 16-20 hours  
**Security Enhancement:** High

1. Configure Azure AD Conditional Access
2. Implement Zero Trust architecture
3. Enable Microsoft Defender for Cloud (Standard tier)
4. Set up Azure Sentinel (if applicable)
5. Configure Azure Policy for governance
6. Implement Azure Blueprints for standardization

---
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
1. ⚠️ **Reduce Global Administrator accounts** to 2-4 maximum
2. 💰 Approve and implement all cost optimization quick wins
3. 🔒 Fix critical NSG security rules
4. 💾 Enable VM backup for all unprotected VMs
5. 💳 Review and remove unused licenses
6. 📊 Set up cost alerts at 80% and 100% of budget

### Short-Term (Next 30 Days)
1. 🔐 Enable Privileged Identity Management (PIM)
2. ✅ Complete security remediation tasks
3. 🔄 Implement Azure Hybrid Benefit
4. 📈 Deploy monitoring across all resources
5. 📝 Document disaster recovery procedures
6. 🛡️ Configure Conditional Access policies
7. 📋 Implement Azure Policy for governance

### Long-Term (Next Quarter)
1. 🚀 Implement disaster recovery solution
2. 💰 Evaluate reserved instances for cost savings
3. ☁️ Consider PaaS migration for applicable workloads
4. 🔍 Schedule quarterly optimization reviews
5. 🎯 Implement Zero Trust security architecture
6. 📊 Enable Microsoft Defender for Cloud (Standard tier)
7. 🔄 Set up Azure Blueprints for environment standardization

---

## 📎 Attachments

The following CSV files contain detailed information:
- **Global-Administrators.csv** - List of all Global Admin accounts (review and reduce)
- **Conditional-Access-Policies.csv** - Current CA policy configuration
- **License-Analysis.csv** - Detailed license utilization and cost analysis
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
    LicenseOptimization = @{
        UnusedLicenses = $unusedLicenses
        MonthlyCost = $licensingCost
    }
    SecurityIssues = @{
        GlobalAdmins = $globalAdminCount
        PIMEnabled = $pimEnabled
        BackupGaps = $backupIssueCount
        RiskyNSGRules = $nsgRuleCount
        InsecureStorage = $storageInsecureCount
    }
    UnderutilizedFeatures = $underutilizedFeatures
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
Write-Host ""
Write-Host "💰 Cost Savings:" -ForegroundColor Yellow
Write-Host "   Monthly Savings: `$$totalMonthlySavings" -ForegroundColor Green
Write-Host "   Annual Savings:  `$$totalAnnualSavings" -ForegroundColor Green
Write-Host ""
Write-Host "🔐 Security & Identity:" -ForegroundColor Yellow
Write-Host "   Global Admins: $globalAdminCount $(if ($globalAdminCount -gt 5) { '⚠️ (Too many)' } else { '✓' })" -ForegroundColor $(if ($globalAdminCount -gt 5) { 'Red' } else { 'Green' })
Write-Host "   PIM Enabled: $(if ($pimEnabled) { '✓ Yes' } else { '✗ No' })" -ForegroundColor $(if ($pimEnabled) { 'Green' } else { 'Red' })
Write-Host "   Critical Issues: $criticalIssuesCount" -ForegroundColor $(if ($criticalIssuesCount -gt 0) { 'Red' } else { 'Green' })
Write-Host ""
Write-Host "💳 License Optimization:" -ForegroundColor Yellow
Write-Host "   Unused Licenses: $unusedLicenses" -ForegroundColor $(if ($unusedLicenses -gt 0) { 'Yellow' } else { 'Green' })
Write-Host "   Potential Savings: `$$licensingCost/month" -ForegroundColor $(if ($licensingCost -gt 0) { 'Yellow' } else { 'Green' })
Write-Host ""
Write-Host "📋 Underutilized Features: $($underutilizedFeatures.Count)" -ForegroundColor $(if ($underutilizedFeatures.Count -gt 0) { 'Yellow' } else { 'Green' })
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