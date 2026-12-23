import os
from datetime import timedelta

class Config:
    SQLALCHEMY_DATABASE_URI = os.environ.get("DATABASE_URL", "sqlite:///society.db")
    JWT_SECRET_KEY = os.environ.get("JWT_SECRET_KEY", "dev-change-me")
    # default is only 15 minutes, which would log people out constantly
    JWT_ACCESS_TOKEN_EXPIRES = timedelta(days=30)
