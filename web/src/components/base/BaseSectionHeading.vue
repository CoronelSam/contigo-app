<script setup>
defineProps({ eyebrow: String, title: String, subtitle: String, center: { type: Boolean, default: false } })
</script>
<template>
  <div :class="['max-w-3xl mb-10 md:mb-14', center ? 'mx-auto text-center' : '']">
    <p v-if="eyebrow" class="eyebrow mb-3">{{ eyebrow }}</p>
    <h2 class="display-lg text-wine">{{ title }}</h2>
    <p v-if="subtitle" class="body-lead mt-4">{{ subtitle }}</p>
  </div>
</template>
