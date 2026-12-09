Since a resource retains all of its previous revisions it can only become larger over time if frequently updated. Allowing users to delete these old revisions and reclaim their space on disk.

`Database.dropRevisionsBefore(String resourceName, int revision)` will drop all revisions of the specified resource prior to the `revision`, revision 0 included, and return the Database it was called on. A `revision` less than 1 or greater than the last revision will throw an `IllegalArgumentException`, and one less than or equal to the oldest available revision will have no effect. Calling this while the resource is open in a session will throw an `IllegalStateException` and have no effect.

Nothing that only the deleted revisions held will remain. So dropping all but one of many will result in your resource taking up at least 3 times less disk space than it used to. With many revisions stored, Incremental and Sliding-Snapshot Versioning will still let your resource take up less disk space than Full Versioning would.

The remaining revisions will stay exactly the same and you can keep working with your resource just like before. All information will be accessible, including the changes made in the oldest one even if they were never stored, and your node keys and hashes will not change. Serializing all of its revisions writes the remaining ones as it would for a resource that only ever had those.

Once a revision is dropped you can not access it. Trying to open it either by revision or passing in any Instant before the oldest revision, `Instant.MIN` included, will throw an `IllegalArgumentException`. The oldest revision becomes the first one: all histories for the resource and its items start there, and the resource counts as created when it was committed.

This applies to Json and Xml resources stored with FILE_CHANNEL or MEMORY_MAPPED that use all types of versioning. It does not apply to resources with any indexes besides path, CAS and name, or to resources with temporal aggregates.
