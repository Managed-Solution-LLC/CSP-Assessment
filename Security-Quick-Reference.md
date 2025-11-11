# Security Assessment Quick Reference

## Quick Start

### Prerequisites
```powershell
# Install required modules
Install-Module -Name Az -Force -AllowClobber
Install-Module -Name AzureAD -Force -AllowClobber
Install-Module -Name AzureADPreview -Force -AllowClobber

# Connect to Azure and Azure AD
Connect-AzAccount
Connect-AzureAD
```

### Run Full Assessment with Security Checks
```powershell
.\Complete-Azure-Assessment.ps1 -ClientName "YourClient"
```

## What Gets Checked

| Security Area | Critical Threshold | Recommendation |
|--------------|-------------------|----------------|
| **Global Admins** | >5 accounts | Keep 2-4 only |
| **PIM Status** | Not enabled | Enable with Azure AD P2 |
| **MFA Coverage** | <90% | Target 100% |
| **Conditional Access** | 0 policies | Minimum 5 core policies |
| **Unused Licenses** | >20% waste | Remove quarterly |
| **Defender for Cloud** | Free tier only | Enable Standard tier |
| **Azure Policy** | 0 assignments | Implement governance |
| **Log Analytics** | No workspaces | Centralize logging |

## Critical Security Findings

### 🚨 Red Alerts (Fix Immediately)
- [ ] More than 10 Global Administrators
- [ ] PIM not enabled
- [ ] No MFA enforcement
- [ ] NSG rules exposing ports to Internet
- [ ] No backups configured

### ⚠️ Yellow Warnings (Fix This Month)
- [ ] 5-10 Global Administrators
- [ ] MFA coverage 50-90%
- [ ] No Conditional Access policies
- [ ] Storage without HTTPS
- [ ] 20%+ unused licenses

### ✅ Green Status (Maintain)
- [ ] 2-4 Global Administrators
- [ ] PIM enabled and configured
- [ ] MFA >90% coverage
- [ ] Active Conditional Access policies
- [ ] License utilization >80%

## License Cost Calculator

| License Type | Monthly Cost | Use Case |
|-------------|--------------|----------|
| Azure AD Premium P1 | $6/user | Conditional Access, SSO |
| Azure AD Premium P2 | $9/user | PIM, Identity Protection |
| Microsoft 365 E3 | $32/user | Full productivity suite |
| Microsoft 365 E5 | $57/user | E3 + Advanced security |
| EMS E3 | $10.60/user | Device & app management |
| EMS E5 | $16.40/user | EMS E3 + Cloud App Security |

## Quick Wins Checklist

### Week 1 (2-4 hours)
- [ ] Review Global-Administrators.csv
- [ ] Reduce Global Admins to 2-4
- [ ] Enable MFA for all admins
- [ ] Fix critical NSG rules
- [ ] Remove unused licenses (check License-Analysis.csv)

### Week 2 (4-6 hours)
- [ ] Purchase Azure AD Premium P2 (if budget approved)
- [ ] Configure PIM for privileged roles
- [ ] Enable HTTPS on all storage accounts
- [ ] Configure VM backups
- [ ] Deploy monitoring agents

### Week 3-4 (8-12 hours)
- [ ] Configure Conditional Access policies
- [ ] Implement Azure Policy assignments
- [ ] Enable Defender for Cloud (Standard tier)
- [ ] Set up Log Analytics workspace
- [ ] Create emergency access ("break glass") account

## PIM Quick Setup

### Step 1: Verify Licensing
```powershell
Get-AzureADSubscribedSku | Where-Object {$_.SkuPartNumber -like "*PREMIUM*P2*"}
```

### Step 2: Enable PIM
1. Azure Portal → Azure AD → Privileged Identity Management
2. Discover privileged roles
3. Configure role settings (approval, duration, MFA)
4. Convert permanent assignments to eligible

### Step 3: Assign Eligible Roles
1. Select role (e.g., Global Administrator)
2. Add eligible assignment
3. Set max activation duration (4-8 hours)
4. Require approval if needed
5. Require MFA for activation

## Conditional Access Quick Policies

### Policy 1: Require MFA for All Users
- Users: All users
- Cloud apps: All apps
- Conditions: Any location
- Grant: Require MFA
- Session: Sign-in frequency 1 day

### Policy 2: Block Legacy Authentication
- Users: All users
- Cloud apps: All apps
- Conditions: Client apps = Other clients
- Grant: Block access

### Policy 3: Require Compliant Device
- Users: All users
- Cloud apps: Office 365
- Conditions: Any device
- Grant: Require compliant device OR domain-joined

### Policy 4: Admin Protection
- Users: Directory role = Global Administrator
- Cloud apps: All apps
- Conditions: Any location
- Grant: Require MFA + Trusted device

### Policy 5: High-Risk Sign-ins
- Users: All users
- Cloud apps: All apps
- Conditions: Sign-in risk = High
- Grant: Block OR Require MFA + password change

## Emergency Access Account Setup

### Create Break Glass Account
```powershell
# Create cloud-only account (don't sync from on-prem)
New-AzureADUser -DisplayName "Emergency Access Admin 1" `
    -UserPrincipalName "emergencyadmin1@yourdomain.com" `
    -AccountEnabled $true `
    -PasswordNeverExpires $true `
    -PasswordPolicies DisablePasswordExpiration

# Assign Global Administrator
$role = Get-AzureADDirectoryRole | Where-Object {$_.DisplayName -eq "Global Administrator"}
Add-AzureADDirectoryRoleMember -ObjectId $role.ObjectId -RefObjectId (Get-AzureADUser -ObjectId "emergencyadmin1@yourdomain.com").ObjectId
```

### Secure the Account
- [ ] Use complex 20+ character password
- [ ] Store credentials in sealed envelope in safe
- [ ] Exclude from all Conditional Access policies
- [ ] Do NOT enable MFA (prevents lockout)
- [ ] Monitor sign-ins monthly
- [ ] Document in security runbook

## License Cleanup Commands

### Find Inactive Users with Licenses
```powershell
# Get users who haven't signed in for 90+ days
$inactiveUsers = Get-AzureADUser -All $true | 
    Where-Object {
        $_.LastDirSyncTime -lt (Get-Date).AddDays(-90) -and 
        $_.AssignedLicenses.Count -gt 0
    }

$inactiveUsers | Select-Object DisplayName, UserPrincipalName, LastDirSyncTime, AssignedLicenses
```

### Remove Licenses (Manual Review Required)
```powershell
# Example: Remove specific license from user
$user = Get-AzureADUser -ObjectId "user@domain.com"
$license = New-Object -TypeName Microsoft.Open.AzureAD.Model.AssignedLicense
$license.SkuId = "SkuId-Here"  # Get from Get-AzureADSubscribedSku
$licensesToAssign = New-Object -TypeName Microsoft.Open.AzureAD.Model.AssignedLicenses
$licensesToAssign.RemoveLicenses = $license.SkuId
Set-AzureADUserLicense -ObjectId $user.ObjectId -AssignedLicenses $licensesToAssign
```

## Monitoring Commands

### Check Global Admin Sign-ins
```powershell
$globalAdminRole = Get-AzureADDirectoryRole | Where-Object {$_.DisplayName -eq "Global Administrator"}
$admins = Get-AzureADDirectoryRoleMember -ObjectId $globalAdminRole.ObjectId

foreach ($admin in $admins) {
    $signIns = Get-AzureADAuditSignInLogs -Filter "userId eq '$($admin.ObjectId)'" -Top 1
    [PSCustomObject]@{
        User = $admin.DisplayName
        LastSignIn = if ($signIns) { $signIns[0].CreatedDateTime } else { "Never" }
    }
}
```

### Check PIM Activations
```powershell
# Requires AzureADPreview module
Get-AzureADMSPrivilegedRoleAssignment -ProviderId aadRoles -ResourceId (Get-AzureADTenantDetail).ObjectId |
    Where-Object {$_.AssignmentState -eq "Active"} |
    Select-Object RoleDefinitionId, SubjectId, StartDateTime, EndDateTime
```

## Cost Optimization Quick Wins

| Item | Typical Savings | Effort | Impact |
|------|----------------|--------|--------|
| Remove unused licenses | $50-500/mo | 2 hrs | None |
| Delete unattached disks | $20-200/mo | 1 hr | None |
| Remove unused IPs | $10-100/mo | 30 min | None |
| Deallocate stopped VMs | $50-500/mo | 1 hr | None |
| Enable Azure Hybrid Benefit | $100-1000/mo | 2 hrs | None |

## Support & Resources

### Get Help
```powershell
# Check module versions
Get-Module -Name Az -ListAvailable
Get-Module -Name AzureAD -ListAvailable

# Update modules
Update-Module -Name Az -Force
Update-Module -Name AzureAD -Force
```

### Documentation
- Assessment Guide: `Security-Assessment-Guide.md`
- Permission Check: `Permission-Check-Guide.md`
- Quick Start: `Quick Start Guide.md`

### Common Issues
1. **"Cannot check PIM"** → Install Azure AD P2 license
2. **"Insufficient permissions"** → Need Global Reader or Security Reader role
3. **"Module not found"** → Run `Install-Module -Name AzureAD`
4. **"Access denied"** → Run `Connect-AzureAD` to authenticate

## Report Files Generated

| File Name | Contents |
|-----------|----------|
| `Global-Administrators.csv` | All Global Admin accounts |
| `Conditional-Access-Policies.csv` | CA policy details |
| `License-Analysis.csv` | License utilization & cost |
| `Unattached-Disks.csv` | Orphaned disks to delete |
| `Unused-PublicIPs.csv` | IPs to remove |
| `Stopped-VMs.csv` | VMs to deallocate |
| `Azure-HybridBenefit.csv` | AHB eligible VMs |
| `VMs-Without-Backup.csv` | Backup gaps |
| `Risky-NSG-Rules.csv` | Security rules to fix |
| `Insecure-Storage.csv` | Storage security issues |
| `summary.json` | Machine-readable summary |
| `Master-Assessment-Report.md` | Complete findings |

## Next Steps After Assessment

1. **Review the Master Report** - `Master-Assessment-Report.md`
2. **Prioritize Critical Issues** - Focus on security gaps first
3. **Get Budget Approval** - For Azure AD Premium licenses if needed
4. **Schedule Implementation** - Use the 4-phase roadmap
5. **Re-run Assessment** - Quarterly to track improvements

## One-Liner Assessment
```powershell
# Quick permission check before running full assessment
.\Complete-Azure-Assessment.ps1 -CheckPermissions

# Full assessment with all security checks
.\Complete-Azure-Assessment.ps1 -ClientName "CompanyXYZ"

# Check all subscriptions first, then assess
.\Complete-Azure-Assessment.ps1 -SearchAllSubscriptions -CheckPermissions
.\Complete-Azure-Assessment.ps1 -ClientName "CompanyXYZ" -SubscriptionId "your-sub-id"
```

---

**Last Updated:** November 2025  
**Version:** 2.0 with Security & License Analysis
