#!/bin/bash

RESOURCE_GROUP="rg-starforge-devops"
LOCATION="canadacentral"

VNET_NAME="vnet-starforge"
SUBNET_NAME="subnet-app"

NSG_NAME="nsg-app"

PUBLIC_IP_NAME="pip-app"

NIC_NAME="nic-app"

VM_NAME="vm-starforge"

USERNAME="rm561928"

echo "Criando Resource Group..."
az group create \
    --name $RESOURCE_GROUP \
    --location $LOCATION

echo "Criando VNET..."
az network vnet create \
    --resource-group $RESOURCE_GROUP \
    --name $VNET_NAME \
    --address-prefix 10.0.0.0/16 \
    --subnet-name $SUBNET_NAME \
    --subnet-prefix 10.0.1.0/24

echo "Criando NSG..."
az network nsg create \
    --resource-group $RESOURCE_GROUP \
    --name $NSG_NAME

echo "Criando regras do NSG..."

az network nsg rule create \
    --resource-group $RESOURCE_GROUP \
    --nsg-name $NSG_NAME \
    --name AllowSSH \
    --priority 100 \
    --access Allow \
    --protocol Tcp \
    --direction Inbound \
    --destination-port-ranges 22

az network nsg rule create \
    --resource-group $RESOURCE_GROUP \
    --nsg-name $NSG_NAME \
    --name AllowHTTP \
    --priority 110 \
    --access Allow \
    --protocol Tcp \
    --direction Inbound \
    --destination-port-ranges 80

az network nsg rule create \
    --resource-group $RESOURCE_GROUP \
    --nsg-name $NSG_NAME \
    --name AllowHTTPS \
    --priority 120 \
    --access Allow \
    --protocol Tcp \
    --direction Inbound \
    --destination-port-ranges 443

az network nsg rule create \
    --resource-group $RESOURCE_GROUP \
    --nsg-name $NSG_NAME \
    --name AllowSpring \
    --priority 130 \
    --access Allow \
    --protocol Tcp \
    --direction Inbound \
    --destination-port-ranges 8080

echo "Criando IP Público..."
az network public-ip create \
    --resource-group $RESOURCE_GROUP \
    --name $PUBLIC_IP_NAME \
    --sku Standard \
    --allocation-method Static

echo "Criando NIC..."
az network nic create \
    --resource-group $RESOURCE_GROUP \
    --name $NIC_NAME \
    --vnet-name $VNET_NAME \
    --subnet $SUBNET_NAME \
    --network-security-group $NSG_NAME \
    --public-ip-address $PUBLIC_IP_NAME

echo "Criando VM..."
az vm create \
    --resource-group $RESOURCE_GROUP \
    --name $VM_NAME \
    --image Ubuntu2204 \
    --size Standard_B2as_v2 \
    --admin-username $USERNAME \
    --generate-ssh-keys \
    --nics $NIC_NAME \
    --custom-data cloud-init.sh

echo "Instalando dependências..."

az vm run-command invoke \
    --resource-group $RESOURCE_GROUP \
    --name $VM_NAME \
    --command-id RunShellScript \
    --scripts "
sudo apt-get update
sudo apt-get install -y ca-certificates curl gnupg git nano
curl -fsSL https://get.docker.com | sudo sh
sudo systemctl enable docker
sudo systemctl start docker
"

echo "Obtendo IP..."
az vm list-ip-addresses \
    --resource-group $RESOURCE_GROUP \
    --name $VM_NAME \
    --output table

