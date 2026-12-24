import { EMPIRE_STATE, KATZS_DELI } from "../support/commands"

describe("Map", () => {
  beforeEach(() => {
    cy.signUp()
    cy.visit("/locations")
  })

  it("shows a pin for each location, with its postcard", () => {
    cy.saveLocation(EMPIRE_STATE, "Meet Sam")
    cy.contains(".postcard", "350 5th Avenue")
    cy.saveLocation(KATZS_DELI, "Best pastrami")
    cy.contains(".postcard", "205 East Houston Street")

    cy.contains("a", "Map").click()
    cy.location("pathname").should("eq", "/locations/map")
    cy.get(".map-mark").should("have.length", 2)
    cy.get(".map-mark[aria-label='205 East Houston Street']").click()
    cy.get(".leaflet-popup").should("contain", "205 East Houston Street").and("contain", "Best pastrami")

    cy.get("[aria-label='Back to your locations']").click()
    cy.contains("h1", "Your locations")
    cy.go("back")
    cy.get(".map-mark").should("have.length", 2)
  })

  it("invites you to save a location when there are none", () => {
    cy.contains("a", "Map").click()
    cy.contains("Save a location and it will show up here.")
    cy.get("#map").should("not.exist")
  })
})
