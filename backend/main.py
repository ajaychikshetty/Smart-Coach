from fastapi import FastAPI, Form
from fastapi.responses import HTMLResponse, RedirectResponse, JSONResponse
from pydantic import BaseModel
from typing import List
import random, string, time, os
import boto3
from dotenv import load_dotenv

# -------------------- LOAD ENVIRONMENT --------------------
load_dotenv()

app = FastAPI()

# -------------------- AWS DYNAMODB SETUP --------------------
dynamodb = boto3.resource(
    'dynamodb',
    region_name=os.getenv("AWS_REGION", "ap-south-1"),
    aws_access_key_id=os.getenv("AWS_ACCESS_KEY_ID"),
    aws_secret_access_key=os.getenv("AWS_SECRET_ACCESS_KEY")
)
TABLE_NAME = "train_coach_data"  # <-- change this to your actual DynamoDB table name
table = dynamodb.Table(TABLE_NAME)

# -------------------- IN-MEMORY STORES --------------------
outgoing_sms_queue: List[dict] = []
otp_store = {}
verified_users = {}

# -------------------- MODELS --------------------
class SMSRequest(BaseModel):
    number: str
    msg: str

# -------------------- UTILITIES --------------------
def generate_uid():
    """Generate a Firebase-style 28-char alphanumeric UID."""
    return ''.join(random.choices(string.ascii_letters + string.digits, k=28))

# -------------------- SMS QUEUE ENDPOINTS --------------------
@app.post("/queue_sms")
async def queue_sms(sms: SMSRequest):
    outgoing_sms_queue.append({"number": sms.number, "msg": sms.msg})
    return {"status": "queued", "to": sms.number, "msg": sms.msg}

@app.get("/get_sms")
async def get_sms():
    if outgoing_sms_queue:
        return outgoing_sms_queue.pop(0)
    return {"status": "empty"}

@app.get("/view_queue")
async def view_queue():
    return {"current_queue_state": outgoing_sms_queue}

@app.post("/receive_sms")
async def receive_sms(data: dict):
    print(f"📥 Incoming SMS from {data.get('from')}: {data.get('msg')}")
    return {"status": "received"}

# -------------------- FRONTEND HTML PAGE --------------------
@app.get("/", response_class=HTMLResponse)
async def form_page():
    return """
    <html>
        <head>
            <title>SMS Gateway + IoT Dashboard</title>
            <style>
                body { font-family: sans-serif; line-height: 1.6; padding: 20px; max-width: 600px; margin: auto; }
                form { border: 1px solid #ccc; padding: 15px; border-radius: 5px; margin-bottom: 20px; }
                input, textarea, button { width: 100%; padding: 8px; margin-top: 5px; box-sizing: border-box; }
                button { background-color: #007bff; color: white; border: none; cursor: pointer; }
                button:hover { background-color: #0056b3; }
                hr { margin: 30px 0; }
            </style>
        </head>
        <body>
            <h1>📡 Train IoT Dashboard + SMS Gateway</h1>
            
            <h2>Send Standard SMS</h2>
            <form action="/send_form" method="post">
                <label>Phone Number:</label>
                <input type="text" name="number" required>
                <label>Message:</label>
                <textarea name="msg" rows="4" required></textarea>
                <button type="submit">Send SMS</button>
            </form>
            
            <hr>
            <h2>OTP System</h2>
            <h3>Step 1: Request OTP</h3>
            <form action="/request_otp_form" method="post">
                <label>Phone Number:</label>
                <input type="text" name="number" required>
                <button type="submit">Request OTP</button>
            </form>
            
            <br>
            <h3>Step 2: Verify OTP</h3>
            <form action="/verify_otp_form" method="post">
                <label>Phone Number:</label>
                <input type="text" name="number" required><br><br>
                <label>OTP Code:</label>
                <input type="text" name="otp" required><br><br>
                <button type="submit">Verify OTP</button>
            </form>
            
            <hr>
            <h2>🚆 Fetch IoT Data</h2>
            <p><a href="/fetch_all_data" target="_blank">Click here to fetch all coach sensor data from DynamoDB</a></p>
        </body>
    </html>
    """

# -------------------- SMS FORM HANDLER --------------------
@app.post("/send_form")
async def send_form(number: str = Form(...), msg: str = Form(...)):
    outgoing_sms_queue.append({"number": number, "msg": msg})
    print(f"📲 SMS to {number} queued: '{msg}'")
    return RedirectResponse("/", status_code=303)

# -------------------- OTP LOGIC --------------------
@app.post("/request_otp")
async def request_otp(sms: SMSRequest):
    otp = ''.join(random.choices(string.digits, k=6))
    expiry = time.time() + 300
    otp_store[sms.number] = {"otp": otp, "expires": expiry}
    msg = f"Your OTP is {otp}"
    outgoing_sms_queue.append({"number": sms.number, "msg": msg})
    print(f"📲 OTP for {sms.number} queued: '{msg}'")
    return {"status": "otp_sent", "to": sms.number}

@app.post("/verify_otp")
async def verify_otp(data: dict):
    phone = data.get("number")
    otp = data.get("otp")
    record = otp_store.get(phone)
    if not record:
        return {"status": "failed", "reason": "no otp requested"}
    if time.time() > record["expires"]:
        return {"status": "failed", "reason": "otp expired"}
    if otp != record["otp"]:
        return {"status": "failed", "reason": "invalid otp"}
    uid = verified_users.get(phone) or generate_uid()
    verified_users[phone] = uid
    otp_store.pop(phone, None)
    return {"status": "verified", "uid": uid}

@app.post("/request_otp_form")
async def request_otp_form(number: str = Form(...)):
    otp = ''.join(random.choices(string.digits, k=6))
    expiry = time.time() + 300
    otp_store[number] = {"otp": otp, "expires": expiry}
    msg = f"Your OTP is {otp}"
    outgoing_sms_queue.append({"number": number, "msg": msg})
    print(f"📲 OTP for {number} queued: '{msg}'")
    return RedirectResponse("/", status_code=303)

@app.post("/verify_otp_form")
async def verify_otp_form(number: str = Form(...), otp: str = Form(...)):
    record = otp_store.get(number)
    if not record or time.time() > record["expires"] or otp != record["otp"]:
        return HTMLResponse("<h3>❌ OTP verification failed. Invalid, expired, or not requested.</h3> <a href='/'>Try again</a>")
    uid = verified_users.get(number) or generate_uid()
    verified_users[number] = uid
    otp_store.pop(number, None)
    return HTMLResponse(f"<h3>✅ OTP verified successfully!</h3><p><b>UID:</b> {uid}</p><a href='/'>Go back</a>")

# -------------------- FETCH FROM DYNAMODB --------------------
@app.get("/fetch_all_data")
async def fetch_all_data():
    """
    Fetch all items from the DynamoDB table.
    Useful for dashboard or admin view.
    """
    try:
        response = table.scan()
        data = response.get('Items', [])
        while 'LastEvaluatedKey' in response:
            response = table.scan(ExclusiveStartKey=response['LastEvaluatedKey'])
            data.extend(response.get('Items', []))
        return JSONResponse(content=data)
    except Exception as e:
        return JSONResponse(content={"error": str(e)}, status_code=500)