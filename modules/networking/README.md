# Networking Module - VNet, Subnets, NSGs

## 📌 Overview

This module creates the **network foundation** for the entire infrastructure. It implements a **zero-trust network architecture** with network segmentation, private connectivity, and least-privilege access control.

---

## 🏗️ Architecture

### Network Topology

```
┌────────────────────────────────────────────────────────────┐
│         Virtual Network (10.0.0.0/16)                      │
│                                                             │
│  ┌──────────────────────────┐  ┌───────────────────────┐  │
│  │  Function App Subnet     │  │ Private Endpoints     │  │
│  │  10.0.1.0/24             │  │ Subnet 10.0.2.0/24    │  │
│  │                          │  │                       │  │
│  │ ┌────────────────────┐   │  │ ┌─────────────────┐   │  │
│  │ │   Function App     │   │  │ │ Cosmos DB PE    │   │  │
│  │ │   Linux/Windows    │   │  │ │ Private IP      │   │  │
│  │ │   Container        │   │  │ └─────────────────┘   │  │
│  │ └────────────────────┘   │  │                       │  │
│  │                          │  │ ┌─────────────────┐   │  │
│  │ [NSG: Allow Out]         │  │ │ Key Vault PE    │   │  │
│  │  • HTTPS (443) Inbound   │  │ │ Private IP      │   │  │
│  │  • CosmosDB Outbound     │  │ └─────────────────┘   │  │
│  │  • KeyVault Outbound     │  │                       │  │
│  │  • Storage Outbound      │  │ [NSG: Allow In]       │  │
│  │                          │  │  • HTTPS (443)        │  │
│  │ Service Endpoints:       │  │    from VNet only     │  │
│  │  • Microsoft.Storage     │  │                       │  │
│  │  • Microsoft.CosmosDB    │  │ Service Endpoints:    │  │
│  │  • Microsoft.KeyVault    │  │  • (None - use PE)    │  │
│  └──────────────────────────┘  └───────────────────────┘  │
│                                                             │
└────────────────────────────────────────────────────────────┘
         ↓ Internet (via NAT)              ↓ Microsoft Backbone
    [NOT USED]                        [Private - Secure]
```

### Components

| Component | Purpose | CIDR | Isolation |
|-----------|---------|------|-----------|
| **VNet** | Network boundary | 10.0.0.0/16 | Azure subscription |
| **Function App Subnet** | Compute resources | 10.0.1.0/24 | Application tier |
| **Private Endpoints Subnet** | Data plane services | 10.0.2.0/24 | Data tier |

---

## 🔒 Security Features

### 1. Network Segmentation
- **Two isolated subnets** for logical separation
- Function App subnet (compute) ≠ Private Endpoints subnet (data)
- **Prevents lateral movement** if one is compromised

### 2. Network Security Groups (NSGs)

#### Function App Subnet NSG Rules

```
INBOUND (Restrictive):
  Priority 100: Allow HTTPS (443) from ANY source
    Reason: Azure Functions runtime needs inbound connectivity
    
OUTBOUND (Least Privilege):
  Priority 100: Allow TCP 443 to CosmosDB service tag
    Destination: Service tag "CosmosDB" (covers all regions)
    
  Priority 101: Allow TCP 443 to KeyVault service tag
    Destination: Service tag "KeyVault"
    
  Priority 102: Allow TCP 443 to Storage service tag
    Destination: Service tag "Storage"
    
  Implicit Deny: All other outbound traffic
```

**Benefits:**
- ✅ Function App can ONLY reach intended services
- ✅ No exfiltration of data to external servers
- ✅ Compromised app is sandboxed
- ✅ Easy to audit and modify access

#### Private Endpoints Subnet NSG Rules

```
INBOUND:
  Priority 100: Allow HTTPS (443) from VirtualNetwork ONLY
    Source: VirtualNetwork (10.0.0.0/16)
    Reason: Only resources in VNet can access services
    
OUTBOUND:
  Implicit Allow: All outbound (private endpoints don't need outbound)
```

**Benefit:**
- ✅ Services are only accessible from within VNet
- ✅ No public internet access possible

### 3. Service Endpoints vs Private Endpoints

| Feature | Service Endpoint | Private Endpoint |
|---------|------------------|------------------|
| **Access Path** | Microsoft backbone | Microsoft backbone |
| **IP Address** | Public IP (filtered) | Private IP (10.0.2.x) |
| **Network Route** | Service tag rules | Custom DNS, Private IP |
| **Use in Project** | Function App → Services | Data plane access |
| **Cost** | Free | $0.01/hour per PE |
| **Admin Overhead** | Lower | Higher (DNS config) |

**Decision in this project:**
- Function App subnet uses **service endpoints** (backup route)
- Private Endpoints subnet uses **private endpoints** (primary, secure route)
- Redundancy: Two paths to data services

---

## 📋 Input Variables

```hcl
variable "environment" {
  # Example: "dev", "staging", "prod"
  # Used for naming: subnet-[key]-[env]
}

variable "vnet_address_space" {
  # CIDR blocks for the VNet
  # Default: ["10.0.0.0/16"] - 65,536 IPs
  # Recommendation: Large space for future growth
}

variable "subnet_configs" {
  # Map of subnet configurations
  # Each subnet has: address_prefixes, service_endpoints
  
  example = {
    function_app = {
      address_prefixes  = ["10.0.1.0/24"]    # 256 IPs
      service_endpoints = ["Microsoft.Storage", "Microsoft.CosmosDB", "Microsoft.KeyVault"]
    }
    private_endpoints = {
      address_prefixes  = ["10.0.2.0/24"]    # 256 IPs
      service_endpoints = []                 # Uses private endpoints instead
    }
  }
}

variable "enable_flow_logs" {
  # Enable Network Watcher flow logs for traffic analysis
  # Logs to Storage Account for compliance/forensics
  # Default: true (recommended for prod)
}
```

---

## 📤 Outputs

```hcl
output "vnet_id" {
  # /subscriptions/.../providers/Microsoft.Network/virtualNetworks/vnet-xxx
  # Used by: other modules for VNet reference
}

output "subnets" {
  # Map of subnet objects:
  # subnets["function_app"].id
  # subnets["private_endpoints"].id
  # Used by: modules to get subnet IDs for resource deployment
}

output "nsgs" {
  # Map of NSG objects and their IDs
  # Used by: monitoring, auditing
}
```

---

## 🔧 Usage Example

### In Root Module

```hcl
module "networking" {
  source = "./modules/networking"

  environment  = var.environment
  project_name = var.project_name
  
  vnet_address_space = ["10.0.0.0/16"]
  
  subnet_configs = {
    function_app = {
      address_prefixes  = ["10.0.1.0/24"]
      service_endpoints = ["Microsoft.Storage", "Microsoft.CosmosDB", "Microsoft.KeyVault"]
    }
    private_endpoints = {
      address_prefixes  = ["10.0.2.0/24"]
      service_endpoints = []
    }
  }
  
  enable_flow_logs = var.enable_monitoring
}

# Usage in other modules
module "cosmos_db" {
  private_endpoint_subnet_id = module.networking.subnets["private_endpoints"].id
}

module "function_app" {
  subnet_id = module.networking.subnets["function_app"].id
}
```

---

## 🎓 Learning Points

### 1. Why Two Subnets?

**Anti-Pattern:** Single subnet with all resources
```
❌ Problems:
  - Compute and data services on same network
  - Hard to apply different NSG rules
  - Lateral movement easier if one resource compromised
  - Difficult to scale independently
```

**Pattern:** Segregated subnets
```
✅ Benefits:
  - Compute tier (function_app) separate from data tier (private_endpoints)
  - Different security rules per layer
  - Easier to audit and control
  - Follows OSI model and enterprise security standards
```

### 2. NSG Rule Priority

```
Rules evaluated in order (100, 101, 102, ...)
First matching rule wins

Example - Function App Outbound:
┌─────────────┬──────────────┬─────────────┐
│ Priority    │ Destination  │ Action      │
├─────────────┼──────────────┼─────────────┤
│ 100         │ CosmosDB     │ ALLOW       │ ← Matches first
│ 101         │ KeyVault     │ ALLOW       │
│ 102         │ Storage      │ ALLOW       │
│ 65000       │ VirtualNet   │ DENY        │ (implicit)
│ 65001       │ All          │ DENY        │ (implicit)
└─────────────┴──────────────┴─────────────┘

Request to CosmosDB → Priority 100 matches → ALLOW
Request to Internet → No match → Hit implicit DENY 65001
```

### 3. Service Tags

Azure service tags are **dynamic IP ranges** maintained by Microsoft.

```
"CosmosDB" = All Azure Cosmos DB public IPs worldwide
  • Includes all data centers
  • Updated automatically when new regions added
  • More secure than hardcoding IPs
  • More flexible than listing CIDR blocks

Usage:
  destination_address_prefix = "CosmosDB"
  
Equivalent hardcoding (DON'T DO THIS):
  destination_address_prefix = ["13.91.0.0/18", "13.92.0.0/19", ...]
  # Breaks when IPs change, not maintainable
```

### 4. Private Endpoints Explained

**Without Private Endpoints (Public):**
```
Function App (Public IP)
    ↓ HTTPS over Internet
Cosmos DB (Public IP)
    ↓ Risks:
    - Data crosses public internet
    - DDoS attacks possible
    - Compliance issues (PCI-DSS, HIPAA)
```

**With Private Endpoints (Secure):**
```
Function App (10.0.1.x)
    ↓ HTTPS over Microsoft backbone (no internet)
Private Endpoint (10.0.2.x) ← Virtual NIC inside VNet
    ↓ Private connection to Cosmos DB
Cosmos DB (only accepts private endpoint connections)
    ↓ Benefits:
    - Zero public internet exposure
    - Data never leaves Microsoft backbone
    - Compliant with strict security standards
```

---

## ❌ Common Mistakes

### Mistake 1: Using 0.0.0.0/0 for outbound NSG rule
```hcl
❌ WRONG:
destination_address_prefix = "0.0.0.0/0"  # ANY destination!

✅ RIGHT:
destination_address_prefix = "CosmosDB"   # Specific service
```

### Mistake 2: Forgetting to disable service endpoints on private endpoint subnet
```hcl
❌ WRONG:
private_endpoints = {
  address_prefixes  = ["10.0.2.0/24"]
  service_endpoints = ["Microsoft.Storage"]  # Unnecessary, uses PE instead
}

✅ RIGHT:
private_endpoints = {
  address_prefixes  = ["10.0.2.0/24"]
  service_endpoints = []  # Empty - private endpoints handle access
}
```

### Mistake 3: Overlapping subnets
```hcl
❌ WRONG:
function_app = ["10.0.1.0/24"]      # 10.0.1.0 - 10.0.1.255
private_endpoints = ["10.0.1.0/25"]  # 10.0.1.0 - 10.0.1.127 (OVERLAP!)

✅ RIGHT:
function_app = ["10.0.1.0/24"]      # 10.0.1.0 - 10.0.1.255
private_endpoints = ["10.0.2.0/24"]  # 10.0.2.0 - 10.0.2.255 (NO overlap)
```

---

## 🧪 Testing & Validation

### Validate Terraform
```bash
terraform validate
# Checks syntax and required variables
```

### Plan and Review
```bash
terraform plan -out=network.plan
# Review NSG rules, subnet IPs, dependencies
```

### Manual Verification (Azure CLI)
```bash
# Get VNet details
az network vnet show --resource-group <rg> --name <vnet-name>

# List subnets
az network vnet subnet list --resource-group <rg> --vnet-name <vnet-name>

# View NSG rules
az network nsg rule list --resource-group <rg> --nsg-name <nsg-name>

# Test connectivity (from Function App)
az container exec --resource-group <rg> \
  --name <container> \
  --command "curl -I https://cosmos-endpoint:443"
```

---

## 📚 Related Documentation

- [Azure VNet Design Patterns](https://learn.microsoft.com/en-us/azure/virtual-network/concepts-and-best-practices)
- [NSG Best Practices](https://learn.microsoft.com/en-us/azure/virtual-network/network-security-groups-overview)
- [Private Endpoints](https://learn.microsoft.com/en-us/azure/private-link/private-endpoint-overview)
- [Service Endpoints](https://learn.microsoft.com/en-us/azure/virtual-network/virtual-network-service-endpoints-overview)

---

**Module Path:** `terraform/modules/networking/`
**Status:** Production Ready
**Last Updated:** December 2025
