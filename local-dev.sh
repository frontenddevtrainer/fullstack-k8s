#!/bin/bash

# Local Development Setup Script
set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🛠️  Setting up local development environment${NC}"

# Function to print colored output
print_status() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Check if Docker is running
if ! docker info &> /dev/null; then
    print_error "Docker is not running. Please start Docker first."
    exit 1
fi

print_status "Docker is running"

# Check if Node.js is installed
if ! command -v node &> /dev/null; then
    print_error "Node.js is not installed. Please install Node.js first."
    exit 1
fi

print_status "Node.js is available: $(node --version)"

# Start MongoDB using Docker
echo -e "${BLUE}🍃 Starting MongoDB container...${NC}"
docker run -d \
    --name fullstack-mongodb \
    -p 27017:27017 \
    -e MONGO_INITDB_ROOT_USERNAME=admin \
    -e MONGO_INITDB_ROOT_PASSWORD=password123 \
    -e MONGO_INITDB_DATABASE=fullstack-app \
    --restart unless-stopped \
    mongo:7.0

sleep 5
print_status "MongoDB started on port 27017"

# Setup backend
echo -e "${BLUE}🔧 Setting up backend...${NC}"
cd backend

# Install dependencies
npm install
print_status "Backend dependencies installed"

# Create local environment file
cat > .env << EOF
PORT=5000
MONGODB_URI=mongodb://admin:password123@localhost:27017/fullstack-app?authSource=admin
NODE_ENV=development
EOF

print_status "Backend environment configured"

# Start backend in background
echo "Starting backend server..."
npm start &
BACKEND_PID=$!
sleep 3

# Check if backend is running
if curl -f http://localhost:5000/health &> /dev/null; then
    print_status "Backend is running on http://localhost:5000"
else
    print_warning "Backend might not be fully ready yet"
fi

cd ..

# Setup frontend
echo -e "${BLUE}🎨 Setting up frontend...${NC}"
cd frontend

# Install dependencies
npm install
print_status "Frontend dependencies installed"

# Create local environment file
cat > .env << EOF
REACT_APP_API_URL=http://localhost:5000
EOF

print_status "Frontend environment configured"

# Start frontend
echo "Starting frontend server..."
npm start &
FRONTEND_PID=$!
sleep 5

print_status "Frontend is starting on http://localhost:3000"

cd ..

# Display status
echo -e "${GREEN}🎉 Local development environment is ready!${NC}"
echo ""
echo "Services running:"
echo "  📊 MongoDB: mongodb://localhost:27017"
echo "  🔧 Backend API: http://localhost:5000"
echo "  🎨 Frontend: http://localhost:3000"
echo ""
echo "To stop services:"
echo "  docker stop fullstack-mongodb"
echo "  kill $BACKEND_PID  # Backend"
echo "  kill $FRONTEND_PID  # Frontend"
echo ""
echo "API Endpoints:"
echo "  GET  /api/info - API information"
echo "  GET  /api/tasks - Get all tasks"
echo "  POST /api/tasks - Create a task"
echo "  PUT  /api/tasks/:id - Update a task"
echo "  DELETE /api/tasks/:id - Delete a task"
echo ""
echo "Development workflow:"
echo "1. Make changes to your code"
echo "2. Both frontend and backend support hot reload"
echo "3. Test your changes at http://localhost:3000"
echo "4. Build Docker images: docker build -t my-app ."