# Security Assessment Guide

## Overview
The Complete Azure Assessment now includes comprehensive security and identity checks to help identify critical security gaps and underutilized features in your Azure environment.

## New Security Components

### 1. **Global Administrator Analysis**
Identifies all accounts with Global Administrator privileges in Azure AD.

**What it checks:**
- Total count of Global Administrator accounts
- Recommendation: Microsoft best practice is 2-4 accounts maximum
- Detection of emergency access ("break glass") accounts
- Last sign-in information for each admin account

**Why it matters:**
- Excessive Global Admins increase attack surface
- Compliance requirements (SOC 2, ISO 27001) require limiting privileged access
- Each Global Admin account is a potential target for attackers

**Recommendations:**
- Maintain only 2-4 Global Administrator accounts
- Use for emergency access only
- Implement at least one "break glass" account
- Use Privileged Identity Management (PIM) for day-to-day admin tasks

**Output File:** `Global-Administrators.csv`

---

### 2. **Privileged Identity Management (PIM) Check**
Verifies if PIM is enabled and configured for just-in-time privileged access.

**What it checks:**
- PIM availability and configuration
- Number of eligible role assignments
- Time-bound access controls

**Why it matters:**
- Standing privileged access is a major security risk
- PIM provides just-in-time access with approval workflows
- Reduces the window of opportunity for attackers
- Required for many compliance frameworks

**Requirements:**
- Azure AD Premium P2 license (~$9/user/month)

**Benefits:**
- ✅ Just-in-time privileged access
- ✅ Approval workflows for sensitive roles
- ✅ Access reviews and audit trails
- ✅ Time-limited role assignments
- ✅ MFA enforcement for activation

**If PIM is not enabled:**
- Flagged as a **critical security gap**
- Included in remediation recommendations
- Cost estimate provided for Azure AD P2 licensing

---

### 3. **Multi-Factor Authentication (MFA) Coverage**
Analyzes MFA adoption across user accounts.

**What it checks:**
- Percentage of users with MFA enabled
- MFA device registration status

**Why it matters:**
- MFA blocks 99.9% of account compromise attacks
- Required by most cyber insurance policies
- Critical for protecting privileged accounts

**Recommendations:**
- Target: 100% MFA coverage for all users
- Minimum: 100% for privileged accounts
- Use Conditional Access to enforce MFA

---

### 4. **Conditional Access Policies**
Evaluates Conditional Access policy configuration.

**What it checks:**
- Number of Conditional Access policies
- Policy status (enabled/disabled)
- Coverage of critical scenarios

**Why it matters:**
- Enables Zero Trust security architecture
- Provides granular access control
- Required for many compliance frameworks

**Requirements:**
- Azure AD Premium P1 license (~$6/user/month)

**Recommended Policies:**
1. Require MFA for all users
2. Block legacy authentication
3. Require compliant/managed devices
4. Risk-based access controls
5. Location-based restrictions

**Output File:** `Conditional-Access-Policies.csv`

---

### 5. **License Optimization & Utilization**
Analyzes license assignments to identify waste and underutilization.

**What it checks:**
- Total licenses vs. assigned licenses
- Utilization percentage by SKU
- Estimated cost of unused licenses
- License types and pricing

**Licenses Analyzed:**
- Azure AD Premium (P1 & P2)
- Office 365 / Microsoft 365 (E3, E5)
- Enterprise Mobility + Security (EMS)
- Power BI Pro
- Project & Visio
- Other Microsoft cloud services

**Cost Savings:**
- Identifies unused licenses costing money
- Flags licenses assigned to inactive users
- Recommends right-sizing license plans
- Calculates monthly and annual waste

**Output File:** `License-Analysis.csv`

**Quick Win:** Removing unused licenses provides immediate cost reduction with zero operational impact.

---

### 6. **Underutilized Features Check**
Identifies Azure security and governance features that are available but not being used.

**Features Checked:**

#### Microsoft Defender for Cloud
- **Free Tier:** Basic security recommendations
- **Standard Tier:** Advanced threat protection
- **Benefits:** Real-time threat detection, vulnerability assessment, regulatory compliance

#### Azure Policy
- **Purpose:** Governance and compliance enforcement
- **Benefits:** Automated compliance, resource standardization, cost controls
- **Use Cases:** Naming standards, required tags, allowed regions, resource types

#### Azure Blueprints
- **Purpose:** Environment standardization and rapid deployment
- **Benefits:** Repeatable deployments, consistent security baseline
- **Use Cases:** Landing zones, compliance templates, dev/test environments

#### Log Analytics
- **Purpose:** Centralized logging and monitoring
- **Benefits:** Security insights, performance monitoring, troubleshooting
- **Integration:** Azure Monitor, Microsoft Sentinel, Defender for Cloud

#### Azure Sentinel
- **Purpose:** Cloud-native SIEM (Security Information and Event Management)
- **Benefits:** Threat detection, investigation, automated response
- **Requirements:** Log Analytics workspace

---

## Security Assessment Output

### Critical Issues
The assessment identifies and prioritizes critical security gaps:

1. **Excessive Global Administrators**
   - Risk Level: Critical
   - Impact: Increased attack surface
   - Action: Reduce to 2-4 accounts

2. **PIM Not Enabled**
   - Risk Level: Critical
   - Impact: Standing privileged access
   - Action: Enable Azure AD P2 and configure PIM

3. **No Conditional Access Policies**
   - Risk Level: High
   - Impact: No Zero Trust controls
   - Action: Enable Azure AD P1 and create policies

4. **Low MFA Coverage**
   - Risk Level: Critical
   - Impact: Account compromise risk
   - Action: Enforce MFA for all users

### Report Sections

#### Executive Summary
- Security posture overview
- Global Admin count with recommendations
- PIM status
- Critical security issues count
- Unused licenses and waste

#### Identity & Access Management
- Global Administrator analysis
- PIM configuration and recommendations
- MFA coverage statistics
- Conditional Access policy summary

#### License Optimization
- Unused license count and cost
- Utilization percentages
- Monthly and annual waste
- Actionable recommendations

#### Underutilized Features
- List of available but unused features
- Benefits of each feature
- Implementation recommendations
- Cost considerations

---

## Required Azure AD Modules

To get full security assessment data, ensure these PowerShell modules are installed:

```powershell
# Azure AD Module (required for full assessment)
Install-Module -Name AzureAD -Force -AllowClobber

# Azure AD Preview Module (for PIM features)
Install-Module -Name AzureADPreview -Force -AllowClobber

# MS Online Module (for MFA details)
Install-Module -Name MSOnline -Force -AllowClobber
```

**Connect to Azure AD:**
```powershell
Connect-AzureAD
```

**Note:** The script will gracefully handle missing modules and provide informational messages if certain checks cannot be performed.

---

## Interpreting Results

### Green Indicators ✓
- PIM is enabled and configured
- Global Admin count is 2-4
- MFA coverage is >90%
- Conditional Access policies are active
- License utilization is >80%

### Yellow Warnings ⚠️
- Global Admin count is 5-10
- PIM not enabled
- MFA coverage is 50-90%
- Some licenses underutilized (<80%)
- Some security features not enabled

### Red Alerts ✗
- Global Admin count >10
- No MFA enforcement
- Critical security features disabled
- Significant license waste (>20% unused)

---

## Security Remediation Priority

### Priority 1: Immediate (This Week)
1. **Enable MFA for all Global Administrators**
   - Risk: Critical account compromise
   - Effort: 1 hour
   - Cost: $0 (included in Azure AD Free)

2. **Review and reduce Global Admin accounts**
   - Risk: Excessive privileged access
   - Effort: 2 hours
   - Cost: $0

3. **Fix critical NSG rules**
   - Risk: Unauthorized access
   - Effort: 2-4 hours
   - Cost: $0

### Priority 2: Short-term (This Month)
1. **Enable Privileged Identity Management**
   - Risk: Standing privileged access
   - Effort: 8 hours (setup + training)
   - Cost: ~$9/user/month (Azure AD P2)

2. **Configure Conditional Access policies**
   - Risk: Weak access controls
   - Effort: 4-6 hours
   - Cost: ~$6/user/month (Azure AD P1)

3. **Remove unused licenses**
   - Risk: Budget waste
   - Effort: 2 hours
   - Cost: Negative (cost savings)

### Priority 3: Long-term (This Quarter)
1. **Enable Microsoft Defender for Cloud (Standard)**
   - Risk: Undetected threats
   - Effort: 4 hours
   - Cost: Varies by resource type

2. **Implement Azure Policy governance**
   - Risk: Non-compliant resources
   - Effort: 8 hours
   - Cost: $0

3. **Set up Azure Sentinel (if applicable)**
   - Risk: Limited security visibility
   - Effort: 16+ hours
   - Cost: Based on data ingestion

---

## Compliance Considerations

### Frameworks Addressed
- **SOC 2:** PIM, MFA, access reviews
- **ISO 27001:** Privileged access management, monitoring
- **NIST Cybersecurity Framework:** Identity management, access control
- **CIS Azure Foundations Benchmark:** Security configurations
- **PCI DSS:** Multi-factor authentication, access controls

### Audit-Ready Outputs
All findings are exported to CSV files for:
- Compliance reporting
- Audit evidence
- Trend analysis
- Executive presentations

---

## Cost-Benefit Analysis

### Azure AD Premium P1 (~$6/user/month)
**Features:**
- Conditional Access
- Self-service password reset
- Group-based access management
- Advanced security reports

**ROI:** Reduced helpdesk costs, improved security posture

### Azure AD Premium P2 (~$9/user/month)
**Features:**
- Everything in P1
- Privileged Identity Management (PIM)
- Identity Protection
- Access Reviews

**ROI:** 
- Compliance requirement satisfaction
- Reduced breach risk
- Insurance premium reduction
- Meeting customer security requirements

### License Optimization
**Average Savings:** $50-500/month per organization
**Effort:** 2 hours quarterly review
**ROI:** Immediate cost reduction

---

## Best Practices

### Global Administrators
1. Maintain exactly 2-4 accounts
2. Use cloud-only accounts (not synced from on-prem)
3. Enable MFA on all accounts
4. Create one "break glass" emergency account
5. Store break glass credentials in secure location
6. Document all Global Admin accounts

### Privileged Identity Management
1. Enable PIM for all privileged roles
2. Require approval for high-privilege roles
3. Set maximum activation duration (4-8 hours)
4. Require MFA for activation
5. Configure access reviews quarterly
6. Monitor activation logs regularly

### Conditional Access
1. Start with report-only mode
2. Gradually enforce policies
3. Create exclusion groups for emergencies
4. Test thoroughly before enforcing
5. Document all policies
6. Review policies quarterly

### License Management
1. Review license assignments monthly
2. Remove licenses from disabled users
3. Right-size license plans
4. Use group-based licensing
5. Set up license alerts
6. Conduct quarterly audits

---

## Troubleshooting

### "Unable to check Global Admins"
**Cause:** Missing AzureAD module or insufficient permissions

**Solution:**
```powershell
Install-Module -Name AzureAD -Force
Connect-AzureAD
```

### "Unable to check PIM"
**Cause:** Missing Azure AD Premium P2 license or AzureADPreview module

**Solution:**
1. Verify Azure AD P2 licensing
2. Install AzureADPreview module:
```powershell
Install-Module -Name AzureADPreview -Force -AllowClobber
```

### "Unable to analyze licenses"
**Cause:** Missing permissions or AzureAD module

**Solution:**
- Ensure you have Global Reader or License Administrator role
- Connect to Azure AD: `Connect-AzureAD`

---

## Additional Resources

### Microsoft Documentation
- [Azure AD Privileged Identity Management](https://docs.microsoft.com/azure/active-directory/privileged-identity-management/)
- [Conditional Access](https://docs.microsoft.com/azure/active-directory/conditional-access/)
- [Azure AD Security Best Practices](https://docs.microsoft.com/azure/security/fundamentals/identity-management-best-practices)

### Security Baselines
- [CIS Azure Foundations Benchmark](https://www.cisecurity.org/benchmark/azure)
- [Microsoft Security Best Practices](https://docs.microsoft.com/security/compass/compass)

### Compliance
- [Azure Compliance Documentation](https://docs.microsoft.com/azure/compliance/)
- [Microsoft Trust Center](https://www.microsoft.com/trust-center)

---

## Summary

The enhanced security assessment provides comprehensive visibility into:
- ✅ Identity and access management configuration
- ✅ Privileged access controls and PIM status
- ✅ License utilization and cost optimization
- ✅ Underutilized security features and benefits
- ✅ Compliance gaps and remediation priorities

Use this assessment to:
- Build a business case for security investments
- Prioritize security improvements
- Optimize licensing costs
- Meet compliance requirements
- Reduce security risk
