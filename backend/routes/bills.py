from datetime import date
from flask import Blueprint, request, jsonify, g
from extensions import db
from models import Bill, User
from routes.admin import role_required

# Admin raises bills and marks them paid. Staff can view all.
# A resident sees only their own.
bills_bp = Blueprint("bills", __name__)


def to_dict(b):
    r = db.session.get(User, b.resident_id)
    return {"id": b.id, "title": b.title, "amount": b.amount, "paid": b.paid,
            "due_date": b.due_date.isoformat(),
            "resident": r.name if r else "Former resident",
            "flat_number": r.flat_number if r else None}


@bills_bp.get("")
@role_required("admin", "staff", "resident")
def list_bills():
    q = Bill.query.filter_by(society_id=g.user.society_id)
    if g.user.role == "resident":
        q = q.filter_by(resident_id=g.user.id)
    q = q.order_by(Bill.paid, Bill.due_date.desc(), Bill.id)
    return jsonify([to_dict(b) for b in q.all()])


@bills_bp.post("")
@role_required("admin")
def create_bills():
    d = request.get_json(silent=True) or {}
    title = str(d.get("title") or "").strip()
    amount = d.get("amount")
    if not title or len(title) > 100:
        return jsonify(error="Enter a title (max 100 characters)"), 400
    if type(amount) is not int or not 0 < amount <= 1000000:
        return jsonify(error="Enter the amount in whole rupees"), 400
    try:
        due = date.fromisoformat(str(d.get("due_date")))
    except ValueError:
        return jsonify(error="Choose a valid due date"), 400
    residents = User.query.filter_by(society_id=g.user.society_id,
                                     role="resident", status="active").all()
    billed = {b.resident_id for b in Bill.query.filter_by(
        society_id=g.user.society_id, title=title)}
    new = [r for r in residents if r.id not in billed]
    if not new:
        return jsonify(error="No residents left to bill for this title"), 400
    db.session.add_all(Bill(society_id=g.user.society_id, resident_id=r.id,
                            title=title, amount=amount, due_date=due)
                       for r in new)
    db.session.commit()
    return jsonify(created=len(new)), 201


@bills_bp.put("/<int:item_id>/paid")
@role_required("admin")
def set_paid(item_id):
    b = Bill.query.filter_by(id=item_id, society_id=g.user.society_id).first()
    if not b:
        return jsonify(error="Bill not found"), 404
    paid = (request.get_json(silent=True) or {}).get("paid")
    if not isinstance(paid, bool):
        return jsonify(error="paid must be true or false"), 400
    b.paid = paid
    db.session.commit()
    return jsonify(to_dict(b))
