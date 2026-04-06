"""
Faculty Review Review Collaborative (FRRC) App - Backend
SQLite-based Flask API with Admin/User Authentication
"""

from flask import Flask, request, jsonify
from flask_cors import CORS
from functools import wraps
import sqlite3
import json
import os
from datetime import datetime, timedelta
import logging
import uuid
import hashlib
import secrets

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = Flask(__name__)
CORS(app)

# Database configuration
DATABASE = os.getenv('DATABASE_PATH', 'faculties.db')
ADMIN_EMAIL = 'admin@faculty.local'
ADMIN_PASSWORD = 'admin123'  # Change this in production!

# Ensure database directory exists
os.makedirs(os.path.dirname(DATABASE) or '.', exist_ok=True)

def get_db():
    """Get database connection"""
    conn = sqlite3.connect(DATABASE)
    conn.row_factory = sqlite3.Row
    return conn

def hash_password(password):
    """Hash password with salt"""
    salt = secrets.token_hex(16)
    hash_obj = hashlib.pbkdf2_hmac('sha256', password.encode(), salt.encode(), 100000)
    return f"{salt}${hash_obj.hex()}"

def verify_password(password, hashed):
    """Verify password against hash"""
    try:
        salt, hash_hex = hashed.split('$')
        hash_obj = hashlib.pbkdf2_hmac('sha256', password.encode(), salt.encode(), 100000)
        return hash_obj.hex() == hash_hex
    except:
        return False

def init_db():
    """Initialize database schema"""
    conn = get_db()
    c = conn.cursor()
    
    # Create users table
    c.execute('''
        CREATE TABLE IF NOT EXISTS users (
            id TEXT PRIMARY KEY,
            email TEXT UNIQUE NOT NULL,
            password_hash TEXT NOT NULL,
            is_admin INTEGER DEFAULT 0,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP
        )
    ''')
    
    # Create faculties table
    c.execute('''
        CREATE TABLE IF NOT EXISTS faculties (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            subject TEXT NOT NULL,
            year TEXT NOT NULL,
            tagline TEXT,
            photo TEXT,
            average_rating REAL DEFAULT 0,
            total_ratings INTEGER DEFAULT 0,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP
        )
    ''')
    
    # Create ratings table
    c.execute('''
        CREATE TABLE IF NOT EXISTS ratings (
            id TEXT PRIMARY KEY,
            faculty_id TEXT NOT NULL,
            rating INTEGER NOT NULL,
            comment TEXT,
            user_id TEXT DEFAULT 'anonymous',
            timestamp TEXT DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (faculty_id) REFERENCES faculties(id)
        )
    ''')
    
    # Create sessions table for token storage
    c.execute('''
        CREATE TABLE IF NOT EXISTS sessions (
            id TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            token TEXT UNIQUE NOT NULL,
            expires_at TEXT NOT NULL,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (user_id) REFERENCES users(id)
        )
    ''')
    
    conn.commit()
    
    # Create admin user if not exists
    try:
        c.execute('SELECT * FROM users WHERE email = ?', (ADMIN_EMAIL,))
        if not c.fetchone():
            admin_id = f"usr_{uuid.uuid4().hex[:8]}"
            c.execute('''
                INSERT INTO users (id, email, password_hash, is_admin)
                VALUES (?, ?, ?, 1)
            ''', (admin_id, ADMIN_EMAIL, hash_password(ADMIN_PASSWORD)))
            conn.commit()
            logger.info(f"Admin user created: {ADMIN_EMAIL}")
    except Exception as e:
        logger.warning(f"Admin user creation warning: {e}")
        conn.rollback()
    
    conn.close()
    logger.info("Database initialized successfully")

# Initialize database on startup
init_db()

# ========================
# Authentication Routes
# ========================

@app.route('/api/auth/register', methods=['POST'])
def register():
    """Register a new user (not admin)"""
    try:
        data = request.json
        email = data.get('email', '').strip()
        password = data.get('password', '')
        
        if not email or not password:
            return jsonify({'message': 'Email and password required'}), 400
        
        if len(password) < 6:
            return jsonify({'message': 'Password must be at least 6 characters'}), 400
        
        conn = get_db()
        c = conn.cursor()
        
        # Check if email exists
        c.execute('SELECT * FROM users WHERE email = ?', (email,))
        if c.fetchone():
            conn.close()
            return jsonify({'message': 'Email already registered'}), 400
        
        user_id = f"usr_{uuid.uuid4().hex[:8]}"
        password_hash = hash_password(password)
        
        c.execute('''
            INSERT INTO users (id, email, password_hash, is_admin)
            VALUES (?, ?, ?, 0)
        ''', (user_id, email, password_hash))
        
        conn.commit()
        conn.close()
        
        return jsonify({'message': 'Registration successful. You can now login.'}), 201
    except Exception as e:
        logger.error(f"Registration error: {e}")
        return jsonify({'message': f'Error: {str(e)}'}), 500


@app.route('/api/auth/login', methods=['POST'])
def login():
    """Login user"""
    try:
        data = request.json
        email = data.get('email', '').strip()
        password = data.get('password', '')
        
        if not email or not password:
            return jsonify({'message': 'Email and password required'}), 400
        
        conn = get_db()
        c = conn.cursor()
        c.execute('SELECT * FROM users WHERE email = ?', (email,))
        user = c.fetchone()
        
        if not user or not verify_password(password, user['password_hash']):
            conn.close()
            return jsonify({'message': 'Invalid email or password'}), 401
        
        # Create session token
        token = secrets.token_urlsafe(32)
        session_id = f"ses_{uuid.uuid4().hex[:8]}"
        expires_at = (datetime.now() + timedelta(days=7)).isoformat()
        
        c.execute('''
            INSERT INTO sessions (id, user_id, token, expires_at)
            VALUES (?, ?, ?, ?)
        ''', (session_id, user['id'], token, expires_at))
        
        conn.commit()
        conn.close()
        
        return jsonify({
            'message': 'Login successful',
            'token': token,
            'user': {
                'id': user['id'],
                'email': user['email'],
                'is_admin': bool(user['is_admin'])
            }
        }), 200
    except Exception as e:
        logger.error(f"Login error: {e}")
        return jsonify({'message': f'Error: {str(e)}'}), 500


@app.route('/api/auth/logout', methods=['POST'])
def logout():
    """Logout user"""
    try:
        token = request.headers.get('Authorization', '').split('Bearer ')[-1]
        
        if token:
            conn = get_db()
            c = conn.cursor()
            c.execute('DELETE FROM sessions WHERE token = ?', (token,))
            conn.commit()
            conn.close()
        
        return jsonify({'message': 'Logged out successfully'}), 200
    except Exception as e:
        return jsonify({'message': f'Error: {str(e)}'}), 500


# ========================
# Token Verification
# ========================

def verify_token(f):
    @wraps(f)
    def decorated_function(*args, **kwargs):
        token = request.headers.get('Authorization', '').split('Bearer ')[-1]
        
        if not token:
            return jsonify({'message': 'Token is missing!'}), 401
        
        try:
            conn = get_db()
            c = conn.cursor()
            c.execute('SELECT * FROM sessions WHERE token = ? AND expires_at > ?', 
                     (token, datetime.now().isoformat()))
            session = c.fetchone()
            
            if not session:
                conn.close()
                return jsonify({'message': 'Invalid or expired token'}), 401
            
            c.execute('SELECT * FROM users WHERE id = ?', (session['user_id'],))
            user = c.fetchone()
            conn.close()
            
            if not user:
                return jsonify({'message': 'User not found'}), 401
            
            request.user = dict(user)
            request.user_id = user['id']
            request.is_admin = bool(user['is_admin'])
            return f(*args, **kwargs)
        except Exception as e:
            logger.error(f"Token verification error: {e}")
            return jsonify({'message': 'Token verification failed'}), 401
    
    return decorated_function


def require_admin(f):
    @wraps(f)
    @verify_token
    def decorated_function(*args, **kwargs):
        if not request.is_admin:
            return jsonify({'message': 'Admin access required'}), 403
        return f(*args, **kwargs)
    return decorated_function

# ========================
# Admin Routes
# ========================

@app.route('/api/admin/faculties', methods=['POST'])
@require_admin
def create_faculty():
    """Admin: Add a new faculty"""
    try:
        data = request.json
        
        if not all(k in data for k in ['name', 'subject', 'year', 'tagline']):
            return jsonify({'message': 'Missing required fields'}), 400
        
        faculty_id = f"fac_{uuid.uuid4().hex[:8]}"
        photo = data.get('photo', None)  # Base64 encoded photo
        conn = get_db()
        c = conn.cursor()
        
        c.execute('''
            INSERT INTO faculties (id, name, subject, year, tagline, photo)
            VALUES (?, ?, ?, ?, ?, ?)
        ''', (faculty_id, data['name'], data['subject'], data['year'], data['tagline'], photo))
        
        conn.commit()
        conn.close()
        
        return jsonify({
            'message': 'Faculty added successfully',
            'faculty_id': faculty_id
        }), 201
    except Exception as e:
        logger.error(f"Error adding faculty: {e}", exc_info=True)
        return jsonify({'message': f'Error: {str(e)}'}), 500


@app.route('/api/admin/faculties/bulk', methods=['POST'])
@require_admin
def bulk_import_faculties():
    """Admin: Bulk import faculties"""
    try:
        data = request.json
        
        if 'faculties' not in data:
            return jsonify({'message': 'Missing faculties list'}), 400
        
        imported = []
        errors = []
        conn = get_db()
        c = conn.cursor()
        
        for faculty in data['faculties']:
            try:
                faculty_id = f"fac_{uuid.uuid4().hex[:8]}"
                photo = faculty.get('photo', None)
                c.execute('''
                    INSERT INTO faculties (id, name, subject, year, tagline, photo)
                    VALUES (?, ?, ?, ?, ?, ?)
                ''', (faculty_id, faculty['name'], faculty['subject'], 
                      faculty['year'], faculty.get('tagline', ''), photo))
                imported.append(faculty_id)
            except Exception as e:
                errors.append({'faculty': faculty.get('name', 'Unknown'), 'error': str(e)})
        
        conn.commit()
        conn.close()
        
        return jsonify({
            'message': 'Bulk import completed',
            'imported': len(imported),
            'errors': errors
        }), 201
    except Exception as e:
        logger.error(f"Error in bulk import: {e}", exc_info=True)
        return jsonify({'message': f'Error: {str(e)}'}), 500


@app.route('/api/admin/faculties', methods=['GET'])
@require_admin
def get_all_faculties():
    """Admin: Get all faculties with stats"""
    try:
        conn = get_db()
        c = conn.cursor()
        c.execute('SELECT * FROM faculties ORDER BY created_at DESC')
        faculties = [dict(row) for row in c.fetchall()]
        conn.close()
        return jsonify({'faculties': faculties}), 200
    except Exception as e:
        logger.error(f"Error fetching all faculties: {e}", exc_info=True)
        return jsonify({'message': f'Error: {str(e)}'}), 500


# ========================
# Student Routes
# ========================

@app.route('/api/faculties', methods=['GET'])
def get_faculties():
    """Student: Get all faculties (public)"""
    try:
        year = request.args.get('year')
        subject = request.args.get('subject')
        
        conn = get_db()
        c = conn.cursor()
        
        query = 'SELECT * FROM faculties'
        params = []
        
        if year or subject:
            conditions = []
            if year:
                conditions.append('year = ?')
                params.append(year)
            if subject:
                conditions.append('LOWER(subject) LIKE ?')
                params.append(f'%{subject.lower()}%')
            query += ' WHERE ' + ' AND '.join(conditions)
        
        c.execute(query, params)
        faculties = [dict(row) for row in c.fetchall()]
        conn.close()
        
        return jsonify({'faculties': faculties}), 200
    except Exception as e:
        logger.error(f"Error fetching faculties: {e}", exc_info=True)
        return jsonify({'message': f'Error: {str(e)}'}), 500


@app.route('/api/faculties/<faculty_id>', methods=['GET'])
def get_faculty(faculty_id):
    """Student: Get specific faculty details"""
    try:
        conn = get_db()
        c = conn.cursor()
        c.execute('SELECT * FROM faculties WHERE id = ?', (faculty_id,))
        row = c.fetchone()
        faculty = dict(row) if row else None
        conn.close()
        
        if not faculty:
            return jsonify({'message': 'Faculty not found'}), 404
        
        return jsonify(faculty), 200
    except Exception as e:
        logger.error(f"Error fetching faculty: {e}", exc_info=True)
        return jsonify({'message': f'Error: {str(e)}'}), 500


@app.route('/api/faculties/<faculty_id>/rate', methods=['POST'])
def rate_faculty(faculty_id):
    """Rate a faculty (anonymous or logged-in user)"""
    try:
        data = request.json
        
        if 'rating' not in data or not (1 <= data['rating'] <= 5):
            return jsonify({'message': 'Rating must be between 1 and 5'}), 400
        
        # Get user ID (anonymous or from session)
        token = request.headers.get('Authorization', '').split('Bearer ')[-1]
        user_id = 'anonymous'
        
        if token:
            conn_temp = get_db()
            c_temp = conn_temp.cursor()
            c_temp.execute('SELECT user_id FROM sessions WHERE token = ?', (token,))
            session = c_temp.fetchone()
            if session:
                user_id = session['user_id']
            conn_temp.close()
        
        comment = data.get('comment', '').strip()
        
        conn = get_db()
        c = conn.cursor()
        
        # Check if faculty exists
        c.execute('SELECT * FROM faculties WHERE id = ?', (faculty_id,))
        faculty = c.fetchone()
        
        if not faculty:
            conn.close()
            return jsonify({'message': 'Faculty not found'}), 404
        
        # Insert rating
        rating_id = f"rat_{uuid.uuid4().hex[:8]}"
        c.execute('''
            INSERT INTO ratings (id, faculty_id, rating, comment, user_id)
            VALUES (?, ?, ?, ?, ?)
        ''', (rating_id, faculty_id, data['rating'], comment, user_id))
        
        # Calculate average rating
        c.execute('SELECT AVG(rating) as avg_rating, COUNT(*) as total FROM ratings WHERE faculty_id = ?', 
                 (faculty_id,))
        result = c.fetchone()
        avg_rating = result['avg_rating'] or 0
        total_ratings = result['total'] or 0
        
        # Update faculty average rating
        c.execute('''
            UPDATE faculties SET average_rating = ?, total_ratings = ? WHERE id = ?
        ''', (round(avg_rating, 2), total_ratings, faculty_id))
        
        conn.commit()
        conn.close()
        
        return jsonify({
            'message': 'Rating submitted successfully',
            'average_rating': round(avg_rating, 2),
            'total_ratings': total_ratings
        }), 201
    except Exception as e:
        logger.error(f"Error submitting rating: {e}", exc_info=True)
        return jsonify({'message': f'Error: {str(e)}'}), 500


@app.route('/api/faculties/<faculty_id>/comments', methods=['POST'])
def add_comment(faculty_id):
    """Add comment to faculty (anonymous or logged-in)"""
    try:
        data = request.json
        
        if 'text' not in data or not data['text'].strip():
            return jsonify({'message': 'Comment cannot be empty'}), 400
        
        # Get user ID (anonymous or from session)
        token = request.headers.get('Authorization', '').split('Bearer ')[-1]
        user_id = 'anonymous'
        
        if token:
            conn_temp = get_db()
            c_temp = conn_temp.cursor()
            c_temp.execute('SELECT user_id FROM sessions WHERE token = ?', (token,))
            session = c_temp.fetchone()
            if session:
                user_id = session['user_id']
            conn_temp.close()
        
        # Check if faculty exists
        conn = get_db()
        c = conn.cursor()
        c.execute('SELECT * FROM faculties WHERE id = ?', (faculty_id,))
        
        if not c.fetchone():
            conn.close()
            return jsonify({'message': 'Faculty not found'}), 404
        
        # For now, comments are stored as part of ratings with empty rating
        rating_id = f"rat_{uuid.uuid4().hex[:8]}"
        c.execute('''
            INSERT INTO ratings (id, faculty_id, rating, comment, user_id)
            VALUES (?, ?, 0, ?, ?)
        ''', (rating_id, faculty_id, data['text'], user_id))
        
        conn.commit()
        conn.close()
        return jsonify({'message': 'Comment added successfully'}), 201
    except Exception as e:
        logger.error(f"Error adding comment: {e}", exc_info=True)
        return jsonify({'message': f'Error: {str(e)}'}), 500


@app.route('/api/faculties/<faculty_id>/ratings', methods=['GET'])
def get_ratings(faculty_id):
    """Get all ratings for a faculty"""
    try:
        conn = get_db()
        c = conn.cursor()
        
        c.execute('SELECT rating, comment, timestamp FROM ratings WHERE faculty_id = ? ORDER BY timestamp DESC', 
                 (faculty_id,))
        ratings = [dict(row) for row in c.fetchall()]
        conn.close()
        
        return jsonify({'ratings': ratings}), 200
    except Exception as e:
        logger.error(f"Error fetching ratings: {e}", exc_info=True)
        return jsonify({'message': f'Error: {str(e)}'}), 500


# ========================
# Health Check
# ========================

@app.route('/health', methods=['GET'])
def health():
    """Health check endpoint"""
    return jsonify({'status': 'healthy'}), 200


@app.route('/', methods=['GET'])
def root():
    """Root endpoint"""
    return jsonify({'message': 'FRRC Faculty Review API v2.0 (SQLite + Auth)'}), 200


# ========================
# Error Handlers
# ========================

@app.errorhandler(404)
def not_found(error):
    return jsonify({'message': 'Endpoint not found'}), 404


@app.errorhandler(500)
def internal_error(error):
    logger.error(f"Internal server error: {error}")
    return jsonify({'message': 'Internal server error'}), 500


if __name__ == '__main__':
    debug_mode = os.getenv('FLASK_ENV', 'production') == 'development'
    app.run(host='0.0.0.0', port=5000, debug=debug_mode)
