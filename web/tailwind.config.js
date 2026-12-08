/** @type {import('tailwindcss').Config} */
export default {
  content: ['./index.html', './src/**/*.{vue,js,ts}'],
  theme: {
    container: { center: true, padding: { DEFAULT: '1.25rem', sm: '2rem', lg: '3rem', xl: '3.5rem' } },
    extend: {
      colors: {
        wine: { DEFAULT: '#762D43', dark: '#5E2136', light: '#984D62' },
        rose: '#B7808F', cream: '#F5EEE5', gold: '#C7A56B',
        ink: '#321E29', muted: '#66535A', border: '#E9DBDA', peach: '#FFF9F5',
      },
      fontFamily: { display: ['Poppins', 'system-ui', 'sans-serif'], body: ['Inter', 'system-ui', 'sans-serif'] },
      boxShadow: { soft: '0 18px 55px rgba(118,45,67,.09)', lift: '0 22px 60px rgba(118,45,67,.15)' },
      borderRadius: { card: '1.5rem' },
    },
  },
  plugins: [],
}
