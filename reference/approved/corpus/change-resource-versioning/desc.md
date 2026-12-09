Right now the versioning approach and the number of revisions to restore are picked when you create a resource and you can't change them later.

`Database.changeVersioning(String resourceName, VersioningType versioning, int revisionsToRestore)` will rewrite all revisions of the resource so they are stored the way they would have been had the resource always used the given versioning approach and number of revisions to restore. A `revisionsToRestore` less than 1 throws an `IllegalArgumentException`. Calling it while the resource is open in a session throws an `IllegalStateException` and changes nothing.

Every revision should read the same as before, down to its node keys, hashes, commit timestamp, author and message and what its indexes, diffs and histories return. The resource configuration reports the new versioning approach and number of revisions to restore, and every revision committed afterwards uses them.

The rewrite takes up the space the new choice implies: with many revisions stored, a resource changed from Full to Incremental or Sliding-Snapshot Versioning takes up less disk space than it did before, and one changed from Incremental or Sliding-Snapshot to Full Versioning takes up more.

This applies to Json and Xml resources stored with FILE_CHANNEL or MEMORY_MAPPED that use all types of versioning. For a resource with any indexes besides path, CAS and name, the call throws an exception and changes nothing.
