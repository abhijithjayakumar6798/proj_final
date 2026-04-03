"""
Firebase JWT authentication middleware for FastAPI.
Credentials are written to file by start.sh from environment variables.
"""

import os
import logging
import firebase_admin
from firebase_admin import auth as firebase_auth, credentials
from fastapi import HTTPException, Security
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

logger = logging.getLogger(__name__)

if not firebase_admin._apps:
    service_account_file = os.path.join(
        os.path.dirname(__file__), 'firebase_service_account.json'
    )
    if not os.path.exists(service_account_file):
        raise RuntimeError(
            "firebase_service_account.json not found. "
            "Set FIREBASE_SERVICE_ACCOUNT or FIREBASE_PROJECT_ID + "
            "FIREBASE_PRIVATE_KEY + FIREBASE_CLIENT_EMAIL in Railway variables."
        )
    cred = credentials.Certificate(service_account_file)
    firebase_admin.initialize_app(cred)
    logger.info("Firebase initialized successfully")

security = HTTPBearer(auto_error=False)


def get_current_user(
    credentials: HTTPAuthorizationCredentials = Security(security),
) -> dict:
    if credentials is None:
        raise HTTPException(status_code=401, detail="Not authenticated.")
    try:
        return firebase_auth.verify_id_token(credentials.credentials)
    except Exception as e:
        logger.warning(f"Token verification failed: {e}")
        raise HTTPException(status_code=401, detail="Invalid or expired token.")


def get_user_id(user: dict) -> str:
    return user.get("uid", "")