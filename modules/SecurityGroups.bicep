// https://learn.microsoft.com/en-us/azure/templates/microsoft.network/networksecuritygroups?pivots=deployment-language-bicep
@description('Name of the Network Security Group to create')
param nsgName string

@description('Location for all resources')
param location string = resourceGroup().location
param firstTime bool

resource dbxNsgExisting 'Microsoft.Network/networkSecurityGroups@2022-01-01' existing = if (!firstTime) {
  name: nsgName
}

resource dbxNsgNew 'Microsoft.Network/networkSecurityGroups@2022-01-01' = if (firstTime) {
  name: nsgName
  location: location
  tags: {
    service : 'databricks'
  }
  properties: {
    securityRules: [
      // default, pre-populated rules from Azure:
      // inbound AllowVnetInBound 6500
      // inbound AllowAzureLoadBalancerInBound 65001
      // inbound DenyAllInBound 65500
      // outbound AllowVnetOutBound 65000
      // outbound AllowInternetOutBound 65001
      // outbound DenyAllOutBound 65500

      // custom rules:
      // Inbound rules
      {
        name: 'databricks-worker-to-worker'
        properties: {
          description: 'Allow Databricks intra-worker traffic'
          protocol: '*'
          sourcePortRange: '*'
          destinationPortRange: '*'
          sourceAddressPrefix: 'VirtualNetwork'
          destinationAddressPrefix: 'VirtualNetwork'
          access: 'Allow'
          direction: 'Inbound'
          priority: 200
        }

        // Outbound rules
      }
    ]
  }
}

output workersNsgId string = ((firstTime) ? dbxNsgNew.id : dbxNsgExisting.id)
