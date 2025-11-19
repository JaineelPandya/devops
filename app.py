from flask import Flask, request, jsonify
from werkzeug.utils import secure_filename
import os
import time
from extractor import SkillExtractor

app = Flask(__name__)
extractor = SkillExtractor()

# HTML dashboard template
DASHBOARD_HTML = """
<!DOCTYPE html>
<html>
<head>
    <title>Resume Skills Extractor</title>
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            min-height: 100vh;
            display: flex;
            justify-content: center;
            align-items: center;
            padding: 20px;
        }
        .container {
            background: white;
            border-radius: 10px;
            box-shadow: 0 10px 40px rgba(0,0,0,0.3);
            max-width: 800px;
            width: 100%;
            padding: 40px;
        }
        h1 {
            color: #333;
            margin-bottom: 10px;
            text-align: center;
        }
        .subtitle {
            color: #666;
            text-align: center;
            margin-bottom: 30px;
            font-size: 14px;
        }
        .section {
            margin-bottom: 30px;
        }
        .section-title {
            color: #667eea;
            font-weight: 600;
            margin-bottom: 15px;
            border-bottom: 2px solid #667eea;
            padding-bottom: 10px;
        }
        textarea {
            width: 100%;
            padding: 12px;
            border: 1px solid #ddd;
            border-radius: 5px;
            font-size: 14px;
            resize: vertical;
            min-height: 120px;
            font-family: monospace;
        }
        button {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            padding: 12px 30px;
            border: none;
            border-radius: 5px;
            font-size: 16px;
            cursor: pointer;
            transition: transform 0.2s;
            width: 100%;
        }
        button:hover {
            transform: translateY(-2px);
        }
        button:active {
            transform: translateY(0);
        }
        .results {
            background: #f5f5f5;
            padding: 20px;
            border-radius: 5px;
            margin-top: 20px;
            min-height: 100px;
        }
        .skill-item {
            background: white;
            padding: 10px 15px;
            margin: 8px 0;
            border-left: 4px solid #667eea;
            border-radius: 3px;
            display: flex;
            justify-content: space-between;
            align-items: center;
        }
        .skill-name {
            font-weight: 600;
            color: #333;
        }
        .skill-confidence {
            background: #667eea;
            color: white;
            padding: 4px 10px;
            border-radius: 20px;
            font-size: 12px;
        }
        .error {
            color: #e74c3c;
            padding: 15px;
            background: #fadbd8;
            border-left: 4px solid #e74c3c;
            border-radius: 3px;
            margin-top: 20px;
        }
        .success {
            color: #27ae60;
            padding: 15px;
            background: #d5f4e6;
            border-left: 4px solid #27ae60;
            border-radius: 3px;
            margin-top: 20px;
        }
        .loading {
            display: none;
            text-align: center;
            color: #667eea;
        }
        .spinner {
            border: 3px solid #f3f3f3;
            border-top: 3px solid #667eea;
            border-radius: 50%;
            width: 30px;
            height: 30px;
            animation: spin 1s linear infinite;
            margin: 10px auto;
        }
        @keyframes spin {
            0% { transform: rotate(0deg); }
            100% { transform: rotate(360deg); }
        }
        .api-info {
            background: #ecf0f1;
            padding: 15px;
            border-radius: 5px;
            margin-top: 20px;
            font-size: 12px;
            color: #666;
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>🎯 Resume Skills Extractor</h1>
        <p class="subtitle">Extract skills from resume text instantly</p>
        
        <div class="section">
            <div class="section-title">Enter Your Resume Text</div>
            <textarea id="resumeText" placeholder="Paste your resume text here...
Example: I have 5 years of experience with Python, Kubernetes, Docker, and AWS"></textarea>
            <button onclick="extractSkills()">Extract Skills</button>
        </div>

        <div class="loading" id="loading">
            <div class="spinner"></div>
            <p>Analyzing text...</p>
        </div>

        <div class="results" id="results" style="display: none;"></div>

        <div class="api-info">
            <strong>API Endpoints:</strong><br>
            • POST /extract - Extract skills from text<br>
            • GET /health - Health check<br>
            <strong>Format:</strong> {"text": "your resume text"}
        </div>
    </div>

    <script>
        async function extractSkills() {
            const text = document.getElementById('resumeText').value;
            
            if (!text.trim()) {
                showError('Please enter some text');
                return;
            }

            showLoading(true);
            
            try {
                const response = await fetch('/extract', {
                    method: 'POST',
                    headers: {
                        'Content-Type': 'application/json',
                    },
                    body: JSON.stringify({ text: text })
                });

                const data = await response.json();
                
                if (!response.ok) {
                    throw new Error(data.error || 'Failed to extract skills');
                }

                displayResults(data);
            } catch (error) {
                showError(error.message);
            } finally {
                showLoading(false);
            }
        }

        function displayResults(data) {
            let html = `<div class="success">
                <strong>✓ Success!</strong> Found ${data.total_found} skill(s) in ${data.duration_ms}ms
            </div>`;
            
            if (data.skills && data.skills.length > 0) {
                html += '<div style="margin-top: 15px;">';
                data.skills.forEach(skill => {
                    const confidence = (skill.confidence * 100).toFixed(0);
                    html += `
                        <div class="skill-item">
                            <span class="skill-name">${skill.skill}</span>
                            <span class="skill-confidence">${confidence}% confidence</span>
                        </div>
                    `;
                });
                html += '</div>';
            } else {
                html += '<p style="text-align: center; color: #999; margin-top: 15px;">No skills detected</p>';
            }
            
            const resultsDiv = document.getElementById('results');
            resultsDiv.innerHTML = html;
            resultsDiv.style.display = 'block';
        }

        function showError(message) {
            const resultsDiv = document.getElementById('results');
            resultsDiv.innerHTML = `<div class="error"><strong>✗ Error:</strong> ${message}</div>`;
            resultsDiv.style.display = 'block';
        }

        function showLoading(show) {
            document.getElementById('loading').style.display = show ? 'block' : 'none';
        }

        // Extract skills on Enter key
        document.getElementById('resumeText').addEventListener('keydown', function(e) {
            if (e.ctrlKey && e.key === 'Enter') {
                extractSkills();
            }
        });
    </script>
</body>
</html>
"""

@app.route('/', methods=['GET'])
def dashboard():
    return DASHBOARD_HTML, 200, {'Content-Type': 'text/html; charset=utf-8'}

@app.route('/health', methods=['GET'])
def health_check():
    return jsonify({"status": "ok"})

@app.route('/extract', methods=['POST', 'GET'])
def extract_skills():
    start_time = time.time()
    
    # Handle both JSON and file upload
    if 'file' in request.files:
        file = request.files['file']
        if file.filename == '':
            return jsonify({"error": "No file selected"}), 400
        if file and file.filename and file.filename.endswith('.txt'):
            text = file.read().decode('utf-8')
        else:
            return jsonify({"error": "Only .txt files are supported"}), 400
    else:
        data = request.get_json()
        if not data or 'text' not in data:
            return jsonify({"error": "No text provided"}), 400
        text = data['text']
    
    # Extract skills
    try:
        skills = extractor.extract_skills(text)
        duration_ms = int((time.time() - start_time) * 1000)
        
        return jsonify({
            "skills": skills,
            "duration_ms": duration_ms,
            "total_found": len(skills)
        })
    except Exception as e:
        return jsonify({"error": str(e)}), 500

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=8000, debug=False)
