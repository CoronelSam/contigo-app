<script setup>
import familyPhoto from '@/assets/images/familia-conceptual.png'
defineProps({ eyebrow: String, title: String, description: String, image: { type: Boolean, default: false } })
</script>
<template>
  <section class="relative overflow-hidden bg-cream/70 py-14 sm:py-20 lg:py-24"><div class="absolute -right-20 -bottom-48 h-80 w-80 rounded-full bg-rose/15 pointer-events-none"/><div :class="['container relative max-w-[1240px] grid gap-10 items-center', image ? 'lg:grid-cols-2' : 'max-w-[930px] text-center']"><div><p v-if="eyebrow" class="eyebrow mb-4">{{ eyebrow }}</p><h1 id="page-heading" tabindex="-1" class="display-xl text-wine">{{ title }}</h1><p v-if="description" class="body-lead mt-5 max-w-2xl" :class="!image ? 'mx-auto' : ''">{{ description }}</p></div><div v-if="image"><img :src="familyPhoto" alt="Imagen conceptual de acompañamiento familiar" class="w-full aspect-[5/3] rounded-[2rem] object-cover object-center shadow-soft" /></div></div></section>
</template>
