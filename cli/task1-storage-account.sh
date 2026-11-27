#!/bin/bash
set -e

RG=az104-rg7
LOCATION=eastus
SA=az104st$RANDOM$RANDOM

read -p "Lab VM browser IP (ifconfig.me): " BROWSER_IP
CLOUDSHELL_IP=$(curl -s ifconfig.me)
echo "Storage account: $SA"
echo "Cloud Shell IP:  $CLOUDSHELL_IP"

# Steps 1-8: RG + storage account (Standard, RA-GRS, public access disabled)
az group create -n $RG -l $LOCATION -o table

az storage account create -g $RG -n $SA -l $LOCATION \
  --kind StorageV2 --sku Standard_RAGRS \
  --public-network-access Disabled \
  --min-tls-version TLS1_2 -o none
echo "Storage account created"

# Step 6: Data protection defaults (soft delete 7 days)
az storage account blob-service-properties update -g $RG --account-name $SA \
  --enable-delete-retention true --delete-retention-days 7 \
  --enable-container-delete-retention true --container-delete-retention-days 7 -o none
az storage account file-service-properties update -g $RG --account-name $SA \
  --enable-delete-retention true --delete-retention-days 7 -o none
echo "Soft delete configured (7 days)"

# Step 11: Enable from selected networks + client IPs
az storage account update -g $RG -n $SA \
  --public-network-access Enabled --default-action Deny -o none
az storage account network-rule add -g $RG --account-name $SA --ip-address $BROWSER_IP -o none
az storage account network-rule add -g $RG --account-name $SA --ip-address $CLOUDSHELL_IP -o none
echo "Network rules added"

# Step 13: Lifecycle rule Movetocool (30 days -> Cool)
cat > lifecycle-policy.json <<EOF
{
  "rules": [
    {
      "enabled": true,
      "name": "Movetocool",
      "type": "Lifecycle",
      "definition": {
        "actions": {
          "baseBlob": {
            "tierToCool": { "daysAfterModificationGreaterThan": 30 }
          }
        },
        "filters": { "blobTypes": [ "blockBlob" ] }
      }
    }
  ]
}
EOF
az storage account management-policy create -g $RG --account-name $SA --policy @lifecycle-policy.json -o none
echo "Lifecycle rule Movetocool created"

# Verify (steps 10-13)
az storage account show -g $RG -n $SA --query "{Name:name, Sku:sku.name, Kind:kind, PublicAccess:publicNetworkAccess, DefaultAction:networkRuleSet.defaultAction, Primary:primaryLocation, Secondary:secondaryLocation}" -o table
az storage account network-rule list -g $RG --account-name $SA --query "ipRules[].{IP:ipAddressOrRange, Action:action}" -o table
az storage account management-policy show -g $RG --account-name $SA --query "policy.rules[].{Rule:name, Days:definition.actions.baseBlob.tierToCool.daysAfterModificationGreaterThan}" -o table