# Society Management System

```
society-app/
  backend/     Flask API (auth, society, resident approval)
  app_src/     Flutter source files (copied into app/ by setup_app.ps1)
  app/         Flutter project (created by setup_app.ps1)
  setup_app.ps1, run_app.ps1
```

## 1. Extract
Extract this zip INTO your existing society-app folder (choose that folder as the
destination so it merges with `backend`, not into a new sub-folder). Your venv,
migrations and database are not touched.

## 2. Backend (terminal 1)
```
cd backend
venv\Scripts\activate
pip install -r requirements.txt
flask run --debug
```
No database changes this time, so no migrations are needed.

## 3. Flutter app (terminal 2, first time only)
```
cd "E:\Codes\VS Code\Projects\society-app"
powershell -ExecutionPolicy Bypass -File .\setup_app.ps1
```

## 4. Run on the phone (every time)
```
powershell -ExecutionPolicy Bypass -File .\run_app.ps1
```
Pick your phone if it asks for a device. First build takes several minutes.
Press `r` to hot reload, `q` to quit.

## What the app does
- Create society (admin): gets a society code to share
- Join society (resident): register with the code, waits for approval
- Admin: sees pending requests, approves or rejects, lists and removes residents
- Login stays saved; Logout button in the top bar

## Before deploying
- Set a real `JWT_SECRET_KEY` environment variable
- Switch `baseUrl` in app/lib/api.dart to your https:// server address
- Remove `android:usesCleartextTraffic` from AndroidManifest.xml


## Roles
| | Admin | Staff | Resident |
|---|---|---|---|
| See society code, pending requests, residents | yes | yes | no |
| Approve / reject pending requests | yes | yes | no |
| Add residents directly | yes | no | no |
| Remove existing residents | yes | no | no |
| Create / remove staff accounts | yes | no | no |

The admin creates staff from the app: Add -> Add staff member. Staff log in with
the email and password the admin set. Roles are checked on the server for every
request, so removing a staff member locks them out immediately.

## Updating the app after unzipping a new version
```
powershell -ExecutionPolicy Bypass -File .\update_app.ps1
powershell -ExecutionPolicy Bypass -File .\run_app.ps1
```
No database migration is needed for the staff role.
