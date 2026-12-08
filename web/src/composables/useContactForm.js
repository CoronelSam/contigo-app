import { reactive, ref, computed } from 'vue'

const SUBJECTS = ['Consulta general', 'Colaboración', 'Instituciones']
export function useContactForm() {
  const fields = reactive({ name: '', email: '', subject: '', message: '', consent: false })
  const errors = reactive({ name: '', email: '', subject: '', message: '', consent: '' })
  const submitted = ref(false)
  const status = ref('idle')
  const contactEmail = (import.meta.env.VITE_CONTACT_EMAIL || '').trim()
  const emailConfigured = computed(() => /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(contactEmail))
  function validate() {
    errors.name = fields.name.trim().length >= 2 ? '' : 'Escribe tu nombre (mínimo 2 caracteres).'
    errors.email = /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(fields.email.trim()) ? '' : 'Escribe un correo electrónico válido.'
    errors.subject = SUBJECTS.includes(fields.subject) ? '' : 'Selecciona un tipo de consulta.'
    errors.message = fields.message.trim().length >= 15 && fields.message.trim().length <= 1500 ? '' : 'Escribe un mensaje de 15 a 1500 caracteres.'
    errors.consent = fields.consent ? '' : 'Necesitamos tu confirmación para abrir el mensaje en tu correo.'
    return !Object.values(errors).some(Boolean)
  }
  function submit() {
    submitted.value = true
    if (!validate()) { status.value = 'invalid'; return false }
    if (!emailConfigured.value) { status.value = 'unavailable'; return false }
    const subject = encodeURIComponent(`[CONTIGO] ${fields.subject}`)
    const body = encodeURIComponent(`Nombre: ${fields.name.trim()}\nCorreo: ${fields.email.trim()}\nTipo de consulta: ${fields.subject}\n\n${fields.message.trim()}\n\nEnviado desde el sitio informativo CONTIGO.`)
    // mailto delegates to the visitor's email client. No submission or storage takes place in this site.
    window.location.href = `mailto:${contactEmail}?subject=${subject}&body=${body}`
    status.value = 'opened'
    return true
  }
  function change() { if (submitted.value) validate(); if (status.value !== 'idle') status.value = 'idle' }
  return { fields, errors, status, contactEmail, emailConfigured, submit, change }
}
