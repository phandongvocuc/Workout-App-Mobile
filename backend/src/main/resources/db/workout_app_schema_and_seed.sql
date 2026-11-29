-- HydroFit / Workout App PostgreSQL Schema (Full Foreign Keys for DBeaver ER Diagram)
-- Database: workout_app (localhost:5432)
-- Tables: "user", admin, exercise, weekly_schedule, weekly_schedule_exercise, water_history, daily_goal_history

CREATE TABLE IF NOT EXISTS "user" (
    id BIGSERIAL PRIMARY KEY,
    email VARCHAR(150) NOT NULL UNIQUE,
    password VARCHAR(150) NOT NULL,
    full_name VARCHAR(120) NOT NULL,
    phone VARCHAR(40),
    fitness_goal VARCHAR(80),
    membership_tier VARCHAR(60),
    height_cm DOUBLE PRECISION,
    weight_kg DOUBLE PRECISION,
    age INTEGER,
    gender VARCHAR(20),
    daily_water_target_ml INTEGER NOT NULL DEFAULT 2000,
    role VARCHAR(20) NOT NULL DEFAULT 'USER',
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS admin (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT UNIQUE REFERENCES "user"(id) ON DELETE SET NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    password VARCHAR(150) NOT NULL,
    full_name VARCHAR(120) NOT NULL,
    phone VARCHAR(40),
    height_cm DOUBLE PRECISION,
    weight_kg DOUBLE PRECISION,
    age INTEGER,
    gender VARCHAR(20),
    daily_water_target_ml INTEGER NOT NULL DEFAULT 2000,
    role VARCHAR(30) NOT NULL DEFAULT 'ADMIN',
    department VARCHAR(80),
    can_manage_exercises BOOLEAN NOT NULL DEFAULT TRUE,
    can_manage_users BOOLEAN NOT NULL DEFAULT TRUE,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS exercise (
    id BIGSERIAL PRIMARY KEY,
    code VARCHAR(100) NOT NULL UNIQUE,
    name VARCHAR(150) NOT NULL,
    muscle_group VARCHAR(60) NOT NULL,
    exercise_type VARCHAR(60) NOT NULL,
    equipment VARCHAR(60) NOT NULL,
    image_url VARCHAR(500) NOT NULL,
    youtube_url VARCHAR(500),
    instructions TEXT NOT NULL,
    default_duration_sec INTEGER NOT NULL DEFAULT 30,
    calories_per_min DOUBLE PRECISION DEFAULT 6.5,
    created_by_admin_id BIGINT REFERENCES admin(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS weekly_schedule (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT REFERENCES "user"(id) ON DELETE CASCADE,
    admin_id BIGINT REFERENCES admin(id) ON DELETE CASCADE,
    day_of_week INTEGER NOT NULL,
    time_hour INTEGER NOT NULL,
    time_minute INTEGER NOT NULL,
    title VARCHAR(150) NOT NULL,
    description VARCHAR(400),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS weekly_schedule_exercise (
    id BIGSERIAL PRIMARY KEY,
    weekly_schedule_id BIGINT NOT NULL REFERENCES weekly_schedule(id) ON DELETE CASCADE,
    exercise_id BIGINT NOT NULL REFERENCES exercise(id) ON DELETE CASCADE,
    exercise_code VARCHAR(100) NOT NULL,
    sort_order INTEGER NOT NULL,
    rest_seconds_after INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS water_history (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT REFERENCES "user"(id) ON DELETE CASCADE,
    admin_id BIGINT REFERENCES admin(id) ON DELETE CASCADE,
    amount_ml INTEGER NOT NULL,
    drink_context VARCHAR(30) NOT NULL DEFAULT 'NORMAL',
    daily_target_ml INTEGER NOT NULL DEFAULT 2000,
    exercise_name VARCHAR(150),
    note VARCHAR(255),
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS daily_goal_history (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT REFERENCES "user"(id) ON DELETE CASCADE,
    admin_id BIGINT REFERENCES admin(id) ON DELETE CASCADE,
    weekly_schedule_id BIGINT REFERENCES weekly_schedule(id) ON DELETE SET NULL,
    week_start_date DATE NOT NULL,
    day_of_week INTEGER NOT NULL,
    goal_date DATE NOT NULL,
    goal_title VARCHAR(150) NOT NULL,
    target_duration_min INTEGER NOT NULL DEFAULT 45,
    target_exercises INTEGER NOT NULL DEFAULT 5,
    completed_exercises INTEGER NOT NULL DEFAULT 0,
    intensity_level VARCHAR(30) NOT NULL DEFAULT 'MEDIUM',
    status VARCHAR(20) NOT NULL DEFAULT 'PLANNED',
    adherence_percent INTEGER NOT NULL DEFAULT 0,
    notes VARCHAR(300),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
