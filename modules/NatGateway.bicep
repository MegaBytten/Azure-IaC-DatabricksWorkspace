@description('Name of the NAT Gateway')
param natGatewayName string

param location string = resourceGroup().location

@description('ID of the Public IP to associate')
param publicIpId string

resource natGw 'Microsoft.Network/natGateways@2022-01-01' = {
  name: natGatewayName
  location: location
  sku: {
    name: 'Standard'
  }
  tags: {
    service : 'databricks'
  }
  properties: {
    publicIpAddresses: [
      {
        id: publicIpId
      }
    ]
  }
}

output natGatewayId string = natGw.id
