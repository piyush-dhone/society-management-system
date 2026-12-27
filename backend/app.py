from flask import Flask
from flask_cors import CORS
from config import Config
from extensions import db, migrate, jwt

def create_app():
    app = Flask(__name__)
    app.config.from_object(Config)
    CORS(app)
    db.init_app(app)
    migrate.init_app(app, db)
    jwt.init_app(app)

    import models  # so migrations see the tables
    from routes.auth import auth_bp
    from routes.admin import admin_bp
    from routes.society import society_bp
    from routes.announcements import announcements_bp
    from routes.complaints import complaints_bp
    from routes.visitors import visitors_bp
    from routes.events import events_bp
    from routes.bills import bills_bp
    app.register_blueprint(auth_bp, url_prefix="/auth")
    app.register_blueprint(admin_bp, url_prefix="/admin")
    app.register_blueprint(society_bp, url_prefix="/society")

    app.register_blueprint(announcements_bp, url_prefix="/announcements")

    app.register_blueprint(complaints_bp, url_prefix="/complaints")

    app.register_blueprint(visitors_bp, url_prefix="/visitors")

    app.register_blueprint(events_bp, url_prefix="/events")

    app.register_blueprint(bills_bp, url_prefix="/bills")

    @app.get("/")
    def home():
        return {"message": "Society API is running"}

    return app

app = create_app()
