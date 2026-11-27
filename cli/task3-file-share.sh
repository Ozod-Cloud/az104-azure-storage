#!/bin/bash
set -e

RG=az104-rg7
SHARE=share1
VNET=vnet1
SUBNET=default
SA=$(az storage account list -g $RG --query "[0].name" -o tsv)
KEY=$(az storage account keys list -g $RG -n $SA --query "[0].value" -o tsv)
echo "Storage account: $SA"

# 1. File share share1 (Transaction optimized, no backup)
az storage share-rm create -g $RG --storage-account $SA -n $SHARE --access-tier TransactionOptimized -o none
echo "File share '$SHARE' created"

# 2. Upload file to share1 (before network is locked down)
az storage file upload --account-name $SA --account-key "$KEY" \
  --share-name $SHARE --source ~/lab07-upload/.gitignore -o none
az storage file list --account-name $SA --account-key "$KEY" --share-name $SHARE \
  --query "[].{Name:name, Size:properties.contentLength}" -o table

# 3. VNet vnet1 with default subnet
az network vnet create -g $RG -n $VNET --address-prefix 10.0.0.0/16 \
  --subnet-name $SUBNET --subnet-prefixes 10.0.0.0/24 -o none
echo "VNet '$VNET' created"

# 4. Service endpoint Microsoft.Storage on default subnet
az network vnet subnet update -g $RG --vnet-name $VNET -n $SUBNET --service-endpoints Microsoft.Storage -o none
echo "Service endpoint added"

# 5. Allow vnet1/default on storage account
az storage account network-rule add -g $RG --account-name $SA --vnet-name $VNET --subnet $SUBNET -o none

# 6. Remove all IP rules - only VNet traffic allowed
for IP in $(az storage account network-rule list -g $RG --account-name $SA --query "ipRules[].ipAddressOrRange" -o tsv); do
  az storage account network-rule remove -g $RG --account-name $SA --ip-address $IP -o none
  echo "Removed IP rule: $IP"
done

# 7. Verify network rules
az storage account show -g $RG -n $SA --query "{DefaultAction:networkRuleSet.defaultAction, IPRules:length(networkRuleSet.ipRules), VNetRules:length(networkRuleSet.virtualNetworkRules)}" -o table

# 8. Access test (expected: AuthorizationFailure)
echo "Waiting 60s for network rules to apply..."
sleep 60
echo "--- Access test from Cloud Shell (expected: AuthorizationFailure) ---"
az storage blob list --account-name $SA --account-key "$KEY" -c data -o table 2>&1 | head -5 || true
