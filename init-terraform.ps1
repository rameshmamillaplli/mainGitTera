param(
  [string]$ResourceGroupName = $env:TF_BACKEND_RESOURCE_GROUP,
  [string]$StorageAccountName = $env:TF_BACKEND_STORAGE_ACCOUNT,
  [string]$ContainerName = $env:TF_BACKEND_CONTAINER,
  [string]$Key = $env:TF_BACKEND_KEY,
  [switch]$MigrateState
)

$missing = @(
  @("TF_BACKEND_RESOURCE_GROUP", $ResourceGroupName),
  @("TF_BACKEND_STORAGE_ACCOUNT", $StorageAccountName),
  @("TF_BACKEND_CONTAINER", $ContainerName),
  @("TF_BACKEND_KEY", $Key)
) | Where-Object { [string]::IsNullOrWhiteSpace($_[1]) }

if ($missing.Count -gt 0) {
  $names = ($missing | ForEach-Object { $_[0] }) -join ", "
  throw "Missing remote backend settings: $names. Pass them as parameters or set matching environment variables."
}

az account show *> $null
if ($LASTEXITCODE -ne 0) {
  az login
  if ($LASTEXITCODE -ne 0) {
    throw "Azure CLI login failed."
  }
}

$terraformArgs = @(
  "init",
  "-input=false",
  "-reconfigure",
  "-backend-config=resource_group_name=$ResourceGroupName",
  "-backend-config=storage_account_name=$StorageAccountName",
  "-backend-config=container_name=$ContainerName",
  "-backend-config=key=$Key",
  "-backend-config=use_cli=true",
  "-backend-config=use_oidc=false",
  "-backend-config=use_azuread_auth=true"
)

if ($MigrateState) {
  $terraformArgs += "-migrate-state"
  $terraformArgs = $terraformArgs | Sort-Object {
    if ($_ -eq "-migrate-state") { 0 } else { 1 }
  }
  $terraformArgs = @("init", "-migrate-state", "-input=false") + ($terraformArgs | Where-Object { $_ -ne "init" -and $_ -ne "-input=false" -and $_ -ne "-reconfigure" })
}

& terraform @terraformArgs
if ($LASTEXITCODE -ne 0) {
  exit $LASTEXITCODE
}
