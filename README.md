# JanSahayak AI

JanSahayak AI helps a citizen describe their situation, builds a citizen profile, matches it against government-scheme eligibility rules, asks follow-up questions, and shows scheme benefits, required documents and application links. The project also includes document reading/verification, a FastAPI citizen/admin dashboard, and an optional browser autofill extension.

## Windows 10/11 setup

### 1. Install prerequisites

- Python 3.11 or 3.12 (64-bit). During installation, select **Add Python to PATH**.
- PostgreSQL 14 or newer. Remember the password chosen for the `postgres` user.
- Tesseract OCR for reading photos/scanned documents. Install the Windows build and note its executable path (commonly `C:\Program Files\Tesseract-OCR\tesseract.exe`). Hindi OCR requires the Hindi language data.

### 2. Open the project in PowerShell

Extract the ZIP, then change to the folder that contains `main.py` and `requirements.txt`. Example:

```powershell
cd "$HOME\Downloads\Jansahayak-AI-main"
```

Create and activate a virtual environment:

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
```

If PowerShell blocks activation for this terminal, run:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\.venv\Scripts\Activate.ps1
```

### 3. Install Python packages

For the complete dashboard and document features:

```powershell
python -m pip install -r requirements.txt -r requirements-dashboard.txt
```

`psycopg2-binary` is already declared in `requirements.txt`; do not install a different PostgreSQL driver.

### 4. Create the PostgreSQL database

Open **SQL Shell (psql)** from the PostgreSQL start menu and connect as the `postgres` user. Run:

```sql
CREATE DATABASE jansahayak_db;
```

Create a `.env` file in the project root (the same folder as `main.py`) with your local database credentials:

```dotenv
DB_HOST=localhost
DB_PORT=5432
DB_NAME=jansahayak_db
DB_USER=postgres
DB_PASSWORD=YOUR_POSTGRES_PASSWORD
```

Replace `YOUR_POSTGRES_PASSWORD`; do not include angle brackets. Keep `.env` private and do not commit it. If your PostgreSQL server requires SSL, add `DB_SSLMODE=require` only when appropriate.

### 5. Load scheme data

With PostgreSQL running and `.env` configured:

```powershell
python database/import_schemes.py
```

**Important:** this importer truncates and reloads the four scheme tables (`schemes`, `scheme_purposes`, `scheme_documents`, `eligibility_rules`). Do not run it against a database containing changes you need to preserve.

### 6. Start the dashboard

```powershell
python run_dashboard.py
```

Open these URLs in your browser:

- Citizen dashboard: http://127.0.0.1:8001/
- Admin dashboard: http://127.0.0.1:8001/admin
- API documentation: http://127.0.0.1:8001/docs
- Health check: http://127.0.0.1:8001/api/health

Stop the server with `Ctrl+C`. To use another port:

```powershell
python run_dashboard.py --port 9000
```

### 7. Configure the admin account (recommended)

In a second PowerShell window, activate the same virtual environment and run:

```powershell
python scripts/hash_admin_password.py
```

Copy the three generated settings (`ADMIN_USERNAME`, `ADMIN_PASSWORD_HASH`, `DASHBOARD_SECRET_KEY`) into `.env`, restart the dashboard, and sign in at `/admin`. Do not put a plain admin password in source code.

### 8. Configure document OCR

If Tesseract is not on PATH, add this to `.env` (adjust the path if needed):

```dotenv
TESSERACT_CMD=C:\Program Files\Tesseract-OCR\tesseract.exe
```

The Tesseract program and its language data are separate from Python packages. Text-based PDF/TXT files can work without OCR; image and scanned-PDF reading requires Tesseract. The Hindi language pack is optional; without it OCR uses English.

### 9. Upload documents to build a citizen profile

The citizen dashboard now has **Tools → Upload documents**. It accepts up to 12 files per request (8 MB each): PDF, JPG/JPEG, PNG, WEBP, BMP, TIFF, or TXT. It detects supported document types, extracts available profile fields, shows the source document for each extracted field, and asks the citizen to review the results before saving the merged profile in that browser and requesting scheme recommendations.

- The API endpoint is `POST /api/documents/extract-profile`.
- The request includes `profile`, `files` (`filename` plus base64 `data`), optional PDF `password`, and required `consent: true`.
- Uploaded files are written to a temporary directory and deleted after processing. The extracted profile is saved in the browser only after the citizen confirms it; scheme matching uses the existing `/api/citizen/match` endpoint.
- OCR is not proof of authenticity. Citizens should check every extracted field and verify final eligibility with the official scheme authority.
- No DigiLocker or API Setu account is required for this upload flow. Text-based PDFs and TXT files can work without Tesseract; images and scanned PDFs need Tesseract installed (see step 8).

## Run the terminal assistant (optional)

```powershell
python main.py
python main.py --no-upload "I am 23 years old, live in a rural area, and need employment support"
python main.py --doc "C:\path\to\income.pdf" "I need help finding schemes"
```

The terminal assistant uses the same PostgreSQL scheme database. `--no-upload` skips the interactive document-upload prompt.

## Run automated tests

Install the requirements first, ensure the project folder is the current directory, then run:

```powershell
python run_all_tests.py
```

Database-dependent tests require PostgreSQL to be running and the `.env` credentials to point to a database populated with scheme data. The photo OCR check is skipped when Tesseract is not installed.

## Browser autofill extension (optional)

1. Start the dashboard at `http://127.0.0.1:8001`.
2. In Chrome, open `chrome://extensions`.
3. Enable **Developer mode**, choose **Load unpacked**, and select the project's `browser_extension` folder.
4. Open the dashboard test form at http://127.0.0.1:8001/dashboard-static/test_portal.html, or open `dashboard/static/test_portal.html` directly in Chrome.
5. Use the extension popup to connect to the local dashboard and test autofill. Review every field; the extension must never submit the form automatically.

## Common Windows issues

- **`python` or `py` not recognized:** reinstall Python and enable PATH, then reopen PowerShell.
- **`No module named psycopg2`:** activate `.venv` and run `python -m pip install -r requirements.txt -r requirements-dashboard.txt`.
- **Connection refused on port 5432:** start the PostgreSQL Windows service and confirm `DB_HOST`, `DB_PORT`, and credentials in `.env`.
- **Database does not exist:** create `jansahayak_db` in SQL Shell before importing schemes.
- **Tesseract not found:** install the Windows Tesseract program and set `TESSERACT_CMD` in `.env`.
- **Port 8001 already in use:** start with `python run_dashboard.py --port 9000`.
- **PowerShell activation blocked:** use the process-scoped execution policy command shown above.

## Project layout

- `agent/` — profile extraction and follow-up questions
- `engine/` — database rules, eligibility matching and profile storage
- `documents/` — document reading, OCR and profile extraction
- `services/` — scheme details, apply modes and document verification
- `dashboard/` — FastAPI application, API routes and browser UI
- `browser_extension/` — optional Chrome autofill extension
- `database/` — PostgreSQL schema and scheme importer
- `tests/` — automated checks and sample documents
