FROM python:3.12-slim
RUN pip install --no-cache-dir "oci>=2.150,<3"
COPY main.py /app/main.py
USER 10001
EXPOSE 8080
CMD ["python", "/app/main.py"]
