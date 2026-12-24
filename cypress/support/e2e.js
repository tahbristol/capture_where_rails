import "./commands"

let position

beforeEach(() => {
  // Each test is a new visitor, so rate limits start from zero.
  const visitor = `visitor-${Cypress._.random(1e12)}`
  cy.wrap(visitor, { log: false }).as("visitor")
  cy.intercept({ url: `${Cypress.config("baseUrl")}/**`, middleware: true }, (request) => {
    request.headers["x-test-visitor"] = visitor
  })
  cy.intercept("https://tile.openstreetmap.org/**", { fixture: "tile.png" })

  position = null
  cy.on("window:before:load", (win) => {
    win.navigator.geolocation.getCurrentPosition = (success, failure) => {
      if (position) success({ coords: position })
      else failure({ code: 1, PERMISSION_DENIED: 1 })
    }
  })
})

// Puts the visitor somewhere. Until then, they refuse to share their location.
Cypress.Commands.add("standAt", (latitude, longitude) => {
  position = { latitude, longitude }
})
