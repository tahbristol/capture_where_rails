import { EMPIRE_STATE, KATZS_DELI, LOOKUP_OUTAGE, OPEN_SEA } from "../support/commands"

describe("Locations", () => {
  beforeEach(() => {
    cy.signUp()
    cy.visit("/locations")
  })

  it("saves and deletes locations", () => {
    cy.contains("Nothing here yet.").should("be.visible")

    cy.saveLocation(EMPIRE_STATE, "Meet Sam by the 34th St doors")
    cy.contains("#save-status", "Location saved.")
    cy.contains("Nothing here yet.").should("not.be.visible")
    cy.get("#note").should("have.value", "")
    cy.get(".postcard").should("have.length", 1).within(() => {
      cy.contains(".street", "350 5th Avenue")
      cy.contains(".area", "New York, New York 10118, United States")
      cy.contains("Meet Sam by the 34th St doors")
      cy.get(".stamp img").should("have.attr", "src").and("match", /^https:\/\/tile\.openstreetmap\.org\//)
    })

    cy.saveLocation(KATZS_DELI)
    cy.get(".postcard").should("have.length", 2)
    cy.reload()
    cy.get(".postcard").should("have.length", 2)

    cy.get("[aria-label='Delete 350 5th Avenue']").click()
    cy.get(".postcard").should("have.length", 1).and("contain", "205 East Houston Street")
  })

  it("explains when location access is blocked, and works once it is allowed", () => {
    cy.contains("button", "Save location").click()
    cy.contains("#save-status", "Please allow location access for this site, then try again.")

    cy.saveLocation(EMPIRE_STATE)
    cy.contains("#save-status", "Location saved.")
  })

  it("keeps the note when saving fails", () => {
    cy.saveLocation(OPEN_SEA, "Keep this")
    cy.contains("#save-status", "No address was found for your location.")

    cy.saveLocation(LOOKUP_OUTAGE)
    cy.contains("#save-status", "Address lookup is unavailable right now.")

    cy.on("uncaught:exception", (error) => !error.message.includes("Failed to fetch")) // Turbo reports it too
    let offline = true
    cy.intercept("POST", "/locations", (request) => { if (offline) request.destroy() })
    cy.saveLocation(EMPIRE_STATE)
    cy.contains("#save-status", "We couldn't reach the server.")

    cy.get("#note").should("have.value", "Keep this")
    cy.get(".postcard").should("not.exist")
    cy.then(() => { offline = false })
    cy.contains("button", "Save location").click()
    cy.contains(".postcard", "Keep this")
  })

  it("shows notes as plain text", () => {
    const note = "<img src=x onerror=alert(1)>"
    cy.on("window:alert", () => { throw new Error("The note ran as code") })
    cy.saveLocation(EMPIRE_STATE, note)
    cy.contains(".postcard", note)
    cy.reload()
    cy.contains(".postcard", note)
  })

  it("keeps locations private to each account", () => {
    cy.saveLocation(EMPIRE_STATE)
    cy.get(".postcard").should("have.length", 1)

    cy.clearCookies()
    cy.signUp()
    cy.visit("/locations")
    cy.contains("Nothing here yet.").should("be.visible")
  })
})
