# Azure Complete Assessment Tool

A comprehensive PowerShell-based assessment tool for Azure environments that combines cost optimization, security analysis, and compliance checking in one automated report.

## 🚀 Features

### Cost Optimization
- ✅ Identifies unattached disks and associated costs
- ✅ Finds unused public IP addresses
- ✅ Detects stopped (but not deallocated) VMs
- ✅ Identifies Azure Hybrid Benefit opportunities
- ✅ Analyzes license utilization and waste
- ✅ Calculates potential monthly and annual savings

### Security & Identity Management
- 🔐 **Global Administrator Analysis** - Identifies excessive admin accounts
- 🔐 **Privileged Identity Management (PIM)** - Checks if PIM is enabled
- 🔐 **Multi-Factor Authentication (MFA)** - Analyzes MFA coverage
- 🔐 **Conditional Access Policies** - Reviews CA policy configuration
- 🔐 **Network Security Groups** - Flags risky NSG rules
- 🔐 **Storage Security** - Identifies insecure storage accounts
- 🔐 **Backup Coverage** - Finds VMs without backup protection
- 🔐 **Monitoring Status** - Checks VM monitoring configuration

### License & Feature Optimization
- 💳 **License Analysis** - Identifies unused and underutilized licenses
- 💳 **Cost Breakdown** - Estimates monthly waste by license type
- 📋 **Feature Detection** - Identifies underutilized Azure features
  - Microsoft Defender for Cloud
  - Azure Policy
  - Azure Blueprints
  - Log Analytics
  - Conditional Access

### Subscription & Permission Management
- 🔍 **Subscription Discovery** - Lists all accessible subscriptions
- ✅ **Permission Verification** - Validates user has proper access
- 📊 **Multi-Subscription Support** - Check permissions across all subscriptions

## 📋 Prerequisites

### Required Azure Modules
```powershell
# Core Azure module
Install-Module -Name Az -Force -AllowClobber

# Azure AD modules (for identity and license checks)
Install-Module -Name AzureAD -Force -AllowClobber
Install-Module -Name AzureADPreview -Force -AllowClobber  # For PIM features
```

### Required Permissions
- **Minimum:** Reader role on subscription
- **Recommended:** Reader + Security Reader
- **For Full Assessment:** Global Reader or equivalent in Azure AD

### Azure AD Licensing (for full security features)
- Azure AD Free: Basic security checks
- Azure AD Premium P1: Conditional Access policies
- Azure AD Premium P2: Privileged Identity Management (PIM)

## 🎯 Quick Start

### 1. Connect to Azure
```powershell
# Connect to Azure subscription
Connect-AzAccount

# Connect to Azure AD (for identity and license checks)
Connect-AzureAD
```

### 2. Check Your Permissions
```powershell
# Verify you have access
.\Complete-Azure-Assessment.ps1 -CheckPermissions

# Check all subscriptions
.\Complete-Azure-Assessment.ps1 -SearchAllSubscriptions -CheckPermissions
```

### 3. Run the Assessment
```powershell
# Run full assessment
.\Complete-Azure-Assessment.ps1 -ClientName "YourClientName"

# Run on specific subscription
.\Complete-Azure-Assessment.ps1 -ClientName "YourClientName" -SubscriptionId "your-subscription-id"
```

## 📊 What Gets Assessed

### Cost Analysis ($$$)
| Check | Impact | Action |
|-------|--------|--------|
| Unattached Disks | $20-500/month | Delete after 30 days |
| Unused Public IPs | $10-100/month | Remove immediately |
| Stopped VMs | $50-500/month | Deallocate or delete |
| Azure Hybrid Benefit | $100-1000/month savings | Enable AHB |
| Unused Licenses | $50-500/month | Remove quarterly |

### Security Checks (🔒)
| Check | Risk Level | Compliance Impact |
|-------|-----------|------------------|
| Global Admins >5 | Critical | SOC 2, ISO 27001 |
| PIM Not Enabled | Critical | Privileged access requirement |
| Risky NSG Rules | Critical | Security breach risk |
| No MFA | Critical | Account compromise |
| No Backups | High | Data loss risk |
| Insecure Storage | High | Data exposure |

### Identity & Licensing (👥)
| Check | Benefit |
|-------|---------|
| Global Admin Count | Security best practices |
| PIM Status | Just-in-time privileged access |
| MFA Coverage | 99.9% reduction in account compromise |
| Conditional Access | Zero Trust architecture |
| License Utilization | Cost optimization |

## 📦 Output Files

The assessment generates a comprehensive package with:

### Reports
- **Master-Assessment-Report.md** - Complete findings and recommendations
- **summary.json** - Machine-readable summary for automation

### Identity & Security
- **Global-Administrators.csv** - All Global Admin accounts
- **Conditional-Access-Policies.csv** - CA policy details
- **VMs-Without-Backup.csv** - Backup coverage gaps
- **Risky-NSG-Rules.csv** - Security rules to remediate
- **Insecure-Storage.csv** - Storage security issues

### Cost Optimization
- **Unattached-Disks.csv** - Orphaned disks with costs
- **Unused-PublicIPs.csv** - Unused IPs to remove
- **Stopped-VMs.csv** - VMs to deallocate
- **Azure-HybridBenefit.csv** - AHB savings opportunities
- **License-Analysis.csv** - License utilization and waste

### Permission Reports
- **All-Subscriptions.csv** - All accessible subscriptions
- **Permission-Check-Results.csv** - Access verification results

All files are packaged in a ZIP archive for easy download and sharing.

## 🎨 Usage Examples

### Basic Assessment
```powershell
.\Complete-Azure-Assessment.ps1 -ClientName "Contoso"
```

### Multi-Subscription Environment
```powershell
# First, discover all subscriptions
.\Complete-Azure-Assessment.ps1 -SearchAllSubscriptions

# Check permissions across all subscriptions
.\Complete-Azure-Assessment.ps1 -SearchAllSubscriptions -CheckPermissions

# Run assessment on specific subscription
.\Complete-Azure-Assessment.ps1 -ClientName "Contoso" -SubscriptionId "12345678-1234-1234-1234-123456789abc"
```

### Permission Check Only
```powershell
# Check if you can run the assessment
.\Complete-Azure-Assessment.ps1 -CheckPermissions

# No assessment runs, just permission verification
```

## 📈 Sample Output

```
╔══════════════════════════════════════════════════════╗
║                 ASSESSMENT COMPLETE                    ║
╚══════════════════════════════════════════════════════╝

📊 FINDINGS SUMMARY:

💰 Cost Savings:
   Monthly Savings: $850
   Annual Savings:  $10,200

🔐 Security & Identity:
   Global Admins: 3 ✓
   PIM Enabled: ✓ Yes
   Critical Issues: 2

💳 License Optimization:
   Unused Licenses: 15
   Potential Savings: $180/month

📋 Underutilized Features: 3

📦 ZIP FILE READY:
   ~/clouddrive/AzureAssessments/Contoso-Assessment-20251111-1430.zip
```

## 🛠️ Advanced Features

### Security Scoring
- Automatic prioritization of critical security issues
- Compliance framework mapping (SOC 2, ISO 27001, NIST)
- Risk-based recommendations

### Cost Projections
- Monthly and annual savings calculations
- ROI analysis with payback period
- 3-year net benefit calculations

### Implementation Roadmap
Four-phase approach:
1. **Week 1:** Quick wins (cost savings)
2. **Week 2:** Security remediation
3. **Weeks 3-4:** Optimization
4. **Month 2:** Advanced security features

## 📚 Documentation

- **[Quick Start Guide](Quick%20Start%20Guide.md)** - Getting started tutorial
- **[Security Assessment Guide](Security-Assessment-Guide.md)** - Detailed security features
- **[Security Quick Reference](Security-Quick-Reference.md)** - Quick lookup guide
- **[Permission Check Guide](Permission-Check-Guide.md)** - Subscription and access management

## 🔐 Security Features Deep Dive

### Global Administrator Management
- Identifies all Global Admin accounts
- Recommends limiting to 2-4 accounts
- Detects emergency access accounts
- Tracks last sign-in activity

### Privileged Identity Management (PIM)
- Checks if PIM is enabled
- Counts eligible role assignments
- Recommends just-in-time access
- Requires Azure AD Premium P2

### License Optimization
- Analyzes all Microsoft cloud licenses
- Identifies unused licenses and waste
- Calculates monthly and annual costs
- Provides right-sizing recommendations
- Supports:
  - Azure AD Premium (P1/P2)
  - Microsoft 365 (E3/E5)
  - Office 365
  - EMS (E3/E5)
  - Power BI Pro
  - Project/Visio

### Conditional Access
- Lists all CA policies
- Shows enabled vs. disabled status
- Recommends core policies:
  - Require MFA for all users
  - Block legacy authentication
  - Require compliant devices
  - Risk-based controls

## 🎯 Target Audience

- **MSPs/CSPs** - Multi-client Azure assessments
- **IT Consultants** - Client environment analysis
- **Azure Administrators** - Regular optimization reviews
- **Security Teams** - Compliance and security audits
- **Finance Teams** - Cost optimization initiatives

## 💡 Benefits

### For MSPs/CSPs
- Quick client environment assessment
- Professional, branded reports
- Identifies upsell opportunities
- Demonstrates value

### For Enterprises
- Regular optimization reviews
- Compliance documentation
- Cost savings identification
- Security posture improvement

### For Auditors
- Automated compliance checks
- Audit-ready documentation
- Historical trending
- Executive summaries

## ⚙️ Customization

The script can be customized to:
- Adjust cost estimates for different regions
- Modify security thresholds
- Add custom checks
- Integrate with ticketing systems
- Export to different formats

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## 📄 License

See [LICENSE](LICENSE) file for details.

## 🆘 Support

For issues, questions, or contributions:
1. Check the documentation in the repository
2. Review existing issues
3. Create a new issue with details

## 🔄 Version History

### Version 2.0 (November 2025)
- ✨ Added Global Administrator analysis
- ✨ Added Privileged Identity Management (PIM) checks
- ✨ Added Multi-Factor Authentication (MFA) coverage analysis
- ✨ Added Conditional Access policy review
- ✨ Added comprehensive license optimization
- ✨ Added underutilized features detection
- ✨ Added subscription discovery and permission checks
- 🎨 Enhanced reporting with security scoring
- 📊 Added detailed identity and access management section

### Version 1.0
- Initial release with cost optimization
- Basic security checks
- Network security analysis
- Backup coverage assessment

## 📞 Contact

For professional services or custom assessments, please contact Managed Solution LLC.

---

**Built with ❤️ for Azure optimization and security**
