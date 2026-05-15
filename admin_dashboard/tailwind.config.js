/** @type {import('tailwindcss').Config} */
module.exports = {
  content: [
    "./app/**/*.{js,ts,jsx,tsx,mdx}",
    "./components/**/*.{js,ts,jsx,tsx,mdx}",
    "./lib/**/*.{js,ts,jsx,tsx,mdx}",
  ],
  theme: {
    extend: {
      colors: {
        primary: { DEFAULT: "#2563EB", light: "#DBEAFE", dark: "#1D4ED8" },
        present: "#22C55E",
        absent: "#EF4444",
        late: "#EAB308",
        earlyOut: "#F97316",
        onLeave: "#A855F7",
      },
    },
  },
  plugins: [],
};
