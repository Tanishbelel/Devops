@echo off
REM Local development setup script for Windows

echo 🚀 Setting up FRRC Faculty Review App...

where docker >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo ❌ Docker is not installed. Please install Docker Desktop.
    exit /b 1
)

echo ✅ Docker found

REM Create environment file
if not exist .env (
    echo 📝 Creating .env file...
    (
        echo FIREBASE_DB_URL=https://your-project.firebaseio.com
        echo FLASK_ENV=development
        echo DEBUG=True
    ) > .env
    echo ⚠️  Please update .env with your Firebase database URL
)

REM Create firebase config if not exists
if not exist backend\firebase-config.json (
    echo ⚠️  Firebase config not found at backend\firebase-config.json
    echo    Please download from Firebase Console and place the file there
)

REM Build images
echo 🏗️  Building Docker images...
docker-compose build

REM Start services
echo 🌟 Starting services...
docker-compose up -d

REM Wait for services to be ready
echo ⏳ Waiting for services to be ready...
timeout /t 5

REM Check status
echo.
echo 📊 Service Status:
docker-compose ps

echo.
echo ✅ Setup complete!
echo.
echo 🌐 Access the application at:
echo    Frontend: http://localhost
echo    Backend:  http://localhost:5000
echo.
echo 📝 Useful commands:
echo    View logs:  docker-compose logs -f
echo    Stop:       docker-compose down
echo    Rebuild:    docker-compose build --no-cache
echo.
