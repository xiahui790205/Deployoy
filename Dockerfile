FROM python:3.11-slim

WORKDIR /app

ENV PYTHONUNBUFFERED=1 \
    PORT=3000

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# 将代码打进镜像，保证 docker run / Docker Hub 镜像可独立运行
COPY app.py ./
COPY static/ ./static/

EXPOSE 3000

CMD ["python", "app.py"]
