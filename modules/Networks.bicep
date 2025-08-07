targetScope = 'resourceGroup'

// location for VNet and subnets
param rgLocation      string = resourceGroup().location

@description('The virtual network name')
param vnetName        string

@description('The VNet address space')
param vnetAddressPrefix string = '10.139.0.0/16' //2^(32–16) = 65 536

@description('NAT gateway resource ID')
param natGatewayId    string

@description('Worker NSG resource ID')
param workersNsgId    string

resource vnet 'Microsoft.Network/virtualNetworks@2022-01-01' = {
  name:     vnetName
  location: rgLocation
  tags: {
    env     : 'shared'
    service : 'databricks'
  }
  properties: {
    addressSpace: {
      addressPrefixes: [
        vnetAddressPrefix
      ]
    }
  }
}


// creating subnets
var subnets = [
  'dev-public'
  'dev-private'
  'staging-public'
  'staging-private'
  'prod-public'
  'prod-private'
]

// /16 address space can be mapped into 2^(20–16)=16 distinct /20 subnets
// consumes 2^32-20 = 4 096 IPs per workspace = 4.1k compute nodes available
// currently each workspace uses 2 /20 subnet. Currently 3 workspaces using 6 of 16 /20 subnets 
var subnetsCIDR = [
  '10.139.0.0/20'    // dev-public
  '10.139.16.0/20'   // dev-private
  '10.139.32.0/20'   // staging-public
  '10.139.48.0/20'   // staging-private
  '10.139.64.0/20'   // prod-public
  '10.139.80.0/20'   // prod-private
]

@batchSize(1) // required to prevent overwhelming ARM's vnet single update limitation
resource subnetsResource 'Microsoft.Network/virtualNetworks/subnets@2022-01-01' = [
  for (subnetName, i) in subnets:{
    name: subnetName
    parent: vnet
    properties: {
      addressPrefix: subnetsCIDR[i]
      serviceEndpoints: [
        {
          service: 'Microsoft.Storage'
        }
      ]
      networkSecurityGroup: {
        id: workersNsgId
      }
      natGateway: {
        id: natGatewayId
      }
      delegations: [
        {
          name: contains(toLower(subnetName), 'public')
            ? 'delegationPublic'
            : 'delegationPrivate'
          properties: {
            serviceName: 'Microsoft.Databricks/workspaces'
          }
        }
      ]
    }
  }
]

// 5) outputs
output publicSubnetNames object = {
  dev_public: subnets[0]
  dev_private: subnets[1]
  staging_public: subnets[2]
  staging_private: subnets[3]
  prod_public: subnets[4]
  prod_private: subnets[5]
}

output vnetId string = vnet.id
