<script setup>
import { steps } from '@/data/content.js'
defineProps({ detailed: Boolean })
</script>
<template>
  <ol class="grid gap-5 lg:grid-cols-4" aria-label="Etapas del proceso">
    <li v-for="(step, index) in steps" :key="step.title" class="relative rounded-card border border-border bg-white p-6 shadow-soft lg:after:absolute lg:after:top-11 lg:after:-right-5 lg:after:h-px lg:after:w-5 lg:after:bg-rose/60 last:after:hidden">
      <div class="mb-6 flex items-center gap-3"><span class="grid h-10 w-10 shrink-0 place-items-center rounded-full bg-wine font-display font-semibold text-white">{{ index+1 }}</span><span class="grid h-12 w-12 place-items-center rounded-full bg-cream text-wine"><component :is="step.icon" :size="23" aria-hidden="true"/></span></div>
      <h3 class="font-display font-semibold text-lg text-wine leading-snug">{{ step.title }}</h3><p class="mt-3 leading-relaxed text-sm text-muted">{{ step.description }}</p><p v-if="detailed" class="mt-4 text-xs font-semibold text-rose">Etapa {{ index+1 }} de 4</p>
    </li>
  </ol>
</template>
