<script setup lang="ts">
import { Link, usePage } from '@inertiajs/vue3'
import { computed } from 'vue'

const page = usePage()
const user = computed(() => page.props.current_user)
</script>

<template>
  <header class="site-header">
    <Link href="/" class="logo">Glitter<span>box</span></Link>

    <nav>
      <template v-if="user">
        <Link href="/profile/edit">Edit profile</Link>
        <a v-if="user.username" :href="`/u/${user.username}`">View profile</a>
        <Link href="/session" method="delete" as="button" class="link-button">Sign out</Link>
      </template>
      <template v-else>
        <Link href="/session/new">Sign in</Link>
        <Link href="/registration/new" class="button">Sign up</Link>
      </template>
    </nav>
  </header>

  <main class="site-main">
    <p v-if="page.flash.notice" class="flash notice">{{ page.flash.notice }}</p>
    <p v-if="page.flash.alert" class="flash alert">{{ page.flash.alert }}</p>
    <slot />
  </main>
</template>
