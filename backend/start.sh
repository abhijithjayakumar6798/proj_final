#!/bin/bash

# Write Firebase service account from env variable to file if set
if [ ! -z "$FIREBASE_SERVICE_ACCOUNT" ]; then
    echo "$FIREBASE_SERVICE_ACCOUNT" > /app/firebase_service_account.json
    echo "Firebase credentials written from environment variable"
elif [ ! -z "$FIREBASE_PROJECT_ID" ] && [ ! -z "$FIREBASE_PRIVATE_KEY" ] && [ ! -z "$FIREBASE_CLIENT_EMAIL" ]; then
    python3 -c "
import json, os
d = {
    'type': 'service_account',
    'project_id': os.environ['FIREBASE_PROJECT_ID'],
    'private_key': os.environ['FIREBASE_PRIVATE_KEY'].replace('\\\\n', '\\n'),
    'client_email': os.environ['FIREBASE_CLIENT_EMAIL'],
    'token_uri': 'https://oauth2.googleapis.com/token',
    'private_key_id': os.environ.get('FIREBASE_PRIVATE_KEY_ID', ''),
    'client_id': os.environ.get('FIREBASE_CLIENT_ID', ''),
    'auth_uri': 'https://accounts.google.com/o/oauth2/auth',
    'auth_provider_x509_cert_url': 'https://www.googleapis.com/oauth2/v1/certs',
    'client_x509_cert_url': f'https://www.googleapis.com/robot/v1/metadata/x509/{os.environ[\"FIREBASE_CLIENT_EMAIL\"]}'
}
with open('/app/firebase_service_account.json', 'w') as f:
    json.dump(d, f)
print('Firebase credentials written from individual env vars')
"
else
    echo "WARNING: No Firebase credentials found in environment"
fi

# Start the server
exec uvicorn main:app --host 0.0.0.0 --port 8000