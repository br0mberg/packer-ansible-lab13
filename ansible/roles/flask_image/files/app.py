from flask import Flask, jsonify

app = Flask(__name__)


@app.get("/")
def index():
    return """<!doctype html>
<html lang="ru">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Практическая работа №13</title>
</head>
<body>
  <h1>Практическая работа №13</h1>
  <p>Flask работает за Nginx.</p>
</body>
</html>
"""


@app.get("/healthz")
def health():
    return jsonify(status="ok")
