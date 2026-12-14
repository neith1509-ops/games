# Sri Lanka prototype map

The prototype builds locally at runtime from the original game-meter coordinates in
`scripts/sri_lanka_route.gd`. The named stops put Colombo, six intermediate
settlements and Kandy in travel order. The centerline between Colombo and Kandy is
about 1.42 km in game space. Its bends, building positions and terrain are
authored for this slice. The proposed 1:10 scale, A1 alignment and real city
street geometry remain open.

The route builds a continuous collider beneath the asphalt strips and their
junction overlaps. Each stop batches the visual geometry of its small building
cluster and applies a draw distance. The route's ground and collision remain
resident while the prototype is active. Leaving the route frees the prototype
scene and restores the original Meridian car and position.

The two original landmarks are a simple Lotus Tower silhouette and an elliptical
Kandy Lake representation. Their shapes and placement are approximate. The
hills are decorative and the road itself is flat. No geographic datasets,
third-party landmark models, elevation tiles or map tiles are distributed.

The production geographic importer, terrain processing, data licensing and
streaming remain pending. The [OpenStreetMap copyright page](https://www.openstreetmap.org/copyright)
documents attribution and Open Database License conditions for any future OSM
derived data.
