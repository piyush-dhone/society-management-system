import bcrypt
from flask import Blueprint, request, jsonify
from flask_jwt_extended import create_access_token, jwt_required, get_jwt_identity
from extensions import db
from models import Society, User

auth_bp = Blueprint("auth", __name__)

def body(*required):
    """JSON body with text trimmed and email lowercased, or an error."""
    d = request.get_json(silent=True)
    d = d if isinstance(d, dict) else {}
    for k in required:
        if not isinstance(d.get(k), str) or not d[k].strip():
            return None, (jsonify(error=f"{k} is required"), 400)
    d = {k: (v.strip() if isinstance(v, str) and k != "password" else v)
         for k, v in d.items()}
    if "email" in d:
        d["email"] = d["email"].lower()
    if "password" in required and len(d["password"].encode()) > 72:
        return None, (jsonify(error="Password is too long"), 400)
    return d, None

def by_email(email):
    return User.query.filter(db.func.lower(User.email) == email).first()

def hash_pw(pw):
    return bcrypt.hashpw(pw.encode(), bcrypt.gensalt()).decode()

def check_pw(pw, hashed):
    return bcrypt.checkpw(pw.encode(), hashed.encode())

@auth_bp.post("/register-society")
def register_society():
    d, error = body("society_name", "name", "email", "password")
    if error:
        return error
    if len(d["password"]) < 4:
        return jsonify(error="Password must be at least 4 characters"), 400
    if by_email(d["email"]):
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
    d, error = body("society_code", "name", "flat_number", "phone", "email", "password")
    if error:
        return error
    if len(d["password"]) < 4:
        return jsonify(error="Password must be at least 4 characters"), 400
    society = Society.query.filter_by(code=d["society_code"].strip().upper()).first()
    if not society:
        return jsonify(error="Invalid society code"), 400
    if by_email(d["email"]):
        return jsonify(error="Email already used"), 400
    user = User(society_id=society.id, name=d["name"], email=d["email"],
                phone=d.get("phone"), flat_number=d.get("flat_number"),
                password_hash=hash_pw(d["password"]))   # role resident, status pending
    db.session.add(user)
    db.session.commit()
    return jsonify(message="Registered. Waiting for admin approval"), 201

@auth_bp.post("/login")
def login():
    d, error = body("email", "password")
    if error:
        return error
    user = by_email(d["email"])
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
    if not user or user.status != "active":
        return jsonify(error="Account not available"), 401
    return jsonify(name=user.name, email=user.email, role=user.role,
                   flat_number=user.flat_number)
