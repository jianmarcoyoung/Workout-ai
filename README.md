# 💪 AI Workout Tracker

A Cal.ai-style workout tracking app that uses AI to recognize gym equipment and log your workouts!

## 🎯 Features

- **📸 AI Equipment Recognition** - Take a photo of gym equipment and Claude Vision identifies the exercise
- **⚡ Quick Logging** - Easily log sets, reps, and weights
- **📊 Progress Tracking** - View your workout history and progress over time
- **⚖️ Body Weight Tracking** - Monitor your body weight alongside workouts
- **💡 AI Form Tips** - Get personalized suggestions for rep ranges and form

## 📦 What I Built For You

I created **TWO versions** of the app:

### 1. **workout-tracker.html** (Demo Version)
- ✅ Works immediately - just open in browser
- ✅ Full UI and functionality
- ⚠️ Uses simulated AI (random exercise recognition)
- Perfect for testing the UI/UX

### 2. **workout-tracker-claude-vision.html** (Production Version)
- ✅ Real Claude Vision API integration
- ✅ Actual AI equipment recognition
- ✅ AI-generated form tips
- ⚠️ Requires API integration (see setup below)

## 🚀 How to Use

### Quick Start (Demo Version)
1. Open `workout-tracker.html` in any modern browser
2. Click "Log Workout" → "Start Camera"
3. Grant camera permissions
4. Capture a photo (it will randomly assign an exercise)
5. Fill in sets, reps, weight
6. Save!

### Production Setup (Claude Vision Version)

The production version is ready to integrate with Claude's API. Here's what you need:

**Option A: Deploy to Vercel/Netlify with Backend**
You'll need to create a simple backend API endpoint that:
1. Receives the image from the frontend
2. Calls Claude API with your API key
3. Returns the analysis to the frontend

**Option B: Local Testing with CORS Proxy**
For testing locally, you can use a CORS proxy, but **never expose your API key in frontend code in production**.

**Tech Stack Used:**
- React 18 (via CDN)
- Tailwind CSS
- HTML5 Camera API
- Claude Vision API (Sonnet 4)
- LocalStorage for data persistence

## 📱 How It Works

### The Flow:
```
1. User opens camera 📸
   ↓
2. Captures gym equipment photo
   ↓
3. Image sent to Claude Vision API 🤖
   ↓
4. Claude identifies exercise + suggests reps/form tips
   ↓
5. User confirms/edits and logs sets/reps/weight
   ↓
6. Workout saved to localStorage 💾
   ↓
7. Progress visible in History tab 📊
```

### AI Integration (Production Version)

The app calls Claude's Vision API like this:

```javascript
const response = await fetch("https://api.anthropic.com/v1/messages", {
  method: "POST",
  headers: {
    "Content-Type": "application/json",
  },
  body: JSON.stringify({
    model: "claude-sonnet-4-20250514",
    max_tokens: 1000,
    messages: [{
      role: "user",
      content: [
        {
          type: "image",
          source: {
            type: "base64",
            media_type: "image/jpeg",
            data: base64ImageData
          }
        },
        {
          type: "text",
          text: "Analyze this gym equipment and identify the exercise..."
        }
      ]
    }]
  })
});
```

## 🎨 Features Explained

### Home Screen
- Quick body weight logging
- Recent workout feed
- Stats summary (total workouts, this week, exercises)

### Camera View
- Live camera feed
- One-tap capture
- Automatic AI analysis

### Log View
- AI-identified exercise (editable)
- AI suggestions for reps and form
- Quick input for sets/reps/weight
- Photo preview

### History View
- Body weight timeline
- Exercise-specific progress
- Personal bests
- Complete workout history

## 💾 Data Storage

Currently uses **localStorage** for demo purposes. For production:

**Recommended: Supabase**
```javascript
// Example Supabase integration
import { createClient } from '@supabase/supabase-js'

const supabase = createClient(SUPABASE_URL, SUPABASE_KEY)

// Save workout
await supabase
  .from('workouts')
  .insert({
    user_id: userId,
    exercise: 'Bench Press',
    sets: 3,
    reps: 10,
    weight: 185
  })
```

## 🔐 Security Notes

⚠️ **IMPORTANT:** The production version shows how to call the Claude API, but in a real deployment:

1. **NEVER put your API key in frontend code**
2. Create a backend endpoint (Next.js API route, Express server, etc.)
3. Frontend → Your Backend → Claude API
4. Your backend stores the API key securely

## 🚀 Next Steps to Make This Production-Ready

1. **Set up a backend:**
   - Create Next.js API route: `/api/analyze-equipment`
   - Store Anthropic API key in environment variables
   - Handle image uploads and API calls server-side

2. **Add a real database:**
   - Supabase (recommended - free tier is generous)
   - Firebase
   - Or any PostgreSQL database

3. **User authentication:**
   - Supabase Auth
   - Clerk
   - Firebase Auth

4. **Deploy:**
   - Vercel (easiest for Next.js)
   - Netlify
   - Any static host + serverless functions

## 🎓 What You Learned

This prototype demonstrates:
- ✅ Camera API usage in web apps
- ✅ Base64 image encoding
- ✅ Claude Vision API integration
- ✅ React state management
- ✅ LocalStorage for persistence
- ✅ Responsive mobile-first design
- ✅ Modern UI with Tailwind CSS

## 📸 Try It Now!

1. Open `workout-tracker.html` in your browser
2. Start logging workouts!
3. When ready for production, use `workout-tracker-claude-vision.html` with proper backend

---

**Built with:** React, Tailwind CSS, Claude Vision API  
**Created by:** Claude (Anthropic)  
**License:** MIT - Use freely!

Need help deploying or adding features? Just ask! 💪
