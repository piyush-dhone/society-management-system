from datetime import date
from flask import Blueprint, request, jsonify, g
from extensions import db
from models import Visitor, User
from routes.admin import role_required, staff_or_admin

# Residents submit visitor details. Only staff and admin can read them.
visitors_bp = Blueprint("visitors", __name__)


def to_dict(v):
    host = db.session.get(User, v.host_id)
    return {"id": v.id, "name": v.name, "phone": v.phone, "purpose": v.purpose,
            "vehicle": v.vehicle, "visit_date": v.visit_date.isoformat(),
            "host": host.name if host else "Former resident",
            "flat_number": host.flat_number if host else None}


@visitors_bp.get("")
@staff_or_admin
def list_visitors():
    q = Visitor.query.filter_by(society_id=g.user.society_id)
    q = q.order_by(Visitor.visit_date.desc(), Visitor.id.desc())
    return jsonify([to_dict(v) for v in q.all()])


@visitors_bp.post("")
@role_required("resident")
def add_visitor():
    d = request.get_json(silent=True) or {}
    f = {k: str(d.get(k) or "").strip()
         for k in ("name", "phone", "purpose", "vehicle")}
    if not f["name"] or not f["phone"] or not f["purpose"]:
        return jsonify(error="Name, phone and purpose are required"), 400
    limits = {"name": 80, "phone": 20, "purpose": 200, "vehicle": 20}
    if any(len(f[k]) > n for k, n in limits.items()):
        return jsonify(error="One of the fields is too long"), 400
    try:
        day = date.fromisoformat(str(d.get("visit_date")))
    except ValueError:
        return jsonify(error="Choose a valid visit date"), 400
    db.session.add(Visitor(society_id=g.user.society_id, host_id=g.user.id,
                           visit_date=day, **f))
    db.session.commit()
    return jsonify(message="Visitor details sent"), 201
