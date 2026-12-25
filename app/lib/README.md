# App structure (lib/)

```
lib/
  main.dart                  starts the app, decides login screen or home
  core/
    theme.dart               ALL colours + the app theme (change colours here only)
    session.dart             SessionUser (who is logged in) + goToLogin()
  services/
    api.dart                 every call to the Flask server (add new calls here)
  widgets/
    app_widgets.dart         shared pieces: formField, PagePanel, AppCard, ErrorBanner
  screens/
    auth/                    login, create society, join society
    home/
      home_shell.dart        the base frame: top bar, side menu, profile popup
      nav_items.dart         the side menu list  <-- add your feature here
    pages/                   one file per page shown inside the frame
```

## How to add a feature (for the team)
1. Add the backend routes in `backend/` and the calls in `services/api.dart`.
2. Create your page in `screens/pages/` (wrap its content in `PagePanel` or `AppCard`).
3. In `screens/home/nav_items.dart`, replace the matching `PlaceholderPage`
   (or add a new `NavItem`) and choose which roles can see it.

You never touch `home_shell.dart` for a normal feature: the side menu, the top bar and
the profile popup are already done.

## Rules
- Colours only from `AppColors` in `core/theme.dart` (no hard-coded hex values in pages).
- Pages sit on the purple background, so put content inside `PagePanel` / `AppCard`
  and use white text only for text placed directly on purple.
- Check `Api` for an existing call before writing a new one.
