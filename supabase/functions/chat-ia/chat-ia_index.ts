// @ts-nocheck
// supabase/functions/chat-ia/index.ts
// Edge Function: VetBot — Asistente IA personalizado
// Modelo: Claude claude-sonnet-4-20250514 (o gemini-1.5-flash como alternativa)
//
// Variables de entorno requeridas en Supabase Dashboard:
//   ANTHROPIC_API_KEY  → tu clave de Anthropic

import { serve } from "https://deno.land/std@0.177.0/http/server.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

serve(async (req: Request) => {
  // Manejar preflight CORS
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const { system, mensaje, historial } = await req.json();

    if (!mensaje) {
      return new Response(
        JSON.stringify({ error: "El campo 'mensaje' es requerido" }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    const apiKey = Deno.env.get("ANTHROPIC_API_KEY");
    if (!apiKey) {
      throw new Error("ANTHROPIC_API_KEY no configurada");
    }

    // Construir historial de mensajes para Claude
    const messages: { role: string; content: string }[] = [];

    if (historial && Array.isArray(historial)) {
      for (const item of historial) {
        messages.push({
          role: item.role === "model" ? "assistant" : "user",
          content: item.parts?.[0]?.text ?? "",
        });
      }
    }

    // Agregar el mensaje actual del usuario
    messages.push({ role: "user", content: mensaje });

    // Llamar a la API de Anthropic (Claude)
    const anthropicRes = await fetch("https://api.anthropic.com/v1/messages", {
      method: "POST",
      headers: {
        "x-api-key": apiKey,
        "anthropic-version": "2023-06-01",
        "content-type": "application/json",
      },
      body: JSON.stringify({
        model: "claude-3-haiku-20240307", // Modelo estable para chat
        max_tokens: 600,
        system: system || "Eres VetBot, un asistente veterinario virtual amigable. Responde siempre en español.",
        messages,
      }),
    });

    if (!anthropicRes.ok) {
      const err = await anthropicRes.text();
      throw new Error(`Anthropic API error: ${anthropicRes.status} - ${err}`);
    }

    const data = await anthropicRes.json();
    const respuesta = data.content?.[0]?.text ?? "No pude generar una respuesta.";

    return new Response(
      JSON.stringify({ respuesta }),
      {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
        status: 200,
      }
    );
  } catch (error: any) {
    console.error("Error en chat-ia:", error);
    return new Response(
      JSON.stringify({ error: error?.message ?? "Error interno del servidor" }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      }
    );
  }
});
