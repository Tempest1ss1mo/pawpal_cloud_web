// CORS Configuration for VM User Service
// Add this to your Node.js Express application

const express = require('express');
const cors = require('cors');
const app = express();

// Option 1: Allow all origins (for development/testing)
app.use(cors({
    origin: '*',
    methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization'],
    credentials: true
}));

// Option 2: Allow specific origins (more secure for production)
const corsOptions = {
    origin: [
        'https://storage.googleapis.com',
        'https://storage.cloud.google.com',
        'https://pawpal-webapp.storage.googleapis.com',  // Your bucket URL
        'http://localhost:3000',  // For local testing
        'http://localhost:5001'   // For local Flask app
    ],
    methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization'],
    credentials: true,
    optionsSuccessStatus: 200
};

app.use(cors(corsOptions));

// If not using cors package, add headers manually:
app.use((req, res, next) => {
    // Allow specific origin or * for all
    res.header('Access-Control-Allow-Origin', '*');
    
    // Allow specific methods
    res.header('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS');
    
    // Allow specific headers
    res.header('Access-Control-Allow-Headers', 'Content-Type, Authorization');
    
    // Allow credentials
    res.header('Access-Control-Allow-Credentials', 'true');
    
    // Handle preflight requests
    if (req.method === 'OPTIONS') {
        return res.sendStatus(200);
    }
    
    next();
});

// Your existing routes...
app.get('/api/users', (req, res) => {
    // Your code
});

app.post('/api/users', (req, res) => {
    // Your code
});

// etc...

// Instructions for VM setup:
/*
1. SSH into your VM:
   gcloud compute ssh [YOUR_VM_NAME] --zone=[YOUR_ZONE]

2. Navigate to your user service directory:
   cd /path/to/user-service

3. Install CORS package if not installed:
   npm install cors

4. Edit your main application file (app.js or index.js):
   nano app.js

5. Add the CORS configuration above

6. Restart your service:
   pm2 restart user-service
   # or
   sudo systemctl restart user-service
   # or
   npm restart

7. Test CORS is working:
   curl -H "Origin: https://storage.googleapis.com" \
        -H "Access-Control-Request-Method: GET" \
        -H "Access-Control-Request-Headers: X-Requested-With" \
        -X OPTIONS \
        http://34.9.57.25:3001/api/users \
        -v

8. You should see Access-Control-Allow-* headers in the response
*/
