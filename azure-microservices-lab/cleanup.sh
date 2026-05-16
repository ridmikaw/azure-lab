#!/bin/bash
# ============================================================
# SE4010 Azure Lab Cleanup
# WARNING: Permanently deletes all lab resources
# ============================================================

RESOURCE_GROUP="microservices-rg"

echo ""
echo "WARNING: This will permanently delete ALL resources"
echo "in resource group: $RESOURCE_GROUP"
echo ""
echo "Resources that will be deleted:"
az resource list --resource-group "$RESOURCE_GROUP" --output table 2>/dev/null || echo "  (could not list resources)"
echo ""
read -p "Are you sure you have taken all screenshots? Type YES to continue: " CONFIRM

if [ "$CONFIRM" = "YES" ]; then
  echo "Deleting resource group '$RESOURCE_GROUP'..."
  az group delete --name "$RESOURCE_GROUP" --yes
  echo "Cleanup complete. All resources deleted."
else
  echo "Cleanup cancelled."
fi
