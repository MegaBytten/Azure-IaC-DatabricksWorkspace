@description('Required. Region in which to deploy. Defaults to where rg is located.')
param location string = resourceGroup().location

@description('Required. Name of the access connector')
param accessConnectorName string

@description('Required. ID of the UAMI identity')
param identityID string

param target string

// 2) Create the Databricks Access Connector, binding that identity
resource dbxAccConn 'Microsoft.Databricks/accessConnectors@2025-03-01-preview' = {
  name: accessConnectorName
  location: location
  tags: {
    env : target
    service : 'databricks'
  }
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${identityID}': {}
    }
  }
  properties: {}
}

output id string = dbxAccConn.id

