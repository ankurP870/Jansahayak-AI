# JanSahayak-AI dashboard image (used by Render, see render.yaml).
# Docker is needed because document reading uses the Tesseract OCR program,
# which Render's plain Python runtime cannot install.
FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1
RUN apt-get update \
 && apt-get install -y --no-install-recommends tesseract-ocr tesseract-ocr-hin libglib2.0-0 \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY requirements.txt requirements-dashboard.txt ./
RUN pip install -r requirements.txt -r requirements-dashboard.txt

COPY . .
RUN useradd --create-home appuser && chown -R appuser /app
USER appuser

EXPOSE 10000
CMD ["sh", "deploy/start.sh"]
