@description('Name of the Public IP')
param publicIpName string = 'publicIP-dbx'

param location string = resourceGroup().location

resource publicIp 'Microsoft.Network/publicIPAddresses@2022-01-01' = {
  name: publicIpName
  location: location
  tags: {
    service : 'databricks'
  }
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
  }
  
}

output publicIpId string = publicIp.id
