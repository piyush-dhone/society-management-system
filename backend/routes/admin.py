from functools import wraps
from flask import Blueprint, request, jsonify, g
from flask_jwt_extended import jwt_required, get_jwt_identity
from extensions import db
from models import User, Society
from routes.auth import hash_pw

# Used by both admin and staff accounts.
#   admin : everything
#   staff : view society + residents, approve / reject PENDING requests only
admin_bp = Blueprint("admin", __name__)


def role_required(*roles):
    """Checks the user's CURRENT role in the database on every request, so a
    removed staff member loses access immediately (not when the token expires)."""
    def decorator(fn):
        @wraps(fn)
        @jwt_required()
        def wrapper(*args, **kwargs):
            user = db.session.get(User, int(get_jwt_identity()))
            if not user or user.status != "active":
                return jsonify(error="Account not available"), 401
            if user.role not in roles:
                return jsonify(error="You are not allowed to do this"), 403
            g.user = user
            return fn(*args, **kwargs)
        return wrapper
    return decorator


admin_only = role_required("admin")
staff_or_admin = role_required("admin", "staff")


def to_dict(u):
    return {"id": u.id, "name": u.name, "email": u.email, "phone": u.phone,
            "flat_number": u.flat_number, "status": u.status, "role": u.role}


def create_user(role):
    """Shared by 'add resident' and 'add staff' (admin only)."""
    d = request.get_json() or {}
    for field in ("name", "email", "password"):
        if not str(d.get(field, "")).strip():
            return None, (jsonify(error=f"{field} is required"), 400)
    if len(d["password"]) < 4:
        return None, (jsonify(error="Password must be at least 4 characters"), 400)
    email = d["email"].strip().lower()
    if User.query.filter(db.func.lower(User.email) == email).first():
        return None, (jsonify(error="Email already used"), 400)
    user = User(
        society_id=g.user.society_id,
        name=d["name"].strip(),
        email=email,
        phone=d.get("phone") or None,
        flat_number=(d.get("flat_number") or None) if role == "resident" else None,
        password_hash=hash_pw(d["password"]),
        role=role,
        status="active",
    )
    db.session.add(user)
    db.session.commit()
    return user, None


# ---------------- society ----------------
@admin_bp.get("/society")
@staff_or_admin
def my_society():
    s = db.session.get(Society, g.user.society_id)
    return jsonify(name=s.name, code=s.code)


# ---------------- residents ----------------
@admin_bp.get("/residents")
@staff_or_admin
def list_residents():
    q = User.query.filter_by(society_id=g.user.society_id, role="resident")
    status = request.args.get("status")        # e.g. ?status=pending
    if status:
        q = q.filter_by(status=status)
    return jsonify([to_dict(u) for u in q.all()])


@admin_bp.post("/residents")
@admin_only
def add_resident():
    user, err = create_user("resident")
    if err:
        return err
    return jsonify(to_dict(user)), 201


@admin_bp.post("/residents/<int:user_id>/approve")
@staff_or_admin
def approve_resident(user_id):
    user = User.query.filter_by(id=user_id, society_id=g.user.society_id,
                                role="resident").first()
    if not user:
        return jsonify(error="Resident not found"), 404
    user.status = "active"
    db.session.commit()
    return jsonify(message="Resident approved")


@admin_bp.delete("/residents/<int:user_id>")
@staff_or_admin
def remove_resident(user_id):
    user = User.query.filter_by(id=user_id, society_id=g.user.society_id,
                                role="resident").first()
    if not user:
        return jsonify(error="Resident not found"), 404
    # staff may only reject pending requests, never remove an active member
    if g.user.role == "staff" and user.status != "pending":
        return jsonify(error="Staff can only reject pending requests"), 403
    db.session.delete(user)
    db.session.commit()
    return jsonify(message="Resident removed")


# ---------------- staff (admin only) ----------------
@admin_bp.get("/staff")
@admin_only
def list_staff():
    q = User.query.filter_by(society_id=g.user.society_id, role="staff")
    return jsonify([to_dict(u) for u in q.all()])


@admin_bp.post("/staff")
@admin_only
def add_staff():
    user, err = create_user("staff")
    if err:
        return err
    return jsonify(to_dict(user)), 201


@admin_bp.delete("/staff/<int:user_id>")
@admin_only
def remove_staff(user_id):
    user = User.query.filter_by(id=user_id, society_id=g.user.society_id,
                                role="staff").first()
    if not user:
        return jsonify(error="Staff member not found"), 404
    db.session.delete(user)
    db.session.commit()
    return jsonify(message="Staff member removed")
