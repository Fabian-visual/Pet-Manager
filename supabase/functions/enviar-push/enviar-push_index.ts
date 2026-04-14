// @ts-nocheck
// supabase/functions/enviar-push/index.ts
// Edge Function: Envía notificaciones push via Firebase Cloud Messaging

import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const supabase = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
    )

    // Obtener mascotas con próximas fechas de salud en los siguientes 2 días
    const ahora = new Date()
    const en2Dias = new Date(ahora.getTime() + 2 * 24 * 60 * 60 * 1000)

    const { data: alertas } = await supabase
      .from('historial_medico')
      .select(`
        id,
        titulo,
        tipo_registro,
        proxima_fecha,
        mascota_id,
        mis_mascotas!inner(
          id,
          nombre,
          familia_id,
          familia_miembros!inner(
            usuario_id,
            perfiles!inner(
              id,
              fcm_token
            )
          )
        )
      `)
      .gte('proxima_fecha', ahora.toISOString().split('T')[0])
      .lte('proxima_fecha', en2Dias.toISOString().split('T')[0])
      .not('proxima_fecha', 'is', null)

    if (!alertas || alertas.length === 0) {
      return new Response(JSON.stringify({ sent: 0 }), {
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      })
    }

    const fcmKey = Deno.env.get('FCM_SERVER_KEY')!
    let enviados = 0

    for (const alerta of alertas) {
      const mascota = (alerta as any).mis_mascotas
      const miembros = mascota?.familia_miembros ?? []

      for (const miembro of miembros) {
        const perfil = miembro.perfiles
        const token = perfil?.fcm_token

        if (!token) continue

        // Calcular días restantes
        const proxima = new Date(alerta.proxima_fecha)
        const dias = Math.ceil((proxima.getTime() - ahora.getTime()) / (1000 * 60 * 60 * 24))
        const urgente = dias <= 1

        const payload = {
          to: token,
          notification: {
            title: urgente
              ? `⚠️ ¡Mañana! ${mascota.nombre}`
              : `📅 ${mascota.nombre} en ${dias} días`,
            body: alerta.titulo,
            sound: 'default',
            badge: '1',
          },
          data: {
            tipo: 'alerta_salud',
            mascota_id: mascota.id,
            historial_id: alerta.id,
            click_action: 'FLUTTER_NOTIFICATION_CLICK',
          },
          priority: urgente ? 'high' : 'normal',
        }

        const fcmResponse = await fetch('https://fcm.googleapis.com/fcm/send', {
          method: 'POST',
          headers: {
            Authorization: `key=${fcmKey}`,
            'Content-Type': 'application/json',
          },
          body: JSON.stringify(payload),
        })

        if (fcmResponse.ok) enviados++
      }
    }

    return new Response(
      JSON.stringify({ sent: enviados, alertas: alertas.length }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )

  } catch (error) {
    return new Response(
      JSON.stringify({ error: (error as Error).message }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    )
  }
})
