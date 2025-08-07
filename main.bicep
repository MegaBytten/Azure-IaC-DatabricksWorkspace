metadata name = 'Azure Databricks Access Connectors'
metadata description = 'This module deploys an Azure Databricks Access Connector.'

// sub required for rg creation
// (subscription-scoped orchestrator)
targetScope = 'subscription'

@description('Environment label: dev, staging, prod, etc.')
@allowed([
  'dev'
  'staging'
  'prod'
])
param target string
param firsttime bool

// hard-coded globals
var location = 'uksouth'
var toplevelrg = 'crt-dbx'

// workspace-specific deployments
var dbxWorkspaceName string = 'crt-dbx-workspace-${target}'
var managedRgName = 'crt-dbx-managedrg-${target}'
var dbxUAMIName = 'crt-dbx-uami-${target}'
var accessConnectorName = 'crt-dbx-accessconnector-${target}'

// shared across workspaces in same RG
var externalStorageName = 'testfhirsamplestorage' // no special char
var vnetName = 'crt-dbx-vnet'
var publicIpName = 'crt-dbx-natpip'
var natGatewayName = 'crt-dbx-nat'
var sgName = 'crt-dbx-sg'


// create top-level resource group, contains DBX workspaces > DBX managed RG > DBX resources
resource tlRG 'Microsoft.Resources/resourceGroups@2021-04-01' = {
  name: toplevelrg
  location: location
  tags: {
    env : target
    service : 'databricks'
  }
}

// create storage account which will hold self-hosted ingest data
// needs hierarchical namespace (HNS)
module externalStorageAccountMod 'modules/StorageAccount.bicep' = {
  name : externalStorageName
  scope : tlRG
  params : {
    selfStorageAccountName: externalStorageName
    target: target
  }
}


// 1) Create the UAMI in the managed RG. This will be DBX's identity
module dbxUAMI 'modules/UserAssignedManagedIdentity.bicep' = {
  name: 'createDBXUAMI-${target}'
  scope: tlRG
  params:{
    UAMIName: dbxUAMIName
  }
}

// built-in roleDefinitionId for Storage Blob Data Contributor
// // https://learn.microsoft.com/en-us/azure/role-based-access-control/built-in-roles/storage#storage-blob-data-contributor
var blobDataContributorRole = subscriptionResourceId(
  'Microsoft.Authorization/roleDefinitions',
  'ba92f5b4-2d11-453d-a403-e96b0029c9fe'
)  

// attach Blob Contributor role to DBX's UAMI
module assignBlobRole 'modules/BlobRoleAssignment.bicep' = {
  name: 'assignBlobContributor-${target}'
  scope: resourceGroup(tlRG.name) // the RG where the target storage account lives
  params: {
    storageAccountName: externalStorageName
    principalId: dbxUAMI.outputs.principalId
    roleDefinitionId: blobDataContributorRole
  }  
  dependsOn: [externalStorageAccountMod ]
}  

// build connector with User-Assigned Managed Identity (UAMI) to access storage container, but deploy in DBX-managed rg
module accessConnectorMod 'modules/AccessConnector.bicep' = {
  name: 'createDBXAcessConnector-${target}'
  scope: tlRG
  params: {
    accessConnectorName:accessConnectorName
    location: location
    identityID: dbxUAMI.outputs.identityId
    target: target
  }
  dependsOn: [externalStorageAccountMod, assignBlobRole]
}

module publicIpMod 'modules/PublicIP.bicep' = {
  name: 'createPublicIp'
  scope: tlRG
  params: {
    publicIpName: publicIpName
  }
}

module natGwMod 'modules/NatGateway.bicep' = {
  name: 'createNatGateway'
  scope: tlRG
  params: {
    natGatewayName: natGatewayName
    publicIpId: publicIpMod.outputs.publicIpId
  }
}

module securityGroupMod 'modules/SecurityGroups.bicep' = {
  name: 'createSG'
  scope: tlRG
  params: {
    nsgName:sgName
    firstTime:firsttime
  }
}

// networking: build VNet and Subnets, attaching SGs
module networkMod 'modules/Networks.bicep' = {
  name: 'createDBXVnets'
  scope: tlRG
  params: {
    vnetName: vnetName
    natGatewayId: natGwMod.outputs.natGatewayId
    workersNsgId: securityGroupMod.outputs.workersNsgId
  }
}


// dbx workspace in tlRG with VNet Injection, with managed RG
module workspaceMod 'modules/DBXWorkspace.bicep' = {
  name: 'createDbxWorkspace-${target}'
  scope: tlRG
  params: {
    workspaceName: dbxWorkspaceName
    managedRgName: managedRgName
    target: target

    accessConnectorId: accessConnectorMod.outputs.id
    identityID: dbxUAMI.outputs.identityId
    identityPID : dbxUAMI.outputs.principalId
    roleID: blobDataContributorRole

    vnetResourceId: networkMod.outputs.vnetId
    privateSubnetName: networkMod.outputs.publicSubnetNames['${target}_public']
    publicSubnetName: networkMod.outputs.publicSubnetNames['${target}_private']
  }
  dependsOn: [
    assignBlobRole, networkMod
  ]
}
