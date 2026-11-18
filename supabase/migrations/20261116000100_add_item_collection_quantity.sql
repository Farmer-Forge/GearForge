-- v0.2.0: how many of an item one link stands for, such as 24 in one bin.
-- Existing links get 1. Use-up tracking (counting down) is later work.

alter table forge.item_collection
  add column quantity int not null default 1 check (quantity > 0);
comment on column forge.item_collection.quantity is
  'How many of the item this link stands for; at least 1.';

-- Column grants, like the table's other user columns. Editors on a share
-- still can't change it: the write policy requires household membership.
grant insert (quantity) on forge.item_collection to authenticated;
grant update (quantity) on forge.item_collection to authenticated;
