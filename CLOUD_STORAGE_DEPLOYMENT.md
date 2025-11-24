# 🌐 PawPal Cloud Storage Deployment Guide

This guide explains how to deploy the PawPal web UI to Google Cloud Storage for static website hosting.

## 📋 Prerequisites

1. **Google Cloud Account** with billing enabled
2. **Google Cloud SDK (gcloud)** installed locally
3. **A Google Cloud Project** created
4. **VM User Service** running at http://34.9.57.25:3001

## 🚀 Quick Deployment

```bash
# 1. Make the deployment script executable
chmod +x deploy-to-gcs.sh

# 2. Run the deployment
./deploy-to-gcs.sh
```

The script will:
- Create a Cloud Storage bucket
- Configure public access
- Upload the static files
- Set up website configuration
- Provide the public URL

## 📝 Step-by-Step Manual Deployment

### Step 1: Set Up Google Cloud

```bash
# Install gcloud SDK (if not installed)
# Visit: https://cloud.google.com/sdk/docs/install

# Login to Google Cloud
gcloud auth login

# Set your project
gcloud config set project YOUR_PROJECT_ID

# Enable required APIs
gcloud services enable storage-api.googleapis.com
```

### Step 2: Create Storage Bucket

```bash
# Set variables
BUCKET_NAME="pawpal-webapp"  # Must be globally unique
REGION="us-central1"

# Create bucket
gsutil mb -l $REGION gs://$BUCKET_NAME

# Enable public access
gsutil iam ch allUsers:objectViewer gs://$BUCKET_NAME

# Configure website
gsutil web set -m index.html -e 404.html gs://$BUCKET_NAME
```

### Step 3: Upload Files

```bash
# Navigate to the static deployment directory
cd static-deploy/

# Upload HTML files
gsutil -h "Content-Type:text/html" \
       -h "Cache-Control:public, max-age=3600" \
       cp *.html gs://$BUCKET_NAME/
```

### Step 4: Configure CORS on VM Backend

⚠️ **CRITICAL**: The VM User Service must have CORS enabled for the static site to work.

#### SSH into your VM:
```bash
gcloud compute ssh YOUR_VM_NAME --zone=YOUR_ZONE
# OR directly:
ssh user@34.9.57.25
```

#### Update your Node.js service:

```javascript
// In your VM's user service (app.js or index.js)
const cors = require('cors');

// Add CORS middleware
app.use(cors({
    origin: '*',  // Or specify your bucket URL
    methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization']
}));
```

#### Install CORS package (if needed):
```bash
npm install cors
```

#### Restart the service:
```bash
pm2 restart user-service
# OR
sudo systemctl restart user-service
```

## 🌐 Access Your Deployed Site

After deployment, your site will be available at:

```
https://storage.googleapis.com/BUCKET_NAME/index.html
```

Example:
```
https://storage.googleapis.com/pawpal-webapp/index.html
```

## 🔧 Testing the Deployment

### 1. Test Static Site Loading
```bash
curl -I https://storage.googleapis.com/YOUR_BUCKET_NAME/index.html
```

### 2. Test CORS from Browser Console
```javascript
// Open browser console on your deployed site
fetch('http://34.9.57.25:3001/api/users')
  .then(response => response.json())
  .then(data => console.log(data))
  .catch(error => console.error('CORS Error:', error));
```

### 3. Test User Registration
```javascript
// In browser console
fetch('http://34.9.57.25:3001/api/users', {
  method: 'POST',
  headers: {
    'Content-Type': 'application/json',
  },
  body: JSON.stringify({
    name: 'Test User',
    email: 'test@example.com',
    role: 'owner',
    phone: '15551234567',
    location: 'New York',
    profile_image_url: 'https://example.com/photo.jpg',
    bio: 'Test bio'
  })
})
.then(response => response.json())
.then(data => console.log(data));
```

## ⚠️ Common Issues and Solutions

### Issue 1: CORS Errors
```
Error: "Access to fetch at 'http://34.9.57.25:3001/api/users' from origin 
'https://storage.googleapis.com' has been blocked by CORS policy"
```

**Solution**: 
- Ensure CORS is properly configured on the VM backend
- Check that the VM service is restarted after adding CORS
- Verify CORS headers with: `curl -I -X OPTIONS http://34.9.57.25:3001/api/users`

### Issue 2: 403 Forbidden on Bucket
```
Error: "403 Forbidden" when accessing the website
```

**Solution**:
```bash
# Make bucket public
gsutil iam ch allUsers:objectViewer gs://$BUCKET_NAME

# Remove public access prevention
gcloud storage buckets update gs://$BUCKET_NAME --no-public-access-prevention
```

### Issue 3: Mixed Content Warning
```
Error: "Mixed Content: The page was loaded over HTTPS, but requested an 
insecure resource 'http://34.9.57.25:3001/'"
```

**Solution**:
- This is a browser security feature
- For production, the VM backend should also use HTTPS
- For testing, you can temporarily allow mixed content in your browser

### Issue 4: Site Not Loading
```
Error: "This site can't be reached"
```

**Solution**:
```bash
# Check if files are uploaded
gsutil ls gs://$BUCKET_NAME/

# Check website configuration
gsutil web get gs://$BUCKET_NAME

# Ensure index.html exists
gsutil cat gs://$BUCKET_NAME/index.html | head
```

## 🔒 Security Considerations

### For Development/Testing:
- CORS origin: `*` (allows all origins)
- Public bucket access
- HTTP backend is acceptable

### For Production:
1. **Restrict CORS origins** to your specific domain
2. **Use HTTPS** for the backend API
3. **Implement authentication** tokens
4. **Add rate limiting** on the backend
5. **Use Cloud CDN** for better performance

## 📊 Monitoring

### Check Bucket Metrics:
```bash
# View bucket size
gsutil du -s gs://$BUCKET_NAME

# List all files
gsutil ls -la gs://$BUCKET_NAME

# View access logs (if enabled)
gsutil logging get gs://$BUCKET_NAME
```

### Enable Logging:
```bash
# Create a log bucket
gsutil mb gs://$BUCKET_NAME-logs

# Enable logging
gsutil logging set on -b gs://$BUCKET_NAME-logs gs://$BUCKET_NAME
```

## 🚀 Advanced Configuration

### Custom Domain Setup

1. **Verify domain ownership** in Google Search Console
2. **Create CNAME record**:
   ```
   pawpal.yourdomain.com -> c.storage.googleapis.com
   ```
3. **Rename bucket** to match domain:
   ```bash
   gsutil mb gs://pawpal.yourdomain.com
   ```

### Enable Cloud CDN

```bash
# Create a load balancer backend bucket
gcloud compute backend-buckets create pawpal-backend \
    --gcs-bucket-name=$BUCKET_NAME

# Create URL map
gcloud compute url-maps create pawpal-lb \
    --default-backend-bucket=pawpal-backend

# Create HTTP(S) proxy
gcloud compute target-http-proxies create pawpal-proxy \
    --url-map=pawpal-lb

# Create forwarding rule
gcloud compute forwarding-rules create pawpal-http \
    --target-http-proxy=pawpal-proxy \
    --ports=80 \
    --global
```

### Set Cache Headers

```bash
# Update existing files with cache headers
gsutil -m setmeta -h "Cache-Control:public, max-age=3600" gs://$BUCKET_NAME/*.html
gsutil -m setmeta -h "Cache-Control:public, max-age=86400" gs://$BUCKET_NAME/*.css
gsutil -m setmeta -h "Cache-Control:public, max-age=86400" gs://$BUCKET_NAME/*.js
```

## 📈 Cost Estimation

### Google Cloud Storage Costs (per month):
- **Storage**: $0.020 per GB
- **Network**: $0.12 per GB (egress)
- **Operations**: $0.005 per 10,000 operations

### Example for small site:
- 10 MB storage: ~$0.0002
- 1000 visits (10 GB transfer): ~$1.20
- 100,000 operations: ~$0.05
- **Total**: ~$1.25/month

## 🔄 Update Deployment

To update your deployed site:

```bash
# 1. Make changes to static-deploy/index.html

# 2. Re-upload the file
gsutil cp static-deploy/index.html gs://$BUCKET_NAME/

# 3. Clear CDN cache (if using CDN)
gcloud compute url-maps invalidate-cdn-cache pawpal-lb \
    --path="/index.html"
```

## 📝 Validation Checklist

- [ ] Google Cloud SDK installed and configured
- [ ] Storage bucket created and public
- [ ] Static files uploaded successfully
- [ ] Website configuration set (index.html, 404.html)
- [ ] CORS enabled on VM backend service
- [ ] Site accessible via public URL
- [ ] Login functionality works
- [ ] Registration functionality works
- [ ] No CORS errors in browser console

## 🎉 Success Criteria

Your deployment is successful when:
1. ✅ Site loads at https://storage.googleapis.com/BUCKET_NAME/index.html
2. ✅ Users can register new accounts
3. ✅ Users can login with name and email
4. ✅ No CORS errors in browser console
5. ✅ Navigation updates after login (shows logout button)

## 📞 Troubleshooting Support

If you encounter issues:

1. **Check VM Backend**:
   ```bash
   curl http://34.9.57.25:3001/api/users
   ```

2. **Check Bucket Status**:
   ```bash
   gsutil ls -L gs://$BUCKET_NAME
   ```

3. **View Browser Console** for JavaScript errors

4. **Test CORS Headers**:
   ```bash
   curl -H "Origin: https://storage.googleapis.com" \
        -I http://34.9.57.25:3001/api/users
   ```

---

## 📚 Additional Resources

- [Google Cloud Storage Documentation](https://cloud.google.com/storage/docs)
- [Hosting a Static Website](https://cloud.google.com/storage/docs/hosting-static-website)
- [CORS Configuration](https://cloud.google.com/storage/docs/configuring-cors)
- [Cloud CDN Documentation](https://cloud.google.com/cdn/docs)

---

**Last Updated**: November 2024
**Version**: 1.0
**Status**: Production Ready for Cloud Storage Deployment
