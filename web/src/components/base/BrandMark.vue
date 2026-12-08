<script setup>
defineProps({ light: { type: Boolean, default: false } })
</script>
<template>
  <RouterLink to="/" class="inline-flex items-center gap-2 group" aria-label="CONTIGO — ir al inicio">
    <svg class="h-10 w-10 shrink-0" viewBox="0 0 64 64" fill="none" aria-hidden="true">
      <path d="M32 53C24 47 11 37 11 26c0-9 10-15 18-7l3 3 3-3c8-8 18-2 18 7 0 11-13 21-21 27Z" :stroke="light ? '#FFFFFF' : '#762D43'" stroke-width="4.2" stroke-linecap="round" stroke-linejoin="round"/>
      <path d="M22 34c4 3 7 5 10 8 3-3 6-5 10-8" :stroke="light ? '#F5EEE5' : '#B7808F'" stroke-width="3.6" stroke-linecap="round"/>
      <circle cx="32" cy="11" r="4.8" fill="#C7A56B"/>
    </svg>
    <span class="font-display font-bold tracking-[-.04em] text-2xl" :class="light ? 'text-white' : 'text-wine'">CONTIGO</span>
  </RouterLink>
</template>
