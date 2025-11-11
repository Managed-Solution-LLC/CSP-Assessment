# Permission Check and Subscription Search Guide

## Overview
The `Complete-Azure-Assessment.ps1` script now includes functionality to:
1. Search and list all Azure subscriptions you have access to
2. Check your current user permissions across subscriptions
3. Verify you have the proper access before running assessments

## New Parameters

### `-SearchAllSubscriptions`
Lists all Azure subscriptions in your tenant that you have access to.

### `-CheckPermissions`
Checks your user permissions in the current subscription or all subscriptions (when combined with `-SearchAllSubscriptions`).

## Usage Examples

### 1. Check Permissions in Current Subscription
```powershell
.\Complete-Azure-Assessment.ps1 -CheckPermissions
```
**What it does:**
- Shows your current user account
- Lists all role assignments in the current subscription
- Indicates whether you can run the assessment
- Exports results to `Permission-Check-Results.csv`

### 2. Search All Subscriptions
```powershell
.\Complete-Azure-Assessment.ps1 -SearchAllSubscriptions
```
**What it does:**
- Lists all subscriptions you have access to
- Shows subscription name, ID, and state (Enabled/Disabled)
- Exports list to `All-Subscriptions.csv`

### 3. Check Permissions Across All Subscriptions
```powershell
.\Complete-Azure-Assessment.ps1 -SearchAllSubscriptions -CheckPermissions
```
**What it does:**
- Finds all enabled subscriptions
- Checks your permissions in each one
- Shows which subscriptions you can assess
- Exports detailed results to CSV files

### 4. Run Full Assessment (Original Functionality)
```powershell
.\Complete-Azure-Assessment.ps1 -ClientName "Contoso"
```

### 5. Run Assessment on Specific Subscription
```powershell
.\Complete-Azure-Assessment.ps1 -ClientName "Contoso" -SubscriptionId "12345678-1234-1234-1234-123456789abc"
```

### 6. Check Permissions Then Run Assessment
```powershell
# First check permissions
.\Complete-Azure-Assessment.ps1 -CheckPermissions

# If you have access, run the assessment
.\Complete-Azure-Assessment.ps1 -ClientName "Contoso"
```

## Required Permissions

### Minimum (Read-Only Assessment)
- **Reader** role at subscription level
- **Security Reader** role (for security assessments)

### Recommended
- **Reader** + **Security Reader** for comprehensive security insights
- **Contributor** for testing remediation actions (not required for assessment)

### Common Roles Checked
The script verifies access by checking for these roles:
- Owner
- Contributor
- Reader
- Security Admin
- Security Reader

## Output Files

When checking permissions, the script generates:

### `All-Subscriptions.csv`
Contains:
- Subscription Name
- Subscription ID
- State (Enabled/Disabled)
- Tenant ID

### `Permission-Check-Results.csv`
Contains:
- Subscription Name and ID
- HasReaderAccess (True/False)
- HasContributorAccess (True/False)
- CanRunAssessment (True/False)
- Roles assigned to your user
- Missing permissions (if any)

## Permission Check Output Example

```
╔══════════════════════════════════════════════════════╗
║           CHECKING USER PERMISSIONS                   ║
╚══════════════════════════════════════════════════════╝

Current User: admin@contoso.com

Checking permissions for: Production Subscription...
  ✓ Assessment can run
  Roles: Reader, Security Reader

Checking permissions for: Development Subscription...
  ✗ Insufficient permissions
    - Minimum required: Reader role or equivalent
    - Current roles: 

╔══════════════════════════════════════════════════════╗
║              PERMISSION SUMMARY                        ║
╚══════════════════════════════════════════════════════╝

  Subscriptions checked: 2
  Can run assessment: 1
  Insufficient access: 1
```

## Troubleshooting

### "Insufficient permissions" error
**Solution:** Contact your Azure administrator to request:
- Reader role at subscription scope
- Security Reader role (for security checks)

### "No subscriptions found"
**Solution:** 
- Verify you're logged in: `Get-AzContext`
- Ensure you have access to at least one subscription
- Check with your Azure administrator

### "Error checking permissions"
**Solution:**
- Ensure you're connected to Azure: `Connect-AzAccount`
- Verify your account has not expired
- Check network connectivity to Azure

## Best Practices

1. **Always check permissions first** when working with new subscriptions
2. **Document your access** using the exported CSV files
3. **Request proper roles** before attempting assessments
4. **Use -SearchAllSubscriptions** to discover all available subscriptions in multi-subscription environments
5. **Keep permission records** for compliance and audit purposes

## Integration with Existing Workflow

### Before Running Assessment
```powershell
# Step 1: Discover subscriptions
.\Complete-Azure-Assessment.ps1 -SearchAllSubscriptions

# Step 2: Check permissions
.\Complete-Azure-Assessment.ps1 -SearchAllSubscriptions -CheckPermissions

# Step 3: Run assessment on subscription with proper access
.\Complete-Azure-Assessment.ps1 -ClientName "ClientName" -SubscriptionId "subscription-id-from-step-1"
```

### For CSP Partners Managing Multiple Tenants
```powershell
# Check access across all customer subscriptions
.\Complete-Azure-Assessment.ps1 -SearchAllSubscriptions -CheckPermissions

# Review Permission-Check-Results.csv to identify which subscriptions you can assess

# Run assessments only on subscriptions where CanRunAssessment = True
```

## Notes

- Permission checks do not modify any Azure resources
- All checks are read-only operations
- Results are cached in CSV files for reference
- The script will warn you if attempting to run an assessment without proper permissions
