// @ts-nocheck
// supabase/functions/crear-sesion-pago/index.ts
// Edge Function: Crea una sesión de pago en Stripe Checkout
//
// Variables de entorno requeridas:
//   STRIPE_SECRET_KEY  → tu clave secreta de Stripe (sk_live_... o sk_test_...)
//
// Después del pago exitoso, un Webhook de Stripe (stripe-webhook function)
// debe actualizar el campo 'plan' en la tabla 'perfiles'.

import { serve } from "https://deno.land/std@0.177.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import Stripe from "https://esm.sh/stripe@14.21.0";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

// Precios de Stripe (crear en el Dashboard de Stripe y pegar los IDs aquí)
const STRIPE_PRICE_IDS: Record<string, string> = {
  pro_mensual: Deno.env.get("STRIPE_PRICE_PRO_MENSUAL") ?? "price_XXXXXXXXXXXXXXXXXX",
  pro_anual:   Deno.env.get("STRIPE_PRICE_PRO_ANUAL")   ?? "price_YYYYYYYYYYYYYYYYYY",
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    // Verificar autenticación
    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return new Response(
        JSON.stringify({ error: "No autorizado" }),
        { status: 401, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_ANON_KEY") ?? "",
      { global: { headers: { Authorization: authHeader } } }
    );

    const { data: { user }, error: authError } = await supabase.auth.getUser();
    if (authError || !user) {
      return new Response(
        JSON.stringify({ error: "Usuario no autenticado" }),
        { status: 401, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    const { plan_id, success_url, cancel_url } = await req.json();

    const priceId = STRIPE_PRICE_IDS[plan_id];
    if (!priceId) {
      return new Response(
        JSON.stringify({ error: `Plan inválido: ${plan_id}` }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    const stripe = new Stripe(Deno.env.get("STRIPE_SECRET_KEY") ?? "", {
      apiVersion: "2024-06-20",
    });

    // Crear sesión de Checkout
    const session = await stripe.checkout.sessions.create({
      mode: "subscription",
      line_items: [{ price: priceId, quantity: 1 }],
      success_url: success_url ?? "https://petmanager.app/pago/exito",
      cancel_url:  cancel_url  ?? "https://petmanager.app/pago/cancelado",
      client_reference_id: user.id, // ← Supabase user ID para el webhook
      customer_email: user.email,
      metadata: { supabase_user_id: user.id, plan_id },
      subscription_data: {
        metadata: { supabase_user_id: user.id, plan_id },
      },
    });

    return new Response(
      JSON.stringify({ checkout_url: session.url }),
      {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
        status: 200,
      }
    );

  } catch (error) {
    console.error("Error en crear-sesion-pago:", error);
    return new Response(
      JSON.stringify({ error: error.message }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      }
    );
  }
});

// ──────────────────────────────────────────────────────────────
// NOTA: También necesitas crear la función "stripe-webhook"
// que recibe los eventos de Stripe y actualiza el plan:
//
// Evento: checkout.session.completed
// → Actualiza perfiles.plan = 'pro' WHERE id = metadata.supabase_user_id
//
// Evento: customer.subscription.deleted
// → Actualiza perfiles.plan = 'free' WHERE id = metadata.supabase_user_id
// ──────────────────────────────────────────────────────────────
