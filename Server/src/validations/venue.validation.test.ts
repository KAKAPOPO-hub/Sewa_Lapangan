import assert from "node:assert/strict";
import test from "node:test";
import { createVenueSchema, updateVenueSchema } from "./venue.validation";

test("venue input no longer requires a venue-level price", () => {
  const result = createVenueSchema.safeParse({
    name: "Venue Central",
    category: "futsal",
    address: "Jl. Merdeka",
  });

  assert.equal(result.success, true);
  if (result.success) {
    assert.equal("pricePerHour" in result.data, false);
  }
});

test("venue updates do not accept venue-level price as a field", () => {
  const result = updateVenueSchema.safeParse({ pricePerHour: 120000 });
  assert.equal(result.success, false);
});
