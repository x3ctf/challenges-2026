from flask import Flask
from flask_sqlalchemy import SQLAlchemy
import os, socket, time

WEB_PORT = int(os.getenv("WEB_PORT", "5000"))
DB_USER = os.getenv("DB_USER")
DB_PASS = os.getenv("DB_PASS")
DB_HOST = os.getenv("DB_HOST")
DB_PORT = int(os.getenv("DB_PORT"))
DB_NAME = os.getenv("DB_NAME")
FLAG = os.getenv("FLAG")

def wait_for(host: str, port: int) -> None:
    connected = False
    while not connected:
        with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
            try:
                s.connect((host, port))
                connected = True
            except ConnectionRefusedError:
                pass
        time.sleep(0.3)

wait_for(DB_HOST, DB_PORT)

app = Flask(__name__)
app.config['SQLALCHEMY_DATABASE_URI'] = f'postgresql://{DB_USER}:{DB_PASS}@{DB_HOST}:{DB_PORT}/{DB_NAME}'

db = SQLAlchemy(app)
class Flag(db.Model):
    flag_id = db.Column('flag_id', db.Integer, primary_key=True)
    flag = db.Column('flag', db.String(100))

with app.app_context():
    db.drop_all()
    db.create_all()

    f = Flag()
    f.flag_id = 1
    f.flag = FLAG
    db.session.add(f)
    db.session.commit()

@app.route('/')
def index():
    return 'Hello, World! Please don\'t go to /flag!'

@app.route('/flag')
def flag():
    return map(lambda x: x.flag, Flag.query.all())

app.run("0.0.0.0", port=WEB_PORT)