#!/bin/bash
# Local development setup script

echo "🚀 Setting up FRRC Faculty Review App..."

# Check Docker
if ! command -v docker &> /dev/null; then
    echo "❌ Docker is not installed. Please install Docker Desktop."
    exit 1
fi

echo "✅ Docker found"

# Check Docker Compose
if ! command -v docker-compose &> /dev/null; then
    echo "❌ Docker Compose is not installed."
    exit 1
fi

echo "✅ Docker Compose found"

# Create environment file
if [ ! -f .env ]; then
    echo "📝 Creating .env file..."
    cat > .env << EOF
FIREBASE_DB_URL=https://your-project.firebaseio.com
FLASK_ENV=development
DEBUG=True
EOF
    echo "⚠️  Please update .env with your Firebase database URL"
fi

# Create firebase config if not exists
if [ ! -f backend/firebase-config.json ]; then
    echo "⚠️  Firebase config not found at backend/firebase-config.json"
    echo "   Please download from Firebase Console and place the file there"
fi

# Build images
echo "🏗️  Building Docker images..."
docker-compose build

# Start services
echo "🌟 Starting services..."
docker-compose up -d

# Wait for services to be ready
echo "⏳ Waiting for services to be ready..."
sleep 5

# Check status
echo ""
echo "📊 Service Status:"
docker-compose ps

echo ""
echo "✅ Setup complete!"
echo ""
echo "🌐 Access the application at:"
echo "   Frontend: http://localhost"
echo "   Backend:  http://localhost:5000"
echo ""
echo "📝 Useful commands:"
echo "   View logs:  docker-compose logs -f"
echo "   Stop:       docker-compose down"
echo "   Rebuild:    docker-compose build --no-cache"
echo ""
