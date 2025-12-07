// Example Next.js API Route
// Save this as: app/api/analyze-equipment/route.ts

import { NextResponse } from 'next/server';

export async function POST(request: Request) {
  try {
    const { imageData } = await request.json();
    
    // Remove data URL prefix if present
    const base64Data = imageData.includes(',') 
      ? imageData.split(',')[1] 
      : imageData;

    const response = await fetch('https://api.anthropic.com/v1/messages', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': process.env.ANTHROPIC_API_KEY!, // Stored securely in .env.local
        'anthropic-version': '2023-06-01'
      },
      body: JSON.stringify({
        model: 'claude-sonnet-4-20250514',
        max_tokens: 1000,
        messages: [
          {
            role: 'user',
            content: [
              {
                type: 'image',
                source: {
                  type: 'base64',
                  media_type: 'image/jpeg',
                  data: base64Data
                }
              },
              {
                type: 'text',
                text: `You are a fitness expert analyzing gym equipment. Look at this image and:

1. Identify the exercise equipment shown (be specific, e.g., "Barbell Bench Press", "Leg Press Machine")
2. Suggest typical rep ranges for this exercise
3. Provide a brief form tip

Respond ONLY with valid JSON in this exact format (no markdown, no backticks):
{
  "exercise": "Exercise Name",
  "suggestedReps": "8-12",
  "formTip": "Keep your back flat against the bench"
}`
              }
            ]
          }
        ]
      })
    });

    if (!response.ok) {
      throw new Error(`Claude API error: ${response.statusText}`);
    }

    const data = await response.json();
    
    if (data.content && data.content[0] && data.content[0].text) {
      const responseText = data.content[0].text.trim();
      // Clean any markdown formatting
      const cleanJson = responseText
        .replace(/```json\n?/g, '')
        .replace(/```\n?/g, '')
        .trim();
      
      const analysis = JSON.parse(cleanJson);
      
      return NextResponse.json({
        success: true,
        analysis
      });
    }

    throw new Error('Unexpected API response format');
    
  } catch (error) {
    console.error('Error analyzing equipment:', error);
    return NextResponse.json(
      { 
        success: false, 
        error: error instanceof Error ? error.message : 'Unknown error' 
      },
      { status: 500 }
    );
  }
}

/* 
SETUP INSTRUCTIONS:

1. Create a Next.js app:
   npx create-next-app@latest workout-tracker

2. Create this file at: app/api/analyze-equipment/route.ts

3. Add to .env.local:
   ANTHROPIC_API_KEY=your_api_key_here

4. Update the frontend to call this endpoint:

   const analyzeEquipment = async (imageData) => {
     const response = await fetch('/api/analyze-equipment', {
       method: 'POST',
       headers: { 'Content-Type': 'application/json' },
       body: JSON.stringify({ imageData })
     });
     
     const result = await response.json();
     if (result.success) {
       setRecognizedExercise(result.analysis.exercise);
       // ... handle other data
     }
   };

5. Deploy to Vercel:
   - Push to GitHub
   - Import to Vercel
   - Add ANTHROPIC_API_KEY to environment variables
   - Deploy!

ALTERNATIVE: SUPABASE EDGE FUNCTION

If you prefer Supabase:

// Save as: supabase/functions/analyze-equipment/index.ts

import { serve } from 'https://deno.land/std@0.168.0/http/server.ts'

serve(async (req) => {
  const { imageData } = await req.json()
  
  const response = await fetch('https://api.anthropic.com/v1/messages', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'x-api-key': Deno.env.get('ANTHROPIC_API_KEY')!,
      'anthropic-version': '2023-06-01'
    },
    body: JSON.stringify({
      // ... same as above
    })
  })
  
  const data = await response.json()
  return new Response(JSON.stringify(data), {
    headers: { 'Content-Type': 'application/json' }
  })
})

Then deploy: supabase functions deploy analyze-equipment
*/
