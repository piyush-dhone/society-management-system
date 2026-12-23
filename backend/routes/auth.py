import bcrypt
from flask import Blueprint, request, jsonify
from flask_jwt_extended import create_access_token, jwt_required, get_jwt_identity
from extensions import db
from models import Society, User

auth_bp = Blueprint("auth", __name__)

def hash_pw(pw):
    return bcrypt.hashpw(pw.encode(), bcrypt.gensalt()).decode()

def check_pw(pw, hashed):
    return bcrypt.checkpw(pw.encode(), hashed.encode())

@auth_bp.post("/register-society")
def register_society():
    d = request.get_json()
    if User.query.filter_by(email=d["email"]).first():
        return jsonify(error="Email already used"), 400
    society = Society(name=d["society_name"])
    db.session.add(society)
    db.session.flush()
    admin = User(society_id=society.id, name=d["name"], email=d["email"],
                 password_hash=hash_pw(d["password"]), role="admin", status="active")
    db.session.add(admin)
    db.session.commit()
    return jsonify(message="Society created", society_code=society.code), 201

@auth_bp.post("/register")
def register_resident():
    d = request.get_json()
    society = Society.query.filter_by(code=d["society_code"].strip().upper()).first()
    if not society:
        return jsonify(error="Invalid society code"), 400
    if User.query.filter_by(email=d["email"]).first():
        return jsonify(error="Email already used"), 400
    user = User(society_id=society.id, name=d["name"], email=d["email"],
                phone=d.get("phone"), flat_number=d.get("flat_number"),
                password_hash=hash_pw(d["password"]))   # role resident, status pending
    db.session.add(user)
    db.session.commit()
    return jsonify(message="Registered. Waiting for admin approval"), 201

@auth_bp.post("/login")
def login():
    d = request.get_json()
    user = User.query.filter_by(email=d["email"]).first()
    if not user or not check_pw(d["password"], user.password_hash):
        return jsonify(error="Wrong email or password"), 401
    if user.status != "active":
        return jsonify(error="Account not approved yet"), 403
    token = create_access_token(identity=str(user.id), additional_claims={"role": user.role})
    return jsonify(token=token, role=user.role, name=user.name)

@auth_bp.get("/me")
@jwt_required()
def me():
    user = db.session.get(User, int(get_jwt_identity()))
    return jsonify(name=user.name, email=user.email, role=user.role,
                   flat_number=user.flat_number)
