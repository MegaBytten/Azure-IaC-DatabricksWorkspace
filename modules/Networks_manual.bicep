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

var subnets = [
  'dev-private-subnet'
  'dev-public-subnet'
  'staging-private-subnet'
  'staging-public-subnet'
  'prod-private-subnet'
  'prod-public-subnet'
]
// /16 address space can be mapped into 2^(20–16)=16 distinct /20 subnets
// consumes 2^32-20 = 4 096 IPs per workspace = 4.1k compute nodes available
// currently each workspace uses 2 /20 subnet. Currently 3 workspaces using 6 of 16 subnets 
var subnetsCIDR = [
  '10.139.0.0/20'    // dev-private
  '10.139.16.0/20'   // dev-public
  '10.139.32.0/20'   // staging-private
  '10.139.48.0/20'   // staging-public
  '10.139.64.0/20'   // prod-private
  '10.139.80.0/20'   // prod-public
]

resource devPrivateSubnet 'Microsoft.Network/virtualNetworks/subnets@2022-01-01' = {
  name: subnets[0]
  parent:vnet
  properties: {
    addressPrefix: subnetsCIDR[0]
    // https://learn.microsoft.com/en-us/azure/virtual-network/virtual-network-service-endpoints-overview#pricing-and-limits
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
        name: 'delegationPrivate'
        properties: {
          serviceName: 'Microsoft.Databricks/workspaces'
        }
      }
    ]
  }
}

resource devPublicSubnet 'Microsoft.Network/virtualNetworks/subnets@2022-01-01' = {
  name: subnets[1]
  parent:vnet
  properties: {
    addressPrefix: subnetsCIDR[1]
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
        name: 'delegationPublic'
        properties: {
          serviceName: 'Microsoft.Databricks/workspaces'
        }
      }
    ]
  }
}

resource stagingPrivateSubnet 'Microsoft.Network/virtualNetworks/subnets@2022-01-01' = {
  name: subnets[2]
  parent:vnet
  properties: {
    addressPrefix: subnetsCIDR[2]
    // https://learn.microsoft.com/en-us/azure/virtual-network/virtual-network-service-endpoints-overview#pricing-and-limits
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
        name: 'delegationPrivate'
        properties: {
          serviceName: 'Microsoft.Databricks/workspaces'
        }
      }
    ]
  }
}

resource stagingPublicSubnet 'Microsoft.Network/virtualNetworks/subnets@2022-01-01' = {
  name: subnets[3]
  parent:vnet
  properties: {
    addressPrefix: subnetsCIDR[3]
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
        name: 'delegationPublic'
        properties: {
          serviceName: 'Microsoft.Databricks/workspaces'
        }
      }
    ]
  }
}

resource prodPrivateSubnet 'Microsoft.Network/virtualNetworks/subnets@2022-01-01' = {
  name: subnets[4]
  parent:vnet
  properties: {
    addressPrefix: subnetsCIDR[4]
    // https://learn.microsoft.com/en-us/azure/virtual-network/virtual-network-service-endpoints-overview#pricing-and-limits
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
        name: 'delegationPrivate'
        properties: {
          serviceName: 'Microsoft.Databricks/workspaces'
        }
      }
    ]
  }
}

resource prodPublicSubnet 'Microsoft.Network/virtualNetworks/subnets@2022-01-01' = {
  name: subnets[5]
  parent:vnet
  properties: {
    addressPrefix: subnetsCIDR[5]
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
        name: 'delegationPublic'
        properties: {
          serviceName: 'Microsoft.Databricks/workspaces'
        }
      }
    ]
  }
}

// 5) outputs
output publicSubnetNames object = {
  dev_private: subnets[0]
  dev_public: subnets[1]
  staging_private: subnets[2]
  staging_public: subnets[3]
  prod_private: subnets[4]
  prod_public: subnets[5]
}

output vnetId string = vnet.id
