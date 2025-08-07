## Setting up local environment to deploy
```sh
az account show
az login
```

## linting and compilation testing
```sh
az bicep build --file ./main.bicep 
# az bicep lint
```

# Deploying IaC Bicep to Azure

## what-if, preview infrastructure changes
```sh
az deployment sub what-if \
    --location uksouth \
    --template-file main.bicep \
    --parameters target=dev

az deployment sub what-if \
    --location uksouth \
    --template-file main.bicep \
    --parameters target=staging
```

## Deploy
Takes approximately 10 mins to deploy. add `--debug` option for full error stack trace. If passing in parameters, best to use a @parameters.json.
```sh
az deployment sub create \
  --location uksouth \
  --template-file main.bicep \
  --parameters target=dev firsttime=true

az deployment sub create \
  --location uksouth \
  --template-file main.bicep \
  --parameters target=staging firsttime=false
```

## Check if storage name is available before use in DBX Workspace
```sh
az storage account check-name \
  --name iclukdriminderdbxmngstrg \
  --query nameAvailable
```

## After deploying DBX workspace, configure to disable defaultStorageFirewall on Managed Storage Account
This is required for the DBX Control plane to access our Storage account. Awful work from DBX that the defaultStorageFirewall setting cannot be configured as 'Disabled' at workspace creation if passing in an AccessConnector. Must be manually updated = 'Disabled' after workspace creation through the following `az CLI` command.
```sh
az databricks workspace update \
  --resource-group dbx-trial \
  --name dbx-workspace \
  --default-storage-firewall Disabled
```

Notes:
* Storage access connector REQUIRES the storage account to be in the same resource group
* Bicep/ARM deployments are incremental and never attempt overwrite (even failed/interrupted resources). 'ghost' resources are a problem
* COMPLETE MODE = ARM purge any resources you can deploy ONLY a resource-specific .bicep file at resource group level in complete mode:

complete mode example:
* Complete mode deletes any resource in that RG not declared in the template (so it will remove the bad assignment and then recreate the correct one).
* Caution: it will also delete all other resources in that RG that aren’t in your template—so only do this if that RG is solely for role-assignments or you’re comfortable re-declaring everything there.
```sh
az deployment group create \
  --resource-group <toplevelrg> \
  --mode Complete \
  --template-file BlobRoleAssignment.bicep \
  --parameters \
      storageAccountName=<accountName> \
      principalId=<UAMI-principal-id> \
      roleDefinitionId=<role-GUID-ID>
```



Setting up external location:
* need to use .dfs.core not .blob.core for path
abfss://<container>@<account>.dfs.core.windows.net/
eg. abfss://wompus@tempdbxstrg.dfs.core.windows.net/
