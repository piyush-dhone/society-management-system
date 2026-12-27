import secrets
from datetime import datetime
from extensions import db

def make_code():
    return secrets.token_hex(3).upper()   # e.g. "A1B2C3"

class Society(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    name = db.Column(db.String(120), nullable=False)
    code = db.Column(db.String(10), unique=True, default=make_code)
    created_at = db.Column(db.DateTime, default=datetime.utcnow)

class User(db.Model):
    __table_args__ = {"sqlite_autoincrement": True}   # never reuse an id
    id = db.Column(db.Integer, primary_key=True)
    society_id = db.Column(db.Integer, db.ForeignKey("society.id"), nullable=False)
    name = db.Column(db.String(120), nullable=False)
    email = db.Column(db.String(120), unique=True, nullable=False)
    phone = db.Column(db.String(20))
    flat_number = db.Column(db.String(20))
    password_hash = db.Column(db.String(200), nullable=False)
    role = db.Column(db.String(20), default="resident")     # admin / resident
    status = db.Column(db.String(20), default="pending")    # pending / active

class Announcement(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    society_id = db.Column(db.Integer, db.ForeignKey("society.id"), nullable=False)
    author_id = db.Column(db.Integer, nullable=False)   # no FK: staff can be removed
    title = db.Column(db.String(100), nullable=False)
    body = db.Column(db.Text, nullable=False)
    created_at = db.Column(db.DateTime, default=datetime.utcnow, nullable=False)

class Complaint(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    society_id = db.Column(db.Integer, db.ForeignKey("society.id"), nullable=False)
    author_id = db.Column(db.Integer, nullable=False)   # no FK: residents can be removed
    title = db.Column(db.String(100), nullable=False)
    body = db.Column(db.Text, nullable=False)
    is_private = db.Column(db.Boolean, nullable=False)
    status = db.Column(db.String(20), nullable=False, default="open", server_default="open")
    created_at = db.Column(db.DateTime, default=datetime.utcnow, nullable=False)

class Visitor(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    society_id = db.Column(db.Integer, db.ForeignKey("society.id"), nullable=False)
    host_id = db.Column(db.Integer, nullable=False)
    name = db.Column(db.String(80), nullable=False)
    phone = db.Column(db.String(20), nullable=False)
    purpose = db.Column(db.String(200), nullable=False)
    vehicle = db.Column(db.String(20))
    visit_date = db.Column(db.Date, nullable=False)

class Event(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    society_id = db.Column(db.Integer, db.ForeignKey("society.id"), nullable=False)
    title = db.Column(db.String(100), nullable=False)
    details = db.Column(db.Text)
    start_date = db.Column(db.Date, nullable=False)
    end_date = db.Column(db.Date, nullable=False)
    start_time = db.Column(db.Time)   # empty = all day
    end_time = db.Column(db.Time)

class Bill(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    society_id = db.Column(db.Integer, db.ForeignKey("society.id"), nullable=False)
    resident_id = db.Column(db.Integer, nullable=False)
    title = db.Column(db.String(100), nullable=False)
    amount = db.Column(db.Integer, nullable=False)   # whole rupees
    due_date = db.Column(db.Date, nullable=False)
    paid = db.Column(db.Boolean, nullable=False, default=False)
