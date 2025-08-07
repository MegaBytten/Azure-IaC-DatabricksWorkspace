targetScope = 'resourceGroup'
metadata name = 'Azure Databricks Access Connectors'
metadata description = 'This module deploys an Azure Databricks Access Connector.'
var location string = resourceGroup().location

param managedRgName string // name of rg which dbx will manage 

param workspaceName string

// IAM: Identity and roles
@description('Client ID of the user-assigned managed identity')
param identityID string
@description('Principal ID of the user-assigned managed identity')
param identityPID string
@description('RoleDefinitionId to assign to that identity in the managed RG')
param roleID string

// networking
@description('ID of the Access Connector resource')
param accessConnectorId string
@description('Resource ID of the existing VNet for injection')
param vnetResourceId string
@description('Name of the private subnet in that VNet')
param privateSubnetName string
@description('Name of the public subnet in that VNet')
param publicSubnetName string
param target string


resource dbx 'Microsoft.Databricks/workspaces@2025-03-01-preview' = {
  name: workspaceName
  location: location
  sku: {
    name: 'premium'
    tier: 'Premium'
  }
  tags: {
    env : target
    service : 'databricks'
  }
  properties: {
    defaultCatalog: {
      initialType: 'UnityCatalog'
    }
    managedResourceGroupId: subscriptionResourceId('Microsoft.Resources/resourceGroups', managedRgName)

    // access connector and IAM
    accessConnector: {
      id: accessConnectorId
      identityType: 'UserAssigned'
      userAssignedIdentityId: identityID
    }
    
    // assign permissions / roles to DBX-managed RG and inherited by DBX resources via access connectors
    authorizations: [
      {
        principalId: identityPID
        roleDefinitionId: roleID
      }
    ]

    enhancedSecurityCompliance: {
      automaticClusterUpdate: {
        value: 'Disabled' // or Enabled
      }
      complianceSecurityProfile: {
        complianceStandards: [] //['CANADA_PROTECTED_B', 'CYBER_ESSENTIAL_PLUS', 'FEDRAMP_HIGH', 'HIPAA', 'HITRUST', 'IRAP_PROTECTED', 'ISMAP', 'NONE', 'PCI_DSS']
        value: 'Disabled' // or Enabled
      }
      enhancedSecurityMonitoring: {
        value: 'Disabled' // or Enabled
      }
    }
    
    // Networking: VNet injection
    publicNetworkAccess    : 'Enabled' // allows accessing Workspace over internet
    defaultStorageFirewall : 'Enabled'
    requiredNsgRules       : 'AllRules' // adds outbound to internet egress rules

    parameters: {
      //vnet
      customVirtualNetworkId: {
        value: vnetResourceId
      }
      customPrivateSubnetName: {
        value: privateSubnetName
      }
      customPublicSubnetName: {
        value: publicSubnetName
      }
      enableNoPublicIp: {
        value: true
      }
      storageAccountSkuName: {
        value: 'Standard_LRS'
      }
      
    }
  }
}
