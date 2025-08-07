targetScope = 'resourceGroup'

@description('The name of the storage account (in this RG) to assign the role on.')
param storageAccountName string

@description('The principalId (UAMI or SPN) to which the role is granted.')
param principalId string

@description('The fully qualified roleDefinitionId to assign (e.g. /subscriptions/{sub}/providers/Microsoft.Authorization/roleDefinitions/{guid}).')
param roleDefinitionId string

// Reference the existing Storage Account in *this* RG:
resource st 'Microsoft.Storage/storageAccounts@2022-09-01' existing = {
  name: storageAccountName
}

// Generate a deterministic GUID for the role-assignment name
// Azure requires the name of a Microsoft.Authorization/roleAssignments resource to be a GUID
var raName = guid(
  st.id, // ensure uniqueness per-storage-account
  principalId, // and per-principal
  roleDefinitionId // and per-role
)

// Create the role assignment under the storage account’s scope:
resource roleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: raName
  scope: st
  properties: {
    principalId: principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: roleDefinitionId
  }
}
