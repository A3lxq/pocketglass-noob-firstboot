import os, sys
sys.path.insert(0, "/opt")
from generate_flags import flag_for

CTF_SECRET = os.environ["CTF_SECRET"]
API_KEY = "dwp_live_7f3a9c21e6b84d0192be5a71c8f0d3aa"
ADMIN_TOKEN = "dwp_admin_bootstrap_4b1e9f7a2d"

from flask import Flask, request, jsonify, send_file, abort

app = Flask(__name__)

USERS = [
    {"id": 1, "name": "A. Okafor", "balance": 4210.55},
    {"id": 2, "name": "J. Whitfield", "balance": 980.00},
    {"id": 3, "name": "R. Castellanos", "balance": 15230.10},
]

def require_key():
    if request.headers.get("X-Api-Key") != API_KEY:
        abort(401)

def require_admin():
    if request.headers.get("X-Admin-Token") != ADMIN_TOKEN:
        abort(401)

@app.get("/")
def index():
    return """<h1>DriftwoodPay</h1><p>Mobile banking, beta build.</p>
    <p><a href="/download/driftwoodpay.apk">Download the Android app (beta)</a></p>"""

@app.get("/download/driftwoodpay.apk")
def download_apk():
    return send_file("/opt/driftwoodpay.apk", mimetype="application/vnd.android.package-archive")

@app.get("/api/ping")
def ping():
    return jsonify(status="ok", flag_1=flag_for(1, CTF_SECRET))

@app.get("/api/balance")
def balance():
    require_key()
    return jsonify(balance=4210.55, owner="A. Okafor", flag_2=flag_for(2, CTF_SECRET))

@app.get("/api/transactions")
def transactions():
    require_key()
    return jsonify(transactions=[{"to": "R. Castellanos", "amount": 50.0}], flag_3=flag_for(3, CTF_SECRET))

@app.get("/api/profile")
def profile():
    require_key()
    return jsonify(name="A. Okafor", email="a.okafor@driftwoodpay-demo.test", flag_4=flag_for(4, CTF_SECRET))

@app.get("/api/support/ticket")
def support_ticket():
    require_key()
    return jsonify(ticket="A second internal token is bootstrapped at app install and also "
                           "lives in the same resource table you already found this key in.",
                    flag_5=flag_for(5, CTF_SECRET))

@app.get("/api/admin/ping")
def admin_ping():
    require_admin()
    return jsonify(status="admin-ok", flag_6=flag_for(6, CTF_SECRET))

@app.get("/api/admin/users")
def admin_users():
    require_admin()
    return jsonify(users=USERS, flag_7=flag_for(7, CTF_SECRET))

@app.get("/api/admin/users/<int:uid>")
def admin_user(uid):
    require_admin()
    u = next((u for u in USERS if u["id"] == uid), None)
    if not u:
        abort(404)
    return jsonify(user=u, flag_8=flag_for(8, CTF_SECRET))

@app.get("/api/admin/vault/seed")
def admin_vault_seed():
    require_admin()
    return jsonify(vault_seed="QJ-4471-ROSEWOOD", flag_9=flag_for(9, CTF_SECRET))

@app.post("/api/admin/vault/unlock")
def admin_vault_unlock():
    require_admin()
    data = request.get_json(silent=True) or {}
    if data.get("seed") != "QJ-4471-ROSEWOOD":
        abort(403)
    return jsonify(vault="unlocked", root_flag=flag_for(10, CTF_SECRET))

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
