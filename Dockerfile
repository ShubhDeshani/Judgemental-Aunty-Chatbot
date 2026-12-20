FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    HF_HUB_DISABLE_PROGRESS_BARS=1 \
    HF_HUB_DISABLE_SYMLINKS_WARNING=1 \
    TRANSFORMERS_VERBOSITY=error \
    TOKENIZERS_PARALLELISM=false \
    ANONYMIZED_TELEMETRY=FALSE \
    OMP_NUM_THREADS=1 \
    MKL_NUM_THREADS=1 \
    HF_HOME=/app/.cache/huggingface

WORKDIR /app

# System deps: build wheels for chromadb/onnxruntime, plus curl for healthchecks
RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential \
        curl \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt .

# CPU-only torch first so sentence-transformers does not pull the ~2GB CUDA build
RUN pip install --upgrade pip \
    && pip install torch --index-url https://download.pytorch.org/whl/cpu \
    && pip install -r requirements.txt

COPY . .

# Bake the embedding model + Chroma index into the image so startup is fast
# and needs no Hugging Face download at runtime.
RUN python build_index.py

EXPOSE 8000

# Railway injects PORT; fall back to 8000 locally
CMD uvicorn server:app --host 0.0.0.0 --port ${PORT:-8000}
