# Complete merged project, v4

Built on the previous complete merged project. All original Dart source file paths and the uploaded Android/Web Firebase setup are retained. v4 adds a reference-style customer layout, a local photograph for every one of the 40 built-in catalogue identities, per-account saved products, direct Offers navigation and pinned campaign actions.

Admin-uploaded images and image URLs continue to take precedence over bundled photos. Bundled-image lookup matches brand, English name and unit, so existing Firestore records can display the pictures without reseeding or changing data. Unknown custom products still use their uploaded image or the category fallback.

Refunds remain accessible through More and the dashboard. The underlying scanner, authentication, cart, checkout, order, tracking, refund and points workflows remain present.

Machine-local SDK paths, build output and dependency caches are omitted. This archive is source code plus local assets, not a live database export.
