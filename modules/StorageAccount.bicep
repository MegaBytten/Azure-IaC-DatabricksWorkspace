// (resource-group scoped; deploys into whatever RG you target)

@description('Globally-unique name for the storage account')
param selfStorageAccountName string
param target string

var location = resourceGroup().location

resource stAccount 'Microsoft.Storage/storageAccounts@2022-09-01' = {
  name     : selfStorageAccountName
  location : location
  kind     : 'StorageV2'
  sku: {
    name : 'Standard_LRS'
  }
  tags: {
    env : target
    service : 'databricks'
  }
  properties: {
    accessTier: 'Hot'
    isHnsEnabled  : true // ADLS-Gen2 account with abfss:// and HNS
    // networkAcls: {
    //   defaultAction: 'Deny'
    //   bypass: 'AzureServices'
    //   virtualNetworkRules: [
    //     {
    //       id: mySubnetResourceId
    //       action: 'Allow'
    //     }
    //   ]
    // }
  }
}
