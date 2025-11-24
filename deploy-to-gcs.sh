#!/bin/bash

# PawPal - Google Cloud Storage Deployment Script
# This script deploys the static web UI to Google Cloud Storage

echo "🚀 PawPal Cloud Storage Deployment"
echo "=================================="
echo ""

# Configuration
BUCKET_NAME="pawpal-webapp"  # Change this to your bucket name
REGION="us-central1"          # Change to your preferred region
PROJECT_ID=""                 # Will be set from gcloud config

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Check if gcloud is installed
if ! command -v gcloud &> /dev/null; then
    echo -e "${RED}❌ gcloud CLI is not installed${NC}"
    echo "Please install Google Cloud SDK first:"
    echo "https://cloud.google.com/sdk/docs/install"
    exit 1
fi

# Get current project
PROJECT_ID=$(gcloud config get-value project 2>/dev/null)
if [ -z "$PROJECT_ID" ]; then
    echo -e "${YELLOW}⚠️  No project set${NC}"
    echo "Please set your project:"
    echo "  gcloud config set project YOUR_PROJECT_ID"
    exit 1
fi

echo -e "${BLUE}Project: $PROJECT_ID${NC}"
echo -e "${BLUE}Bucket: gs://$BUCKET_NAME${NC}"
echo -e "${BLUE}Region: $REGION${NC}"
echo ""

# Step 1: Create bucket if it doesn't exist
echo -e "${YELLOW}Step 1: Checking bucket...${NC}"
if gsutil ls -b gs://$BUCKET_NAME &> /dev/null; then
    echo -e "${GREEN}✅ Bucket already exists${NC}"
else
    echo "Creating bucket..."
    gsutil mb -p $PROJECT_ID -l $REGION gs://$BUCKET_NAME
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Bucket created${NC}"
    else
        echo -e "${RED}❌ Failed to create bucket${NC}"
        echo "Try a different bucket name (must be globally unique)"
        exit 1
    fi
fi

# Step 2: Enable public access
echo ""
echo -e "${YELLOW}Step 2: Configuring public access...${NC}"
echo "Making bucket publicly readable..."

# Remove any existing public access prevention
gcloud storage buckets update gs://$BUCKET_NAME --no-public-access-prevention 2>/dev/null

# Grant public read access
gsutil iam ch allUsers:objectViewer gs://$BUCKET_NAME
if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ Public access configured${NC}"
else
    echo -e "${YELLOW}⚠️  Public access might already be configured${NC}"
fi

# Step 3: Configure website settings
echo ""
echo -e "${YELLOW}Step 3: Configuring website settings...${NC}"
gsutil web set -m index.html -e 404.html gs://$BUCKET_NAME
echo -e "${GREEN}✅ Website configuration set${NC}"

# Step 4: Create 404 page
echo ""
echo -e "${YELLOW}Step 4: Creating 404 page...${NC}"
cat > static-deploy/404.html << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>404 - Page Not Found</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            display: flex;
            justify-content: center;
            align-items: center;
            height: 100vh;
            margin: 0;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
        }
        .container {
            text-align: center;
        }
        h1 {
            font-size: 5rem;
            margin: 0;
        }
        p {
            font-size: 1.5rem;
        }
        a {
            color: white;
            text-decoration: underline;
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>404</h1>
        <p>Page not found</p>
        <p><a href="/">Return to Home</a></p>
    </div>
</body>
</html>
EOF
echo -e "${GREEN}✅ 404 page created${NC}"

# Step 5: Upload files
echo ""
echo -e "${YELLOW}Step 5: Uploading files...${NC}"

# Upload HTML files
gsutil -h "Content-Type:text/html" \
       -h "Cache-Control:public, max-age=3600" \
       cp static-deploy/*.html gs://$BUCKET_NAME/

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ Files uploaded successfully${NC}"
else
    echo -e "${RED}❌ Upload failed${NC}"
    exit 1
fi

# Step 6: Set CORS configuration
echo ""
echo -e "${YELLOW}Step 6: Setting CORS configuration...${NC}"

cat > cors-config.json << 'EOF'
[
  {
    "origin": ["*"],
    "method": ["GET", "POST", "PUT", "DELETE", "OPTIONS"],
    "responseHeader": ["Content-Type", "Authorization"],
    "maxAgeSeconds": 3600
  }
]
EOF

gsutil cors set cors-config.json gs://$BUCKET_NAME
echo -e "${GREEN}✅ CORS configured${NC}"

# Clean up
rm cors-config.json

# Step 7: Display access information
echo ""
echo "=========================================="
echo -e "${GREEN}✅ Deployment Complete!${NC}"
echo "=========================================="
echo ""
echo -e "${BLUE}Your website is available at:${NC}"
echo ""
echo "  🌐 https://storage.googleapis.com/$BUCKET_NAME/index.html"
echo ""
echo "  🌐 https://storage.cloud.google.com/$BUCKET_NAME/index.html"
echo ""

# Optional: Set up custom domain
echo -e "${YELLOW}Optional: Custom Domain Setup${NC}"
echo "To use a custom domain:"
echo "1. Verify domain ownership in Cloud Console"
echo "2. Create a CNAME record pointing to:"
echo "   c.storage.googleapis.com"
echo "3. Update bucket name to match domain"
echo ""

# Display backend requirements
echo -e "${YELLOW}⚠️  Important: Backend Configuration${NC}"
echo "The VM User Service must have CORS enabled to work with this deployment."
echo ""
echo "On your VM, update the User Service to add CORS headers:"
echo "1. SSH into your VM: gcloud compute ssh [VM_NAME]"
echo "2. Edit your Node.js service to add CORS"
echo "3. Restart the service"
echo ""

# Test the deployment
echo -e "${YELLOW}Testing deployment...${NC}"
curl -s -o /dev/null -w "HTTP Status: %{http_code}\n" https://storage.googleapis.com/$BUCKET_NAME/index.html

echo ""
echo -e "${GREEN}Deployment script completed!${NC}"
