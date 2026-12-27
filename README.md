# Society Management System

Flutter app (`app/`) with a Flask API (`backend/`).

## Run
```
cd backend
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt
flask db upgrade
flask run --debug
```
In a second terminal, from the repository root:
```
powershell -ExecutionPolicy Bypass -File .\run_app.ps1
```

## Features
| | Admin | Staff | Resident |
|---|---|---|---|
| Announcements | manage | manage | read |
| Complaints | view all, set status | view all, set status | file; see public and own |
| Visitors | view | view | submit |

## Before deploying
- Set a real `JWT_SECRET_KEY`
- Point `baseUrl` in `app/lib/services/api.dart` to an https:// address
- Remove `android:usesCleartextTraffic` from AndroidManifest.xml
