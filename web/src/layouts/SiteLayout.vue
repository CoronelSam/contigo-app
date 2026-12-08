<script setup>
import { RouterView } from 'vue-router'
import SiteHeader from '@/components/navigation/SiteHeader.vue'
import SiteFooter from '@/components/navigation/SiteFooter.vue'
</script>
<template>
  <a href="#main-content" class="sr-only focus:not-sr-only focus:fixed focus:top-2 focus:left-2 focus:z-[80] focus:rounded-lg focus:bg-wine focus:p-4 focus:text-white">Saltar al contenido principal</a>
  <SiteHeader />
  <main id="main-content" class="min-h-[55vh]"><RouterView /></main>
  <SiteFooter />
</template>
