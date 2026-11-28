# ---------- etapa 1: compila o whisper.cpp e baixa o modelo ----------
FROM python:3.12-slim AS whisper
RUN apt-get update \
 && apt-get install -y --no-install-recommends git build-essential cmake curl ca-certificates \
 && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 https://github.com/ggml-org/whisper.cpp /tmp/whisper.cpp \
 && cd /tmp/whisper.cpp \
 && cmake -B build -DBUILD_SHARED_LIBS=OFF -DWHISPER_BUILD_TESTS=OFF \
 && cmake --build build -j2 --config Release --target whisper-cli
RUN mkdir -p /models \
 && curl -fL -o /models/ggml-tiny-q5_1.bin \
    https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-tiny-q5_1.bin

# ---------- etapa 2: imagem final ----------
FROM python:3.12-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends ffmpeg libgomp1 libstdc++6 \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY --from=whisper /tmp/whisper.cpp/build/bin/whisper-cli /usr/local/bin/whisper-cli
COPY --from=whisper /models /app/models

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY . .

CMD ["sh", "-c", "gunicorn app:app --workers 1 --threads 4 --timeout 300 --bind 0.0.0.0:${PORT:-5000}"]
