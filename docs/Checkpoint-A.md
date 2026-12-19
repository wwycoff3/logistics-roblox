# LOGISTICS Checkpoint A

Decisions for the [prototype baseline](LOGISTICS_Prototype_MVP_v0.1.md), December 18, 2026.

- Generate a single solo region on Play. Keep the model persistent for instance streaming so a distant overview can still show every site. Company data lasts only for the current player session.
- Use the existing spawn pad at the depot. Narrow it at runtime to keep the character clear of the parked cart. All scenery uses anchored primitives and a fixed random seed.
- Rivercross needs grain. Kingston needs timber and iron ore. The planned grain shortcut has a gold primary alignment and a white alternative. Both are informational.
- The initial era label is Ox Cart. The server holds the fleet and balance and sends display values through player attributes. There are no economy requests in A.
- Use M or the view button to switch cameras. In overview, use WASD and the wheel, then click a site or route marker. Initial testing targets desktop.

## Review backlog

- Check label overlap on small screens and add touch pan and zoom before mobile QA.
- Review the island edge and river banks. The water is a solid placeholder surface.
- Revisit streaming and geometry count before expanding the region. Verify pacing again once vehicles can travel.
