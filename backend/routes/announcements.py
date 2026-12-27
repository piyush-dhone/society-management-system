from flask import Blueprint, request, jsonify, g
from extensions import db
from models import Announcement, User
from routes.admin import role_required, staff_or_admin

# GET is for every active member; create / edit / delete are admin and staff only.
announcements_bp = Blueprint("announcements", __name__)
anyone = role_required("admin", "staff", "resident")


def to_dict(a):
    author = db.session.get(User, a.author_id)
    return {"id": a.id, "title": a.title, "body": a.body,
            "author": author.name if author else "Former member",
            "created_at": a.created_at.isoformat() + "Z"}


def read_fields():
    d = request.get_json(silent=True) or {}
    title = str(d.get("title") or "").strip()
    body = str(d.get("body") or "").strip()
    if not title or not body:
        return None, None, "Title and message are required"
    if len(title) > 100 or len(body) > 2000:
        return None, None, "Title (100) or message (2000) is too long"
    return title, body, None


def find(item_id):
    # never touch another society's announcement
    return Announcement.query.filter_by(
        id=item_id, society_id=g.user.society_id).first()


@announcements_bp.get("")
@anyone
def list_items():
    q = Announcement.query.filter_by(society_id=g.user.society_id)
    q = q.order_by(Announcement.created_at.desc(), Announcement.id.desc())
    return jsonify([to_dict(a) for a in q.all()])


@announcements_bp.post("")
@staff_or_admin
def create_item():
    title, body, error = read_fields()
    if error:
        return jsonify(error=error), 400
    a = Announcement(society_id=g.user.society_id, author_id=g.user.id,
                     title=title, body=body)
    db.session.add(a)
    db.session.commit()
    return jsonify(to_dict(a)), 201


@announcements_bp.put("/<int:item_id>")
@staff_or_admin
def update_item(item_id):
    a = find(item_id)
    if not a:
        return jsonify(error="Announcement not found"), 404
    title, body, error = read_fields()
    if error:
        return jsonify(error=error), 400
    a.title, a.body = title, body
    db.session.commit()
    return jsonify(to_dict(a))


@announcements_bp.delete("/<int:item_id>")
@staff_or_admin
def delete_item(item_id):
    a = find(item_id)
    if not a:
        return jsonify(error="Announcement not found"), 404
    db.session.delete(a)
    db.session.commit()
    return jsonify(message="Announcement deleted")
