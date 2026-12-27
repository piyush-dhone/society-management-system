from flask import Blueprint, request, jsonify, g
from sqlalchemy import or_
from extensions import db
from models import Complaint, User
from routes.admin import role_required, staff_or_admin

# Only residents file complaints.
# Public: everyone in the society. Private: admin, staff and the author.
complaints_bp = Blueprint("complaints", __name__)


def to_dict(c):
    author = db.session.get(User, c.author_id)
    return {"id": c.id, "title": c.title, "body": c.body,
            "is_private": c.is_private, "status": c.status,
            "author": author.name if author else "Former resident",
            "flat_number": author.flat_number if author else None,
            "created_at": c.created_at.isoformat() + "Z"}


@complaints_bp.get("")
@role_required("admin", "staff", "resident")
def list_complaints():
    q = Complaint.query.filter_by(society_id=g.user.society_id)
    if g.user.role == "resident":
        q = q.filter(or_(Complaint.is_private.is_(False),
                         Complaint.author_id == g.user.id))
    q = q.order_by(Complaint.created_at.desc(), Complaint.id.desc())
    return jsonify([to_dict(c) for c in q.all()])


@complaints_bp.post("")
@role_required("resident")
def create_complaint():
    d = request.get_json(silent=True) or {}
    title = str(d.get("title") or "").strip()
    body = str(d.get("body") or "").strip()
    private = d.get("is_private")
    if not title or not body or not isinstance(private, bool):
        return jsonify(error="Title, details and visibility are required"), 400
    if len(title) > 100 or len(body) > 2000:
        return jsonify(error="Title (100) or details (2000) is too long"), 400
    c = Complaint(society_id=g.user.society_id, author_id=g.user.id,
                  title=title, body=body, is_private=private)
    db.session.add(c)
    db.session.commit()
    return jsonify(to_dict(c)), 201


@complaints_bp.put("/<int:item_id>/status")
@staff_or_admin
def set_status(item_id):
    c = Complaint.query.filter_by(id=item_id,
                                  society_id=g.user.society_id).first()
    if not c:
        return jsonify(error="Complaint not found"), 404
    status = (request.get_json(silent=True) or {}).get("status")
    if status not in ("open", "in progress", "resolved"):
        return jsonify(error="Unknown status"), 400
    c.status = status
    db.session.commit()
    return jsonify(to_dict(c))
