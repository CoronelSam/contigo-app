<script setup>
import { ArrowUpRight, ShieldCheck } from 'lucide-vue-next'
import { useContactForm } from '@/composables/useContactForm.js'
import FormStatus from '@/components/feedback/FormStatus.vue'
const { fields, errors, status, emailConfigured, submit, change } = useContactForm()
</script>
<template>
  <form class="card-surface p-6 sm:p-8 lg:p-10" novalidate @submit.prevent="submit">
    <h2 class="font-display text-2xl font-bold text-wine">Envíanos un mensaje</h2>
    <p class="mt-2 mb-6 text-sm text-muted leading-relaxed">Cuéntanos qué te interesa conocer del proyecto. Por favor, no incluyas información de menores, diagnósticos ni documentos clínicos.</p>
    <div class="grid gap-5 sm:grid-cols-2">
      <div><label class="mb-2 block font-medium text-sm" for="contact-name">Nombre completo <span aria-hidden="true">*</span></label><input id="contact-name" v-model="fields.name" class="field" :class="errors.name && 'field-error'" autocomplete="name" maxlength="120" :aria-invalid="Boolean(errors.name)" aria-describedby="contact-name-error" @input="change"/><p v-if="errors.name" id="contact-name-error" class="mt-1 text-xs text-red-800">{{ errors.name }}</p></div>
      <div><label class="mb-2 block font-medium text-sm" for="contact-email">Correo electrónico <span aria-hidden="true">*</span></label><input id="contact-email" v-model="fields.email" class="field" :class="errors.email && 'field-error'" type="email" autocomplete="email" maxlength="254" :aria-invalid="Boolean(errors.email)" aria-describedby="contact-email-error" @input="change"/><p v-if="errors.email" id="contact-email-error" class="mt-1 text-xs text-red-800">{{ errors.email }}</p></div>
      <div class="sm:col-span-2"><label class="mb-2 block font-medium text-sm" for="contact-subject">Tipo de consulta <span aria-hidden="true">*</span></label><select id="contact-subject" v-model="fields.subject" class="field" :class="errors.subject && 'field-error'" :aria-invalid="Boolean(errors.subject)" aria-describedby="contact-subject-error" @change="change"><option value="">Selecciona una opción</option><option>Consulta general</option><option>Colaboración</option><option>Instituciones</option></select><p v-if="errors.subject" id="contact-subject-error" class="mt-1 text-xs text-red-800">{{ errors.subject }}</p></div>
      <div class="sm:col-span-2"><label class="mb-2 block font-medium text-sm" for="contact-message">Mensaje <span aria-hidden="true">*</span></label><textarea id="contact-message" v-model="fields.message" class="field min-h-[150px] resize-y" :class="errors.message && 'field-error'" maxlength="1500" rows="5" :aria-invalid="Boolean(errors.message)" aria-describedby="contact-message-error contact-message-limit" @input="change"/><p id="contact-message-limit" class="text-xs text-muted mt-1">{{ fields.message.length }}/1500 caracteres</p><p v-if="errors.message" id="contact-message-error" class="mt-1 text-xs text-red-800">{{ errors.message }}</p></div>
      <div class="sm:col-span-2"><label class="flex items-start gap-3 text-sm text-muted leading-relaxed"><input v-model="fields.consent" type="checkbox" class="mt-1 h-4 w-4 accent-wine" :aria-invalid="Boolean(errors.consent)" @change="change"/><span>Entiendo que esta web es informativa y que el mensaje se abrirá en mi aplicación de correo, sin enviarse desde este sitio.</span></label><p v-if="errors.consent" class="mt-1 text-xs text-red-800">{{ errors.consent }}</p></div>
    </div>
    <p v-if="!emailConfigured" class="my-5 rounded-xl bg-cream px-4 py-3 text-sm text-wine" role="note">El equipo aún no ha publicado un correo institucional verificado; el envío estará disponible cuando se configure.</p>
    <div class="mt-6"><button type="submit" :disabled="!emailConfigured" class="inline-flex min-h-[48px] w-full sm:w-auto items-center justify-center gap-2 rounded-2xl bg-wine px-7 py-3 font-semibold text-white transition hover:bg-wine-dark disabled:opacity-50 disabled:cursor-not-allowed">Preparar correo <ArrowUpRight :size="19"/></button><p class="mt-3 text-xs text-muted flex items-center gap-2"><ShieldCheck :size="16"/>No almacenamos tu mensaje en esta web.</p></div>
    <div class="mt-5"><FormStatus :status="status"/></div>
  </form>
</template>
