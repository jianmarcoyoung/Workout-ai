-- Supabase Database Schema for AI Workout Tracker
-- Run these commands in your Supabase SQL Editor

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Users table (optional if using Supabase Auth)
-- Supabase Auth already creates an auth.users table
-- We'll just reference it

-- Body Weight Tracking
CREATE TABLE body_weights (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  weight DECIMAL(5, 1) NOT NULL, -- e.g., 185.5 lbs
  measured_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  
  -- Ensure user can't log duplicate weights at exact same time
  UNIQUE(user_id, measured_at)
);

-- Exercises Reference Table
CREATE TABLE exercises (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(100) UNIQUE NOT NULL,
  muscle_group VARCHAR(50), -- e.g., "Chest", "Legs", "Back"
  equipment_type VARCHAR(50), -- e.g., "Barbell", "Dumbbell", "Machine"
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Workouts Table
CREATE TABLE workouts (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  exercise_id UUID REFERENCES exercises(id),
  exercise_name VARCHAR(100) NOT NULL, -- Denormalized for easy querying
  sets INTEGER NOT NULL CHECK (sets > 0),
  reps INTEGER NOT NULL CHECK (reps > 0),
  weight DECIMAL(6, 1) NOT NULL CHECK (weight >= 0), -- in lbs
  notes TEXT,
  equipment_image_url TEXT, -- URL to stored image in Supabase Storage
  performed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  
  -- Indexes for common queries
  INDEX idx_workouts_user_id (user_id),
  INDEX idx_workouts_exercise (exercise_name),
  INDEX idx_workouts_performed_at (performed_at DESC)
);

-- Personal Records (PRs) - Materialized view for performance
CREATE MATERIALIZED VIEW personal_records AS
SELECT 
  user_id,
  exercise_name,
  MAX(weight) as max_weight,
  MAX(sets * reps * weight) as max_volume,
  COUNT(*) as total_sessions,
  MAX(performed_at) as last_performed
FROM workouts
GROUP BY user_id, exercise_name;

-- Refresh the materialized view (run this periodically or via trigger)
-- REFRESH MATERIALIZED VIEW personal_records;

-- Workout Sessions (for tracking full workouts)
CREATE TABLE workout_sessions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  session_name VARCHAR(100), -- e.g., "Push Day", "Leg Day"
  started_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  ended_at TIMESTAMP WITH TIME ZONE,
  duration_minutes INTEGER,
  notes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Link workouts to sessions
ALTER TABLE workouts ADD COLUMN session_id UUID REFERENCES workout_sessions(id);

-- Row Level Security (RLS) Policies
-- Enable RLS on all tables
ALTER TABLE body_weights ENABLE ROW LEVEL SECURITY;
ALTER TABLE workouts ENABLE ROW LEVEL SECURITY;
ALTER TABLE workout_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE exercises ENABLE ROW LEVEL SECURITY;

-- Body Weights Policies
CREATE POLICY "Users can view their own body weights"
  ON body_weights FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own body weights"
  ON body_weights FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own body weights"
  ON body_weights FOR UPDATE
  USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own body weights"
  ON body_weights FOR DELETE
  USING (auth.uid() = user_id);

-- Workouts Policies
CREATE POLICY "Users can view their own workouts"
  ON workouts FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert their own workouts"
  ON workouts FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own workouts"
  ON workouts FOR UPDATE
  USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own workouts"
  ON workouts FOR DELETE
  USING (auth.uid() = user_id);

-- Workout Sessions Policies
CREATE POLICY "Users can manage their own sessions"
  ON workout_sessions FOR ALL
  USING (auth.uid() = user_id);

-- Exercises are public (read-only for users)
CREATE POLICY "Anyone can view exercises"
  ON exercises FOR SELECT
  USING (true);

-- Functions for common queries

-- Get user's workout streak
CREATE OR REPLACE FUNCTION get_workout_streak(p_user_id UUID)
RETURNS INTEGER AS $$
DECLARE
  streak INTEGER := 0;
  current_date DATE := CURRENT_DATE;
BEGIN
  -- Count consecutive days with workouts
  WHILE EXISTS (
    SELECT 1 FROM workouts 
    WHERE user_id = p_user_id 
    AND DATE(performed_at) = current_date
  ) LOOP
    streak := streak + 1;
    current_date := current_date - INTERVAL '1 day';
  END LOOP;
  
  RETURN streak;
END;
$$ LANGUAGE plpgsql;

-- Get progress for specific exercise
CREATE OR REPLACE FUNCTION get_exercise_progress(
  p_user_id UUID,
  p_exercise_name VARCHAR,
  p_limit INTEGER DEFAULT 10
)
RETURNS TABLE (
  performed_at TIMESTAMP WITH TIME ZONE,
  sets INTEGER,
  reps INTEGER,
  weight DECIMAL,
  volume DECIMAL
) AS $$
BEGIN
  RETURN QUERY
  SELECT 
    w.performed_at,
    w.sets,
    w.reps,
    w.weight,
    (w.sets * w.reps * w.weight) as volume
  FROM workouts w
  WHERE w.user_id = p_user_id
    AND w.exercise_name = p_exercise_name
  ORDER BY w.performed_at DESC
  LIMIT p_limit;
END;
$$ LANGUAGE plpgsql;

-- Storage bucket for equipment images
-- Run this in Supabase Storage UI or via SQL:
-- INSERT INTO storage.buckets (id, name, public) 
-- VALUES ('equipment-photos', 'equipment-photos', true);

-- Storage policy for equipment photos
CREATE POLICY "Users can upload their equipment photos"
  ON storage.objects FOR INSERT
  WITH CHECK (
    bucket_id = 'equipment-photos' 
    AND auth.uid()::text = (storage.foldername(name))[1]
  );

CREATE POLICY "Users can view their equipment photos"
  ON storage.objects FOR SELECT
  USING (bucket_id = 'equipment-photos');

-- Seed some common exercises
INSERT INTO exercises (name, muscle_group, equipment_type) VALUES
  ('Barbell Bench Press', 'Chest', 'Barbell'),
  ('Barbell Squat', 'Legs', 'Barbell'),
  ('Deadlift', 'Back', 'Barbell'),
  ('Overhead Press', 'Shoulders', 'Barbell'),
  ('Bent Over Row', 'Back', 'Barbell'),
  ('Pull-ups', 'Back', 'Bodyweight'),
  ('Dumbbell Shoulder Press', 'Shoulders', 'Dumbbell'),
  ('Leg Press', 'Legs', 'Machine'),
  ('Lat Pulldown', 'Back', 'Machine'),
  ('Cable Rows', 'Back', 'Cable'),
  ('Dumbbell Bicep Curl', 'Arms', 'Dumbbell'),
  ('Tricep Pushdown', 'Arms', 'Cable'),
  ('Leg Extension', 'Legs', 'Machine'),
  ('Leg Curl', 'Legs', 'Machine'),
  ('Chest Fly', 'Chest', 'Dumbbell');

/* 
USAGE IN YOUR APP:

// Initialize Supabase client
import { createClient } from '@supabase/supabase-js'

const supabase = createClient(
  process.env.NEXT_PUBLIC_SUPABASE_URL!,
  process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!
)

// Log a workout
async function logWorkout(workout) {
  const { data, error } = await supabase
    .from('workouts')
    .insert({
      exercise_name: workout.exercise,
      sets: workout.sets,
      reps: workout.reps,
      weight: workout.weight,
      equipment_image_url: workout.imageUrl
    })
    .select()
  
  return { data, error }
}

// Get user's workouts
async function getUserWorkouts(limit = 10) {
  const { data, error } = await supabase
    .from('workouts')
    .select('*')
    .order('performed_at', { ascending: false })
    .limit(limit)
  
  return { data, error }
}

// Log body weight
async function logBodyWeight(weight) {
  const { data, error } = await supabase
    .from('body_weights')
    .insert({ weight })
    .select()
  
  return { data, error }
}

// Get exercise progress
async function getExerciseProgress(exerciseName) {
  const { data, error } = await supabase
    .rpc('get_exercise_progress', {
      p_user_id: (await supabase.auth.getUser()).data.user?.id,
      p_exercise_name: exerciseName,
      p_limit: 10
    })
  
  return { data, error }
}

// Upload equipment photo
async function uploadEquipmentPhoto(file, userId) {
  const fileName = `${userId}/${Date.now()}_${file.name}`
  
  const { data, error } = await supabase.storage
    .from('equipment-photos')
    .upload(fileName, file)
  
  if (error) return { error }
  
  const { data: { publicUrl } } = supabase.storage
    .from('equipment-photos')
    .getPublicUrl(fileName)
  
  return { data: { url: publicUrl }, error: null }
}

INDEXES FOR PERFORMANCE:
The schema already includes key indexes. Monitor your queries and add more as needed:

CREATE INDEX idx_workouts_user_exercise ON workouts(user_id, exercise_name);
CREATE INDEX idx_body_weights_user_date ON body_weights(user_id, measured_at DESC);
*/
