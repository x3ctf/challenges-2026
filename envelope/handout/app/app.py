from flask import Flask, render_template, request, g, flash, send_from_directory, url_for, redirect, session
from werkzeug.security import generate_password_hash, check_password_hash
from base64 import urlsafe_b64encode, urlsafe_b64decode
import subprocess
import os, socket, time, functools
import pathlib as pl

app = Flask(__name__)
app.secret_key = "this secret really doesnt matter at all"

ENCRYPTION_METHODS = [{"name": "XOR", "brief": "xor"}, {"name": "Caesar-ish", "brief": "caesar"}]

users: dict[str, str] = dict() # safety means wiping user data on reboot!

class EncStatus():
    PLAIN = 0
    ENC = 1

class File():
    def __init__(self, name, encstatus):
        if ".." in name or "/" in name:
            raise ValueError("Invalid sequences in name")
        self.name = name
        self.encstatus = encstatus
    def set_status(self, status):
        self.encstatus = status
    def write(self, content: bytes):
        fp = pl.Path("files").resolve()
        fp.mkdir(exist_ok=True)
        to_write = (fp / self.name).resolve()
        if not to_write.is_relative_to(fp):
            raise ValueError("Escaped files directory")
        to_write.write_bytes(content)
        self.encstatus = EncStatus.PLAIN
    def open(self, mode):
        fp = pl.Path("files").resolve()
        fp.mkdir(exist_ok=True)
        to_read = (fp / self.name).resolve()
        if not to_read.is_relative_to(fp):
            raise ValueError("Escaped files directory")
        if not to_read.is_file():
            raise ValueError("Is not a regular file")
        return to_read.open(mode)

user_files: dict[str, list[File]] = dict()

def filelist(files):
    return list(map(lambda f: {"name": f.name, "link": urlsafe_b64encode(f.name.encode()).decode(), "status": "Encrypted" if f.encstatus==EncStatus.ENC else "Plaintext"}, files))


@app.route('/')
def index():
    return render_template("home.html")

def login_required(view):
    @functools.wraps(view)
    def wrapped_view(**kwargs):
        if session.get("user") is None:
            flash("Log in or register first.", category="error")
            return redirect(url_for('login'))

        return view(**kwargs)

    return wrapped_view

@app.route('/register/', methods=("GET", "POST"))
def register():
    if request.method == "POST":
        username = request.form["username"]
        password = request.form["password"]
        error = None

        if not username:
            error = "Username is required."
        elif not password:
            error = "Password is required."

        if error is None:
            if username in users:
                error = "User is already registered."
            else:
                users[username] = generate_password_hash(password)
                user_files[username] = []
                flash("Successfully registered", category="info")
                return redirect(url_for("login"))
        flash(error, category="error")
    return render_template("register.html")

@app.route('/login/', methods=("GET", "POST"))
def login():
    if request.method == "POST":
        username = request.form["username"]
        password = request.form["password"]
        error = None

        if username not in users or not check_password_hash(users[username], password):
            error = "Username or password incorrect."

        if error is None:
            session.clear()
            session["user"] = username
            flash(f"Logged in as {username}", category="info")
            return redirect(url_for("index"))
        flash(error, category="error")
    return render_template("login.html")

@app.route('/logout/', methods=("GET", "POST"))
def logout():
    session.clear()
    flash("Logged out", category="info")
    return redirect(url_for("index"))

@app.route('/files/')
@login_required
def all_files():
    return render_template("files.html", files=filelist(user_files[session['user']]))

@app.route('/files/<b64filename>')
@login_required
def serve_file(b64filename):
    if session['user'] not in user_files:
        flash("Invalid file", category="error")
        return redirect(url_for("all_files"))
    try:
        filename = urlsafe_b64decode(b64filename+"===").decode()
    except UnicodeDecodeError:
        flash("Invalid file", category="error")
        return redirect(url_for("all_files"))
    file = next((f for f in user_files[session['user']] if f.name == filename), None)
    if file is None:
        flash("Invalid file", category="error")
        return redirect(url_for("all_files"))
    return send_from_directory("files/", filename)

@app.route('/upload/', methods=("GET", "POST"))
@login_required
def upload():
    if request.method == "POST":
        if 'file' not in request.files:
            flash("No file selected", category="error")
            return render_template("upload.html")
        file = request.files["file"]
        if not request.form['filename']:
            flash("No file selected", category="error")
            return render_template("upload.html")
        if next((f for f in user_files[session['user']] if f.name == request.form["filename"]), None) is not None:
            flash(f"File '{request.form["filename"]}' already exists", category="error")
            return render_template("upload.html")
        try:
            clsFile = File(request.form["filename"], EncStatus.PLAIN)
            clsFile.write(file.read())
            user_files[session["user"]].append(clsFile)
            flash("Saved file", category="info")
            return redirect(url_for("all_files"))
        except ValueError:
            flash("Invalid filename", category="error")
    return render_template("upload.html")

@app.route("/encrypt/", methods=("GET", "POST"))
@login_required
def encrypt():
    if request.method == "POST":
        if "file" not in request.form or not request.form["file"]:
            flash("No file specified", category="error")
            return render_template("encrypt.html")
        filename = urlsafe_b64decode(request.form["file"].encode()).decode()
        clsFile = next((f for f in user_files[session['user']] if f.name == filename), None)
        if clsFile is None:
            flash("Invalid file", category="error")
            return render_template("encrypt.html")
        if "method" not in request.form or not request.form["method"]:
            flash("No encryption method specified", category="error")
            return render_template("encrypt.html")
        method = request.form["method"]
        dotenv = pl.Path(".") / f"{method}.env"
        envlines = dotenv.read_text().strip().split('\n')
        envars = {x.split('=')[0]: x.split('=')[1] for x in envlines if x[0] != '#'}
        proc = subprocess.run(["lib/cryptor", "encrypt", f"files/{filename}", method], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, env=envars)
        if proc.returncode == 0:
            clsFile.set_status(EncStatus.ENC)
            flash("Encryption successful!", category="info")
        else:
            flash("Encryption process returned non-zero exit code", category="error")
    return render_template("encrypt.html", files=filelist(filter(lambda f: f.encstatus == EncStatus.PLAIN, user_files[session['user']])), methods=ENCRYPTION_METHODS)

@app.route("/decrypt/", methods=("GET", "POST"))
@login_required
def decrypt():
    if request.method == "POST":
        if "file" not in request.form or not request.form["file"]:
            flash("No file specified", category="error")
            return render_template("decrypt.html")
        filename = urlsafe_b64decode(request.form["file"].encode()).decode()
        clsFile = next((f for f in user_files[session['user']] if f.name == filename), None)
        if clsFile is None:
            flash("Invalid file", category="error")
            return render_template("decrypt.html")
        if "method" not in request.form or not request.form["method"]:
            flash("No decryption method specified", category="error")
            return render_template("decrypt.html")
        method = request.form["method"]
        dotenv = pl.Path(".") / f"{method}.env"
        envlines = dotenv.read_text().strip().split('\n')
        envars = {x.split('=')[0]: x.split('=')[1] for x in envlines if x[0] != '#'}
        proc = subprocess.run(["lib/cryptor", "decrypt", f"files/{filename}", method], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, env=envars)
        if proc.returncode == 0:
            clsFile.set_status(EncStatus.PLAIN)
            flash("Decryption successful!", category="info")
        else:
            flash("Decryption process returned non-zero exit code", category="error")
    return render_template("decrypt.html", files=filelist(filter(lambda f: f.encstatus == EncStatus.ENC, user_files[session['user']])), methods=ENCRYPTION_METHODS)

if __name__ == "__main__":
    app.run("0.0.0.0", port=8080)
