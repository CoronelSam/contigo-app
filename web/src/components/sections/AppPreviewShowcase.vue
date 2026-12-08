<script setup>
import { ClipboardList, Files, BellRing } from 'lucide-vue-next'
const previews = [
 { icon: ClipboardList, title: 'Mis solicitudes', subtitle: 'Organiza la información familiar', lines: ['Información del niño','Datos de responsables','Estado del expediente'] },
 { icon: Files, title: 'Documentos', subtitle: 'Consulta requisitos y avances', lines: ['Documento recibido','Revisión de información','Correcciones pendientes'] },
 { icon: BellRing, title: 'Seguimiento', subtitle: 'Conoce las etapas del proceso', lines: ['Solicitud creada','Documentación en revisión','Actualizaciones'] },
]
</script>
<template>
  <div class="grid gap-6 md:grid-cols-3">
    <article v-for="preview in previews" :key="preview.title" class="mx-auto w-full max-w-[330px]"><div class="rounded-[2.3rem] border-[8px] border-ink bg-peach shadow-lift overflow-hidden min-h-[340px]"><div class="bg-wine text-white p-5"><div class="flex items-center justify-center mb-5"><span class="w-16 h-1.5 bg-white/50 rounded-full"></span></div><component :is="preview.icon" :size="28" aria-hidden="true"/><h3 class="font-display font-semibold text-xl mt-3">{{ preview.title }}</h3><p class="text-xs text-white/80 mt-1">{{ preview.subtitle }}</p></div><ul class="space-y-3 px-4 py-6"><li v-for="(line,index) in preview.lines" :key="line" class="flex gap-3 items-center rounded-xl bg-white px-3 py-4 text-xs font-medium shadow-sm"><span class="grid h-7 w-7 place-items-center rounded-full bg-cream text-wine">{{ index+1 }}</span>{{ line }}</li></ul></div><p class="mt-4 text-center text-xs text-muted">Representación ilustrativa · No es una captura real de la app</p></article>
  </div>
</template>
