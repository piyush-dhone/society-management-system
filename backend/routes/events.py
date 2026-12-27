from datetime import date, time
from flask import Blueprint, request, jsonify, g
from extensions import db
from models import Event
from routes.admin import role_required, staff_or_admin

# Everyone reads. Admin and staff add, edit and delete.
events_bp = Blueprint("events", __name__)


def to_dict(e):
    hm = lambda t: ("24:00" if t == time.max else t.strftime("%H:%M")) if t else None
    return {"id": e.id, "title": e.title, "details": e.details or "",
            "start_date": e.start_date.isoformat(),
            "end_date": e.end_date.isoformat(),
            "start_time": hm(e.start_time), "end_time": hm(e.end_time)}


def read_fields():
    d = request.get_json(silent=True) or {}
    title = str(d.get("title") or "").strip()
    details = str(d.get("details") or "").strip()
    if not title or len(title) > 100 or len(details) > 1000:
        return None, "Enter a title (max 100) and details up to 1000 characters"
    try:
        start = date.fromisoformat(str(d.get("start_date")))
        end = date.fromisoformat(str(d.get("end_date") or d.get("start_date")))
        t1 = time.fromisoformat(d["start_time"]) if d.get("start_time") else None
        end_text = d.get("end_time")
        # "24:00" (end of the day) is stored as the last moment of the day
        t2 = (time.max if end_text == "24:00" else
              time.fromisoformat(end_text) if end_text else None)
    except (ValueError, TypeError):
        return None, "Invalid date or time"
    if end < start or (end - start).days > 60:
        return None, "End date must be within 60 days after the start date"
    if t2 and not t1:
        return None, "Add a start time as well"
    if t1 and t2 and start == end and t2 <= t1:
        return None, "End time must be after start time"
    return dict(title=title, details=details, start_date=start, end_date=end,
                start_time=t1, end_time=t2), None


def find(item_id):
    return Event.query.filter_by(
        id=item_id, society_id=g.user.society_id).first()


@events_bp.get("")
@role_required("admin", "staff", "resident")
def list_events():
    q = Event.query.filter_by(society_id=g.user.society_id)
    q = q.order_by(Event.start_date, Event.start_time)
    return jsonify([to_dict(e) for e in q.all()])


@events_bp.post("")
@staff_or_admin
def create_event():
    fields, error = read_fields()
    if error:
        return jsonify(error=error), 400
    e = Event(society_id=g.user.society_id, **fields)
    db.session.add(e)
    db.session.commit()
    return jsonify(to_dict(e)), 201


@events_bp.put("/<int:item_id>")
@staff_or_admin
def update_event(item_id):
    e = find(item_id)
    if not e:
        return jsonify(error="Event not found"), 404
    fields, error = read_fields()
    if error:
        return jsonify(error=error), 400
    for k, v in fields.items():
        setattr(e, k, v)
    db.session.commit()
    return jsonify(to_dict(e))


@events_bp.delete("/<int:item_id>")
@staff_or_admin
def delete_event(item_id):
    e = find(item_id)
    if not e:
        return jsonify(error="Event not found"), 404
    db.session.delete(e)
    db.session.commit()
    return jsonify(message="Event deleted")
