-- Anyone can add a place to any post, and it shows as a dot on the Map. Until now only listings, site visits and
-- rentals could have one. A price still needs one of those kinds. As before, a place is kept to 3 decimals (about 110 m).
alter table public.posts drop constraint posts_listing_fields;
alter table public.posts add constraint posts_price_needs_kind check (listing_kind is not null or price_paise is null);
