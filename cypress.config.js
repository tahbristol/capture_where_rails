const { defineConfig } = require("cypress")
const { startFakeNominatim } = require("./cypress/support/fake_nominatim")

// Run with bin/cypress, which starts the app with matching settings.
module.exports = defineConfig({
  e2e: {
    baseUrl: "http://localhost:5100",
    viewportWidth: 390,
    viewportHeight: 844,
    // Keep the app's Content Security Policy, so tests fail if it blocks something. Cypress
    // drops these parts of it unless they are listed.
    experimentalCspAllowList: [ "default-src", "script-src", "form-action" ],
    setupNodeEvents() {
      startFakeNominatim(5101)
    }
  }
})
