@echo off
REM Start Todo Application with proper Neon database configuration

echo ============================================
echo Starting Todo Application
echo ============================================
echo.

REM Stop and remove existing containers
echo [1/4] Stopping existing containers...
docker stop todo_backend todo-frontend 2>nul
docker rm todo_backend todo-frontend 2>nul
echo.

REM Start backend with Neon database
echo [2/4] Starting backend (connected to Neon PostgreSQL)...
docker run -d ^
  --name todo_backend ^
  -p 8000:8000 ^
  -e DATABASE_URL="postgresql://neondb_owner:npg_ozc8Kilj7DmF@ep-bitter-scene-a1rnmwhe-pooler.ap-southeast-1.aws.neon.tech/neondb?sslmode=require&channel_binding=require" ^
  -e JWT_SECRET="Hm/8t0wOsvm2ShISMO0LfNyKlO9BVOn5ZDRO4afzK5k=" ^
  -e JWT_ALGORITHM="HS256" ^
  -e JWT_AUDIENCE="todo-api" ^
  -e JWT_ISSUER="better-auth" ^
  -e ENVIRONMENT="development" ^
  -e CORS_ORIGINS="http://localhost:3000,http://localhost:5173,http://localhost:8000" ^
  todo_backend:latest

timeout /t 3 /nobreak >nul
echo.

REM Start frontend
echo [3/4] Starting frontend...
docker run -d ^
  --name todo-frontend ^
  -p 3000:3000 ^
  -e NEXT_PUBLIC_API_URL="http://localhost:8000" ^
  todo-frontend:latest

timeout /t 2 /nobreak >nul
echo.

REM Show status
echo [4/4] Checking status...
docker ps | findstr todo
echo.

echo ============================================
echo Application Started Successfully!
echo ============================================
echo Frontend: http://localhost:3000
echo Backend:  http://localhost:8000
echo API Docs: http://localhost:8000/api/docs
echo ============================================
echo.
echo Your data is now being saved to Neon PostgreSQL!
echo.
