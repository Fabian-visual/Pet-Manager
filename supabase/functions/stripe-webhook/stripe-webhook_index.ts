// @ts-nocheck
// supabase/functions/stripe-webhook/index.ts
// Webhook de Stripe: actualiza el plan del usuario en Supabase cuando paga

import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"
import Stripe from "https://esm.sh/stripe@14?target=deno"

serve(async (req: Request) => {
  const stripe = new Stripe(Deno.env.get('STRIPE_SECRET_KEY')!, {
    apiVersion: '2023-10-16'
  })

  // Verificar la firma del webhook
  const signature = req.headers.get('stripe-signature')!
  const body = await req.text()

  let event: Stripe.Event
  try {
    event = stripe.webhooks.constructEvent(
      body,
      signature,
      Deno.env.get('STRIPE_WEBHOOK_SECRET')!
    )
  } catch (err) {
    return new Response(`Webhook error: ${err.message}`, { status: 400 })
  }

  const supabase = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!  // Service role para bypass RLS
  )

  switch (event.type) {
    // ── Pago completado → activar Pro ──────────────────────
    case 'checkout.session.completed': {
      const session = event.data.object as Stripe.Checkout.Session
      const userId = session.metadata?.supabase_user_id

      if (userId) {
        await supabase
          .from('perfiles')
          .update({ plan: 'pro' })
          .eq('id', userId)

        console.log(`✅ Usuario ${userId} actualizado a Pro`)
      }
      break
    }

    // ── Suscripción renovada → mantener Pro ───────────────
    case 'invoice.payment_succeeded': {
      const invoice = event.data.object as Stripe.Invoice
      const subId = invoice.subscription as string

      if (subId) {
        const subscription = await stripe.subscriptions.retrieve(subId)
        const userId = subscription.metadata?.supabase_user_id

        if (userId) {
          await supabase
            .from('perfiles')
            .update({ plan: 'pro' })
            .eq('id', userId)
        }
      }
      break
    }

    // ── Suscripción cancelada → degradar a Free ───────────
    case 'customer.subscription.deleted': {
      const subscription = event.data.object as Stripe.Subscription
      const userId = subscription.metadata?.supabase_user_id

      if (userId) {
        await supabase
          .from('perfiles')
          .update({ plan: 'free' })
          .eq('id', userId)

        console.log(`⬇️ Usuario ${userId} degradado a Free`)
      }
      break
    }

    // ── Fallo de pago → notificar ─────────────────────────
    case 'invoice.payment_failed': {
      // Aquí podrías enviar un push notification de recordatorio de pago
      console.log('💳 Fallo de pago detectado')
      break
    }

    default:
      console.log(`Evento no manejado: ${event.type}`)
  }

  return new Response(JSON.stringify({ received: true }), {
    headers: { 'Content-Type': 'application/json' }
  })
})
