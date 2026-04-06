# FRRC Backend API Documentation

## Base URL
```
http://localhost:5000
```

## Authentication
Most endpoints require Firebase ID token in Authorization header:
```
Authorization: Bearer <firebase-id-token>
```

## Public Endpoints

### 1. Get All Faculties
```http
GET /api/faculties
```

**Query Parameters:**
- `year` (optional): Filter by year (1st, 2nd, 3rd, 4th)
- `subject` (optional): Filter by subject name

**Response:**
```json
{
  "faculties": [
    {
      "id": "fac_1234567890",
      "name": "Dr. John Smith",
      "subject": "Mathematics",
      "year": "1st",
      "tagline": "Expert in Calculus",
      "average_rating": 4.5,
      "total_ratings": 10,
      "ratings": [],
      "comments": [],
      "created_at": "2024-01-01T00:00:00"
    }
  ]
}
```

### 2. Get Faculty Details
```http
GET /api/faculties/:faculty_id
```

**Response:** Same as above (single faculty object)

### 3. Get Faculty Comments
```http
GET /api/faculties/:faculty_id/comments
```

**Response:**
```json
{
  "comments": [
    {
      "user_id": "anonymous",
      "text": "Great teacher!",
      "timestamp": "2024-01-01T12:00:00"
    }
  ]
}
```

---

## Student Endpoints (Requires Auth)

### 1. Rate a Faculty
```http
POST /api/faculties/:faculty_id/rate
Authorization: Bearer <token>
Content-Type: application/json
```

**Request Body:**
```json
{
  "rating": 4,
  "comment": "Optional comment text"
}
```

**Response:**
```json
{
  "message": "Rating submitted successfully",
  "average_rating": 4.5,
  "total_ratings": 11
}
```

### 2. Add Comment
```http
POST /api/faculties/:faculty_id/comments
Authorization: Bearer <token>
Content-Type: application/json
```

**Request Body:**
```json
{
  "text": "Excellent explanation of concepts!"
}
```

**Response:**
```json
{
  "message": "Comment added successfully"
}
```

---

## Admin Endpoints (Requires Auth)

### 1. Create Single Faculty
```http
POST /api/admin/faculties
Authorization: Bearer <token>
Content-Type: application/json
```

**Request Body:**
```json
{
  "name": "Dr. Jane Doe",
  "subject": "Physics",
  "year": "2nd",
  "tagline": "Specialist in Quantum Mechanics"
}
```

**Response:**
```json
{
  "message": "Faculty added successfully",
  "faculty": {
    "id": "fac_1234567890",
    "name": "Dr. Jane Doe",
    ...
  }
}
```

### 2. Bulk Import Faculties
```http
POST /api/admin/faculties/bulk
Authorization: Bearer <token>
Content-Type: application/json
```

**Request Body:**
```json
{
  "faculties": [
    {
      "name": "Dr. John Smith",
      "subject": "Mathematics",
      "year": "1st",
      "tagline": "Expert in Calculus"
    },
    {
      "name": "Dr. Sarah Jones",
      "subject": "Physics",
      "year": "2nd",
      "tagline": "Specializes in Mechanics"
    }
  ]
}
```

**Response:**
```json
{
  "message": "Bulk import completed",
  "imported": 2,
  "errors": []
}
```

### 3. Get All Faculties (Admin)
```http
GET /api/admin/faculties
Authorization: Bearer <token>
```

**Response:** Same as public endpoint

---

## Health Check

### Check API Status
```http
GET /health
```

**Response:**
```json
{
  "status": "healthy"
}
```

---

## Error Responses

### 400 Bad Request
```json
{
  "message": "Missing required fields"
}
```

### 401 Unauthorized
```json
{
  "message": "Token is missing!"
}
```

### 404 Not Found
```json
{
  "message": "Faculty not found"
}
```

### 500 Internal Server Error
```json
{
  "message": "Internal server error"
}
```

---

## Curl Examples

### Get all faculties
```bash
curl http://localhost:5000/api/faculties
```

### Get faculties by year
```bash
curl "http://localhost:5000/api/faculties?year=2nd"
```

### Rate a faculty (requires token)
```bash
curl -X POST http://localhost:5000/api/faculties/fac_1234567890/rate \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"rating": 5, "comment": "Excellent!"}'
```

### Bulk import
```bash
curl -X POST http://localhost:5000/api/admin/faculties/bulk \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d @faculties.json
```

---

## Rate Limits
- Currently unlimited (consider implementing in production)

## CORS
- All origins allowed (configure for production)

## Response Format
- All responses are JSON
- Timestamps in ISO 8601 format

---

**Last Updated**: 2026-04-06
