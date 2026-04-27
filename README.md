# 🍎 Apple Health Data Sync System

A self-hosted system that syncs Apple Health data from your iPhone to a PostgreSQL database and visualizes it with Grafana dashboards.

## Architecture

```
┌──────────────┐       ┌──────────────┐       ┌──────────────┐
│   iOS App    │──────▶│  FastAPI API  │──────▶│  PostgreSQL  │
│  (HealthKit) │ HTTPS │   :8000      │  SQL  │    :5432     │
└──────────────┘       └──────────────┘       └──────┬───────┘
                                                     │
                                              ┌──────▼───────┐
                                              │   Grafana    │
                                              │    :3000     │
                                              └──────────────┘
```

## Features

- **Automatic Sync** — Background HealthKit data sync from iOS
- **Comprehensive Data** — Steps, heart rate, sleep, workouts, vitals, body measurements
- **Real-time Dashboards** — Pre-built Grafana dashboards with 20+ panels
- **Secure** — API key authentication, encrypted transport
- **Self-hosted** — Full control over your health data
- **Dockerized** — One-command deployment with Docker Compose

## Prerequisites

- **iOS Device** with Apple Health data
- **Xcode 15+** (for building the iOS app)
- **Docker** and **Docker Compose**
- **Python 3.12+** (for local backend development)

## Quick Start

### 1. Clone the Repository

```bash
git clone https://github.com/your-username/Apple-Health.git
cd Apple-Health
```

### 2. Configure Environment

```bash
cp .env.example .env
```

Edit `.env` and set secure passwords:

```
POSTGRES_PASSWORD=your_secure_password
SECRET_KEY=your_random_secret_key
GF_SECURITY_ADMIN_PASSWORD=your_grafana_password
```

> ⚠️ **Important:** Update the `DATABASE_URL` if you change `POSTGRES_PASSWORD`.

### 3. Start Services

```bash
docker-compose up -d
```

This starts PostgreSQL, the FastAPI backend, and Grafana.

### 4. Open the iOS Project

```bash
open ios/HealthSync.xcodeproj
```

### 5. Configure the iOS App

Set your server URL in the app settings (e.g., `http://your-server-ip:8000`).

### 6. Start Syncing

Grant HealthKit permissions when prompted and the app will begin syncing automatically.

## Services

| Service    | URL                        | Description              |
| ---------- | -------------------------- | ------------------------ |
| API        | http://localhost:8000      | FastAPI backend          |
| API Docs   | http://localhost:8000/docs | Interactive Swagger docs |
| Grafana    | http://localhost:3000      | Health dashboards        |
| PostgreSQL | localhost:5432             | Database                 |

## Database Schema

The database stores health data in normalized tables:

- **`users`** — Registered devices/users
- **`quantity_samples`** — Numeric health metrics (steps, heart rate, weight, etc.)
- **`category_samples`** — Categorical data (sleep analysis, etc.)
- **`workouts`** — Workout sessions with duration, distance, and energy
- **`correlations`** — Grouped samples (e.g., blood pressure readings)

## API Endpoints

| Method | Endpoint              | Description                |
| ------ | --------------------- | -------------------------- |
| POST   | `/api/v1/sync`        | Sync health data batch     |
| GET    | `/api/v1/health`      | API health check           |
| POST   | `/api/v1/auth/register` | Register a new device    |
| GET    | `/api/v1/samples`     | Query stored samples       |
| GET    | `/docs`               | Swagger API documentation  |

## Grafana Dashboards

Access Grafana at [http://localhost:3000](http://localhost:3000) with the credentials from your `.env` file.

### Pre-built Panels

- **Activity** — Steps, active energy, distance, flights climbed
- **Heart Health** — Heart rate (min/max/avg), resting HR, HRV, SpO₂
- **Body** — Weight trend, BMI, body fat percentage
- **Sleep** — Sleep stage breakdown (deep, core, REM, awake)
- **Workouts** — Type distribution, duration, distance, calories
- **Vitals** — Blood pressure, respiratory rate, temperature, glucose

## Security Considerations

- **Change all default passwords** in `.env` before deploying
- Use **HTTPS** in production (add a reverse proxy like nginx or Caddy)
- Keep `SECRET_KEY` private and random (use `openssl rand -hex 32`)
- The `.env` file is excluded from git via `.gitignore`
- Consider network-level access controls for the database port

## Troubleshooting

### Services won't start

```bash
docker-compose logs -f
```

### Database connection errors

Ensure the `db` service is healthy:

```bash
docker-compose ps
```

### iOS app can't connect

- Verify the server URL is reachable from your device
- Check that port 8000 is open on your firewall
- For local development, use your machine's local IP (not `localhost`)

### Grafana shows no data

- Verify the datasource is configured correctly in Grafana
- Check that data has been synced via the API
- Ensure the time range in Grafana covers your data

### Reset everything

```bash
docker-compose down -v  # Removes volumes (deletes all data!)
docker-compose up -d
```

## Development

### Backend (Python)

```bash
cd backend
python -m venv venv
source venv/bin/activate  # or venv\Scripts\activate on Windows
pip install -r requirements.txt
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

### iOS App

Open `ios/HealthSync.xcodeproj` in Xcode and run on a physical device (HealthKit requires a real device).

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE) for details.
