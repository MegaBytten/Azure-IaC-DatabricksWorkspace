targetScope = 'resourceGroup'

param UAMIName string
var location = resourceGroup().location

resource UAMI 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  name: UAMIName
  location: location
}

output identityId string = UAMI.id
output principalId string = UAMI.properties.principalId
