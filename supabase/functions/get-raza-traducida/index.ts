// @ts-nocheck
// supabase/functions/get-raza-traducida/index.ts
// Edge Function: Obtiene y traduce datos de razas de The Dog/Cat API
// Implementa caché en razas_cache para no repetir llamadas de traducción
//
// Variables de entorno requeridas:
//   DOG_API_KEY    → The Dog API key
//   CAT_API_KEY    → The Cat API key
//
// Traducción: MyMemory API (gratuita, sin API key)

import { serve } from "https://deno.land/std@0.177.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const { razaId, especie } = await req.json();

    if (!razaId || !especie) {
      return new Response(
        JSON.stringify({ error: "razaId y especie son requeridos" }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    // Crear cliente Supabase con service_role para escribir en razas_cache
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? ""
    );

    // 1. Verificar caché existente
    const { data: cached } = await supabase
      .from("razas_cache")
      .select("*")
      .eq("id", razaId)
      .eq("especie", especie)
      .maybeSingle();

    if (cached?.traducido_en) {
      return new Response(JSON.stringify(cached), {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // 2. Obtener datos crudos de la API
    const apiKey = especie === "perro"
      ? Deno.env.get("DOG_API_KEY")
      : Deno.env.get("CAT_API_KEY");

    const baseUrl = especie === "perro"
      ? "https://api.thedogapi.com/v1"
      : "https://api.thecatapi.com/v1";

    const razaRes = await fetch(`${baseUrl}/breeds/${razaId}`, {
      headers: { "x-api-key": apiKey ?? "" },
    });

    if (!razaRes.ok) {
      throw new Error(`API externa error: ${razaRes.status}`);
    }

    const razaData = await razaRes.json();

    // 3. Obtener imagen si existe
    let imagenUrl: string | null = null;
    if (razaData.reference_image_id) {
      const imgRes = await fetch(`${baseUrl}/images/${razaData.reference_image_id}`, {
        headers: { "x-api-key": apiKey ?? "" },
      });
      if (imgRes.ok) {
        const imgData = await imgRes.json();
        imagenUrl = imgData.url ?? null;
      }
    } else if (razaData.image?.url) {
      imagenUrl = razaData.image.url;
    }

    // 4. Traducir con MyMemory API (gratuita, sin API key)
    async function traducirMyMemory(texto: string): Promise<string> {
      if (!texto.trim()) return texto;
      const url = `https://api.mymemory.translated.net/get?q=${encodeURIComponent(texto)}&langpair=en|es`;
      const res = await fetch(url);
      if (!res.ok) throw new Error(`MyMemory error: ${res.status}`);
      const data = await res.json();
      return data?.responseData?.translatedText ?? texto;
    }

    let temperamentoEs = razaData.temperament ?? "";
    let descripcionEs = razaData.history ?? razaData.description ?? "";
    let origenEs = razaData.origin ?? "";

    try {
      const [t, d, o] = await Promise.all([
        traducirMyMemory(temperamentoEs),
        traducirMyMemory(descripcionEs),
        traducirMyMemory(origenEs),
      ]);
      temperamentoEs = t;
      descripcionEs = d;
      origenEs = o;
    } catch (_e) {
      console.warn("MyMemory translation failed, using English fallback");
    }

    // 5. Extraer peso en kg (las APIs lo dan en libras/kg según el campo)
    let pesoMinKg: number | null = null;
    let pesoMaxKg: number | null = null;
    if (razaData.weight?.metric) {
      const [min, max] = razaData.weight.metric.split(" - ").map(Number);
      pesoMinKg = min || null;
      pesoMaxKg = max || null;
    }

    // 6. Guardar en caché
    const cacheRecord = {
      id: razaId,
      especie,
      nombre_en: razaData.name,
      nombre_es: razaData.name, // Las razas no suelen traducirse
      descripcion_es: descripcionEs || null,
      temperamento_es: temperamentoEs || null,
      origen_es: origenEs || null,
      imagen_url: imagenUrl,
      peso_min_kg: pesoMinKg,
      peso_max_kg: pesoMaxKg,
      data_original: razaData,
      traducido_en: new Date().toISOString(),
    };

    await supabase
      .from("razas_cache")
      .upsert(cacheRecord, { onConflict: "id,especie" });

    return new Response(JSON.stringify(cacheRecord), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });

  } catch (error) {
    console.error("Error en get-raza-traducida:", error);
    return new Response(
      JSON.stringify({ error: error.message }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      }
    );
  }
});
