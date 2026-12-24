FROM python:3.12-slim
COPY app.py /app.py
USER 10001
EXPOSE 8080
CMD ["python", "-B", "/app.py"]
