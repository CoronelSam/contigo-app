<script setup>
import { AlertCircle, CheckCircle2, Info } from 'lucide-vue-next'
defineProps({ status: String })
</script>
<template>
  <div v-if="status === 'invalid'" role="alert" class="flex items-start gap-2 rounded-xl bg-red-50 border border-red-200 p-4 text-red-900 text-sm"><AlertCircle :size="19" class="shrink-0"/>Revisa los campos señalados antes de continuar.</div>
  <div v-else-if="status === 'unavailable'" role="alert" class="flex items-start gap-2 rounded-xl bg-cream p-4 text-wine text-sm"><Info :size="19" class="shrink-0"/>El canal de contacto todavía no está configurado. No se envió ninguna información.</div>
  <div v-else-if="status === 'opened'" role="status" class="flex items-start gap-2 rounded-xl bg-emerald-50 p-4 text-emerald-900 text-sm"><CheckCircle2 :size="19" class="shrink-0"/>Se preparó el mensaje en tu aplicación de correo. Comprueba allí el destinatario y envíalo; CONTIGO no lo ha enviado automáticamente.</div>
</template>
