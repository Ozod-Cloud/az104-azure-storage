#!/bin/bash
set -e

RG=az104-rg7
CONTAINER=data
BLOB=securitytest/.gitignore
SA=$(az storage account list -g $RG --query "[0].name" -o tsv)
KEY=$(az storage account keys list -g $RG -n $SA --query "[0].value" -o tsv)   # Key 1
echo "Storage account: $SA"

# 1. Container 'data' (private - no anonymous access)
az storage container-rm create -g $RG --storage-account $SA -n $CONTAINER --public-access off -o none
echo "Container '$CONTAINER' created (private)"

# 2. Time-based retention policy - 180 days
az storage container immutability-policy create -g $RG --account-name $SA -c $CONTAINER --period 180 -o none
az storage container immutability-policy show -g $RG --account-name $SA -c $CONTAINER \
  --query "{Days:immutabilityPeriodSinceCreationInDays, State:state}" -o table

# 3. Upload test file to 'securitytest' folder (Block blob, Hot tier)
mkdir -p ~/lab07-upload
echo "# AZ-104 Lab 07 - test file for blob upload" > ~/lab07-upload/.gitignore
az storage blob upload --account-name $SA --account-key "$KEY" \
  -c $CONTAINER -n $BLOB -f ~/lab07-upload/.gitignore \
  --type block --tier Hot --overwrite -o none
az storage blob list --account-name $SA --account-key "$KEY" -c $CONTAINER \
  --query "[].{Name:name, Tier:properties.blobTier, Type:properties.blobType}" -o table

# 4. Anonymous access test (expected: PublicAccessNotPermitted / ResourceNotFound)
URL="https://$SA.blob.core.windows.net/$CONTAINER/$BLOB"
echo "--- Anonymous access test ---"
curl -s --max-time 10 "$URL"; echo

# 5. SAS token: Key 1, Read only, valid from yesterday to tomorrow
START=$(date -u -d '-1 day' '+%Y-%m-%dT%H:%MZ')
EXPIRY=$(date -u -d '+1 day' '+%Y-%m-%dT%H:%MZ')
SAS_URL=$(az storage blob generate-sas --account-name $SA --account-key "$KEY" \
  -c $CONTAINER -n $BLOB --permissions r \
  --start $START --expiry $EXPIRY --https-only --full-uri -o tsv)

echo "--- SAS access test (expected: file content) ---"
curl -s --max-time 10 "$SAS_URL"; echo
echo
echo "Blob SAS URL (open in InPrivate window):"
echo "$SAS_URL"