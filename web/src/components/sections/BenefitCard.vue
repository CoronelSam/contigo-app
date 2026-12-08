<script setup>
defineProps({ icon: [Object, Function], title: String, description: String })
</script>
<template><article class="card-surface group h-full px-6 py-7 transition duration-200 hover:-translate-y-1 hover:shadow-lift"><div class="mb-6 grid h-14 w-14 place-items-center rounded-2xl bg-cream text-wine group-hover:bg-rose/15"><component :is="icon" :size="28" :stroke-width="1.7" aria-hidden="true"/></div><h3 class="font-display text-lg font-semibold text-wine leading-snug">{{ title }}</h3><p class="mt-3 text-sm leading-relaxed text-muted">{{ description }}</p></article></template>
