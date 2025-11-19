# Quick Start Guide - Resume Skills Extractor

## What's Fixed

✅ **Dashboard Added** - Beautiful web interface at `http://localhost:8000/`  
✅ **Port Changed** - App now runs on port 8000 (was 8080)  
✅ **404 Error Fixed** - Root route (/) now serves the dashboard  
✅ **Visual Feedback** - Real-time skill extraction with confidence scores  

## Running Locally

### Start the App

From the `app/` directory:

```bash
python app.py
```

The app will start on:
- **Local:** http://127.0.0.1:8000
- **Network:** http://192.168.29.248:8000

### Access the Dashboard

Open your browser and go to:
```
http://localhost:8000/
```

You'll see a beautiful dashboard where you can:
1. Paste resume text
2. Click "Extract Skills"
3. See results with confidence scores

## API Endpoints

### 1. Dashboard (GET)
```
GET http://localhost:8000/
```
Returns the interactive web dashboard.

### 2. Health Check (GET)
```
GET http://localhost:8000/health
```
Response:
```json
{"status": "ok"}
```

### 3. Extract Skills (POST)
```
POST http://localhost:8000/extract
Content-Type: application/json

{
  "text": "I have 5 years of experience with Python, Kubernetes, Docker, and AWS"
}
```

Response:
```json
{
  "skills": [
    {"skill": "Python", "match": "python", "confidence": 1.0},
    {"skill": "Kubernetes", "match": "kubernetes", "confidence": 1.0},
    {"skill": "Docker", "match": "docker", "confidence": 1.0},
    {"skill": "AWS", "match": "aws", "confidence": 1.0}
  ],
  "duration_ms": 12,
  "total_found": 4
}
```

## Testing with curl

### Extract Skills
```bash
curl -X POST http://localhost:8000/extract \
  -H "Content-Type: application/json" \
  -d '{"text":"I have experience with Python, Kubernetes, and Docker"}'
```

### Health Check
```bash
curl http://localhost:8000/health
```

## Keyboard Shortcuts

In the dashboard:
- **Ctrl + Enter** - Extract skills (shortcut in text area)

## File Structure

```
app/
├── app.py              # Main Flask application with dashboard
├── extractor.py        # SkillExtractor class
├── skills.json         # Skills database
├── requirements.txt    # Python dependencies
└── .venv/             # Virtual environment
```

## Configuration

### Change Skills Database

Edit `app/skills.json` to add or modify skills:

```json
{
  "Python": ["python", "py", "python3"],
  "Kubernetes": ["kubernetes", "k8s"],
  "Docker": ["docker"],
  "AWS": ["aws", "amazon web services"],
  "Node.js": ["nodejs", "node.js", "node"]
}
```

## Troubleshooting

### Port Already in Use

If you get "Address already in use" error:
1. Kill existing Python processes: `taskkill /F /IM python.exe`
2. Or change port in `app.py` line: `app.run(host='0.0.0.0', port=8000, debug=False)`

### Module Not Found Errors

Reinstall dependencies:
```bash
pip install --force-reinstall -r app/requirements.txt
```

### Dashboard Not Loading

1. Check if Flask is running: `http://localhost:8000/health` should return `{"status":"ok"}`
2. Check console for errors
3. Ensure port 8000 is not blocked by firewall

## Next Steps

- Customize `skills.json` with your domain-specific skills
- Deploy to GKE using the [GKE_DEPLOYMENT_GUIDE.md](./GKE_DEPLOYMENT_GUIDE.md)
- Integrate with your application via REST API

---

**Ready to use!** Open http://localhost:8000 in your browser.
