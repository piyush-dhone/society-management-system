from flask import Blueprint, request, jsonify
from flask_jwt_extended import jwt_required, get_jwt_identity
from extensions import db
from models import User, Society

# GET /society  -> any logged-in user: society name (the code only for admin/staff)
# PUT /society  -> admin only: rename the society
society_bp = Blueprint("society", __name__)


def _active_user():
    user = db.session.get(User, int(get_jwt_identity()))
    if not user or user.status != "active":
        return None
    return user


@society_bp.get("")
@jwt_required()
def get_society():
    user = _active_user()
    if not user:
        return jsonify(error="Account not available"), 401
    society = db.session.get(Society, user.society_id)
    data = {"name": society.name}
    if user.role in ("admin", "staff"):
        data["code"] = society.code
    return jsonify(data)


@society_bp.put("")
@jwt_required()
def rename_society():
    user = _active_user()
    if not user:
        return jsonify(error="Account not available"), 401
    if user.role != "admin":
        return jsonify(error="Only the admin can rename the society"), 403
    d = request.get_json() or {}
    name = " ".join(str(d.get("name", "")).split())   # trim and tidy spaces
    if len(name) < 2:
        return jsonify(error="Society name must be at least 2 characters"), 400
    if len(name) > 80:
        return jsonify(error="Society name can be at most 80 characters"), 400
    society = db.session.get(Society, user.society_id)
    society.name = name
    db.session.commit()
    return jsonify(name=society.name)
