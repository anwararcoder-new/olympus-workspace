cat <<'EOSCRIPT' | bash
#!/bin/bash

# Clone repository and checkout commit
git clone https://github.com/basexdb/basex basex-kh7e4v997jcrtam5zzazf6m04s8ka12z --recurse-submodules
cd basex-kh7e4v997jcrtam5zzazf6m04s8ka12z
git checkout 15d4e61884affecc68d60de0f88e4f627c9cb99d

# Create challenge branch
git checkout -b shipd-challenge/kh7e4v997jcrtam5zzazf6m04s8ka12z-v6.0

# Write problem description (reference only)
cat > problem.md << '__SHIPD_PROBLEM_CONTENT__'
Any main-memory database should contain the same data as its equivalent disk-based database given the same initial data and settings, and any series of commands and queries run against this data should produce identical results. This includes the result of a document and a resource sharing a path, and any errors (and their messages) arising during operations. At present, main-memory databases will not take full-text indexes, binary and value resources, or an OPTIMIZE ALL command.

All methods of creating and dropping a full-text index that a disk-based database allows also work here, and all legal full-text expressions and functions return identical results regardless of the index and query options, and after updates (with or without UPDINDEX) and a subsequent OPTIMIZE. INFO DB, db:info and db:property report a thesaurus index exactly when they would for the disk-based database.

All legal commands and db: functions work equally well with binary and value resources, returning the same results.

An OPTIMIZE ALL on a main-memory database leaves it in the same state as OPTIMIZE ALL leaves the equivalent disk-based database, including the node ids and the element and attribute names it returns. No files should be written to disk while the main-memory database exists, not even temporary ones, other than as a result of exporting it to its target. Operations relating to the database itself rather than its data (for example listing, renaming, copying, backing up or dropping the database, loading it from disk, auto-saving it to disk on close, and document URIs) are not part of this task.
__SHIPD_PROBLEM_CONTENT__

# Create and apply test patch
cat > test.patch << '__SHIPD_PATCH_CONTENT__'
diff --git a/basex-core/src/test/java/org/basex/core/CommandTest.java b/basex-core/src/test/java/org/basex/core/CommandTest.java
index 5a2bd96405263f75796f9a82e2809fb30cdef382..f90a973090c2ac4e5f3264c067de2dec0fd0ad84 100644
--- a/basex-core/src/test/java/org/basex/core/CommandTest.java
+++ b/basex-core/src/test/java/org/basex/core/CommandTest.java
@@ -77,18 +77,6 @@ public class CommandTest extends SandboxTest {
     ok(new Add("test.xml", "<x>te est</x>"));
   }
 
-  /** Command test. */
-  @Test public final void addBinaryMainMem() {
-    ok(new Set(MainOptions.MAINMEM, true));
-    ok(new Set(MainOptions.PARSER, MainOptions.MainParser.RAW));
-    ok(new CreateDB(NAME));
-    final IOException ex = assertThrows(IOException.class,
-        () -> session.execute(new Add(FN, FILE)));
-    assertEquals(Text.NO_MAINMEM, ex.getMessage());
-    ok(new Set(MainOptions.PARSER, MainOptions.MainParser.XML));
-    ok(new Set(MainOptions.MAINMEM, false));
-  }
-
   /** Create Backup Test.
    * Using glob Syntax. */
   @Test public final void alterBackup() {
diff --git a/basex-core/src/test/java/org/basex/core/MainMemDatabaseef072fTest.java b/basex-core/src/test/java/org/basex/core/MainMemDatabaseef072fTest.java
new file mode 100644
index 0000000000000000000000000000000000000000..2b15cac30a96281d0cba780d6603cba19ccfc763
--- /dev/null
+++ b/basex-core/src/test/java/org/basex/core/MainMemDatabaseef072fTest.java
@@ -0,0 +1,1763 @@
+package org.basex.core;
+
+import static java.nio.file.StandardWatchEventKinds.*;
+import static org.basex.util.Token.*;
+import static org.junit.jupiter.api.Assertions.*;
+
+import java.io.*;
+import java.nio.file.*;
+import java.util.*;
+import java.util.List;
+import java.util.concurrent.*;
+import java.util.stream.*;
+
+import org.basex.*;
+import org.basex.core.cmd.*;
+import org.basex.core.cmd.Set;
+import org.basex.core.parse.Commands.*;
+import org.basex.data.*;
+import org.basex.io.*;
+import org.basex.query.*;
+import org.basex.util.*;
+import org.basex.util.options.*;
+import org.junit.jupiter.api.*;
+import org.junit.jupiter.api.Test;
+
+/**
+ * Main-memory databases: full-text index, binary and value resources.
+ * Each scenario is run on a disk database and on a main-memory database with the same input,
+ * options, commands and queries, and the results must be the same. While the main-memory
+ * database is in use, no file may be created under the database path or in the temporary
+ * directory.
+ *
+ * @author BaseX Team, BSD License
+ */
+public final class MainMemDatabaseef072fTest extends SandboxTest {
+  /** Documents of the full-text scenarios. */
+  private static final String DOCS = "<docs>" +
+    "<doc>The Quick brown foxes JUMPED over the lazy dogs</doc>" +
+    "<doc>Dogs are running, a fox runs and a dog ran</doc>" +
+    "<doc>Café crème and résumé, CAFE and cafe</doc>" +
+    "<doc>Die schnellen Füchse sprangen über die müden Hunde</doc>" +
+    "<doc>Häuser und Hausboote, HAUS und haus</doc>" +
+    "<doc><p>mixed <b>con</b>tent and <i>emphasis</i> here</p></doc>" +
+    "</docs>";
+  /** Search terms. */
+  private static final String[] TERMS = {
+    "dogs", "Dogs", "dog", "fox", "foxes", "run", "running", "café", "cafe", "CAFÉ",
+    "hund", "hunde", "füchse", "fuchse", "haus", "häuser", "und", "the", "content",
+    "emphasis"
+  };
+  /** Words of generated documents. */
+  private static final String[] WORDS = {
+    "alpha", "beta", "gamma", "delta", "epsilon", "zeta", "theta", "kappa", "lambda", "dogs",
+    "fox", "Foxes", "café", "Haus"
+  };
+  /** Thesaurus. */
+  private static final String THESAURUS =
+    "<thesaurus xmlns='http://www.w3.org/2007/xqftts/thesaurus'>" +
+    "<entry><term>car</term><synonym><term>automobile</term>" +
+    "<relationship>UF</relationship></synonym></entry>" +
+    "<entry><term>café</term><synonym><term>coffee</term>" +
+    "<relationship>UF</relationship></synonym></entry></thesaurus>";
+  /** Options that are reset before each run. */
+  private static final Option<?>[] OPTIONS = {
+    MainOptions.FTINDEX, MainOptions.UPDINDEX, MainOptions.AUTOOPTIMIZE, MainOptions.LANGUAGE,
+    MainOptions.STEMMING, MainOptions.CASESENS, MainOptions.DIACRITICS, MainOptions.STOPWORDS,
+    MainOptions.FTINCLUDE, MainOptions.FTMIXED, MainOptions.PARSER, MainOptions.ADDRAW,
+    MainOptions.REPLACE, MainOptions.MAINMEM, MainOptions.AUTOFLUSH
+  };
+  /** Index options that OPTIMIZE ALL adopts from the database, and the thesaurus index option. */
+  private static final Option<?>[] INDEX_OPTIONS = {
+    MainOptions.TEXTINDEX, MainOptions.ATTRINDEX, MainOptions.TOKENINDEX, MainOptions.THESINDEX,
+    MainOptions.TEXTINCLUDE, MainOptions.ATTRINCLUDE, MainOptions.TOKENINCLUDE, MainOptions.MAXLEN,
+    MainOptions.MAXCATS
+  };
+
+  /** Directory with input files. */
+  private static IOFile input;
+  /** Target directory of exports. */
+  private static IOFile export;
+
+  /** Creates the input files. */
+  @BeforeAll public static void inputs() {
+    input = new IOFile(sandbox(), "input-ef072f");
+    export = new IOFile(sandbox(), "export-ef072f");
+    write(new IOFile(input, "a.bin"), "\u0001\u0002\u0003 binary");
+    write(new IOFile(input, "b.txt"), "plain text");
+    write(new IOFile(input, "dir/c.txt"), "text in a directory");
+    write(new IOFile(input, "dir/doc.xml"), "<doc>raw input with dogs</doc>");
+    write(new IOFile(input, "dir/sub/d.bin"), "nested");
+    write(new IOFile(input, "stopwords.txt"), "the\nund\na\nand\ndie\n");
+    final byte[] large = new byte[300000];
+    new Random(3).nextBytes(large);
+    try {
+      new IOFile(input, "large.bin").write(large);
+    } catch(final IOException ex) {
+      throw new UncheckedIOException(ex);
+    }
+  }
+
+  /**
+   * Releases the test database if it is still pinned (a failed OPTIMIZE ALL closes the database
+   * without unpinning it), closes and drops it, and resets the options, including the index
+   * options that OPTIMIZE ALL adopts from the database.
+   */
+  @AfterEach public void cleanUp() {
+    for(Data data; (data = context.datas.pin(NAME)) != null;) {
+      while(context.datas.pinned(data)) context.datas.unpin(data);
+    }
+    execute(new Close());
+    reset();
+    resetIndexOptions();
+    execute(new DropDB(NAME));
+  }
+
+  /** Builds, reports, uses and drops the full-text index in all supported ways. */
+  @Test public void fullTextIndexLifecycle() {
+    final List<String> disk = compare(r -> {
+      r.cmd(new Set(MainOptions.FTINDEX, true));
+      r.cmd(new CreateDB(NAME, DOCS));
+      r.index();
+      r.query(search("dogs"));
+      r.cmd(new DropIndex(CmdIndex.FULLTEXT));
+      r.index();
+      r.query(search("dogs"));
+      r.cmd(new CreateIndex(CmdIndex.FULLTEXT));
+      r.index();
+      r.query(tokens());
+      r.query("db:optimize('" + NAME + "', false(), { 'ftindex': false() })");
+      r.index();
+      r.query("db:optimize('" + NAME + "', false(), { 'ftindex': true() })");
+      r.index();
+      r.query(search("fox"));
+      r.cmd(new Set(MainOptions.FTINDEX, false));
+      r.cmd(new Optimize());
+      r.index();
+      r.cmd(new Set(MainOptions.FTINDEX, true));
+      r.cmd(new Optimize());
+      r.index();
+      r.query(tokens());
+      r.cmd(new DropIndex(CmdIndex.FULLTEXT));
+      r.cmd(new DropIndex(CmdIndex.FULLTEXT));
+      r.index();
+    });
+    assertTrue(disk.contains("db:info ftindex -> true"), disk::toString);
+    assertTrue(disk.contains("db:info ftindex -> false"), disk::toString);
+    for(final boolean updindex : new boolean[] { false, true }) {
+      compare(r -> {
+        r.cmd(new Set(MainOptions.UPDINDEX, updindex));
+        r.cmd(new Set(MainOptions.FTINDEX, true));
+        r.cmd(new CreateDB(NAME));
+        r.index();
+        r.query(search("dogs"));
+        r.cmd(new Add("x.xml", DOCS));
+        r.probe();
+        r.cmd(new Delete("x.xml"));
+        r.query(tokens());
+        r.cmd(new Set(MainOptions.FTINDEX, false));
+        r.cmd(new Add("y.xml", DOCS));
+        r.cmd(new CreateIndex(CmdIndex.FULLTEXT));
+        r.index();
+        r.query("insert node <doc>late lazy dogs</doc> into db:get('" + NAME + "', 'y.xml')/docs");
+        r.probe();
+        r.query("db:optimize('" + NAME + "', false(), { 'ftindex': true(), 'stemming': true(), " +
+          "'language': 'de', 'casesens': true() })");
+        r.index();
+        r.query(search("Hunde"));
+        r.query(search("hund"));
+        r.query(tokens());
+      });
+    }
+    completed();
+  }
+
+  /**
+   * INFO DB and every database property after updates (ADD, DELETE, CREATE INDEX, an XQUF insert
+   * and db:optimize), with and without UPDINDEX. Only value indexes are used, so that every step
+   * is also available in a main-memory database without a full-text index. Then, with AUTOFLUSH
+   * off and with MAXCATS and MAXLEN of the database below the values of the updates, the
+   * properties and the facets after the updates (still those of the last flush), after FLUSH and
+   * after db:flush.
+   */
+  @Test public void propertiesAfterUpdates() {
+    for(final boolean updindex : new boolean[] { false, true }) {
+      compare(r -> {
+        r.cmd(new Set(MainOptions.UPDINDEX, updindex));
+        r.cmd(new Set(MainOptions.TOKENINDEX, true));
+        r.cmd(new CreateDB(NAME));
+        r.database();
+        r.cmd(new Add("x.xml", DOCS));
+        r.database();
+        r.cmd(new Delete("x.xml"));
+        r.database();
+        r.cmd(new Set(MainOptions.TOKENINDEX, false));
+        r.cmd(new Add("y.xml", DOCS));
+        r.cmd(new CreateIndex(CmdIndex.TOKEN));
+        r.database();
+        r.query("insert node <doc t='late lazy'>dogs</doc> into db:get('" + NAME +
+          "', 'y.xml')/docs");
+        r.database();
+        r.query("db:optimize('" + NAME + "', false(), { 'textindex': false(), " +
+          "'tokenindex': true(), 'tokeninclude': 't', 'maxlen': 40 })");
+        r.database();
+      });
+      compare(r -> {
+        r.cmd(new Set(MainOptions.UPDINDEX, updindex));
+        r.cmd(new Set(MainOptions.MAXCATS, 3));
+        r.cmd(new Set(MainOptions.MAXLEN, 6));
+        r.cmd(new CreateDB(NAME, "<root><p k='a'>alpha</p><q k='b'>gamma</q><p k='a'>beta</p>" +
+          "</root>"));
+        r.cmd(new Set(MainOptions.AUTOFLUSH, false));
+        r.database();
+        r.facets();
+        r.query("insert node <p k='c'>delta</p> into db:get('" + NAME + "')/root");
+        r.database();
+        r.facets();
+        r.cmd(new Add("x.xml", "<x><y k='abcdefghij'>epsilon</y></x>"));
+        r.database();
+        r.facets();
+        r.cmd(new Flush());
+        r.database();
+        r.facets();
+        r.query("delete node db:get('" + NAME + "')//q");
+        r.query("insert node <p k='d'>zeta</p> into db:get('" + NAME + "')/root");
+        r.database();
+        r.facets();
+        r.query("db:flush('" + NAME + "')");
+        r.database();
+        r.facets();
+      });
+    }
+    completed();
+  }
+
+  /** Full-text results for all combinations of the index options. */
+  @Test public void fullTextIndexOptions() {
+    final String stopwords = new IOFile(input, "stopwords.txt").path();
+    for(final String language : new String[] { "en", "de" }) {
+      for(final boolean stemming : new boolean[] { false, true }) {
+        for(final boolean casesens : new boolean[] { false, true }) {
+          for(final boolean diacritics : new boolean[] { false, true }) {
+            for(final String sw : new String[] { "", stopwords }) {
+              compare(r -> {
+                r.cmd(new Set(MainOptions.LANGUAGE, language));
+                r.cmd(new Set(MainOptions.STEMMING, stemming));
+                r.cmd(new Set(MainOptions.CASESENS, casesens));
+                r.cmd(new Set(MainOptions.DIACRITICS, diacritics));
+                r.cmd(new Set(MainOptions.STOPWORDS, sw));
+                r.cmd(new Set(MainOptions.FTINDEX, true));
+                r.cmd(new CreateDB(NAME, DOCS));
+                r.index();
+                r.query(tokens());
+                final String using = " using language '" + language + "' using " +
+                  (stemming ? "stemming" : "no stemming") + " using case " +
+                  (casesens ? "sensitive" : "insensitive") + " using diacritics " +
+                  (diacritics ? "sensitive" : "insensitive");
+                for(final String term : TERMS) {
+                  r.query(search(term));
+                  r.query(fullText(term, using));
+                }
+                r.query(search("fo.*", "'wildcards': true()"));
+                r.query(search("h.us.*", "'wildcards': true()"));
+                r.query(search("caf.", "'wildcards': true()"));
+                r.query(search("dgos", "'fuzzy': true()"));
+                r.query(search("hounde", "'fuzzy': true(), 'errors': 2"));
+                r.query(search("lazy dogs", "'mode': 'phrase'"));
+                r.query(search("quick dogs", "'mode': 'all words'"));
+                r.query("ft:count(ft:search('" + NAME + "', 'dogs'))");
+                r.query("db:get('" + NAME + "')//doc[text() contains text 'fo.*' using wildcards" +
+                  using + "] ! string()");
+                r.query("db:get('" + NAME + "')//doc[text() contains text 'dgos' using fuzzy" +
+                  using + "] ! string()");
+                r.query("serialize(ft:mark(db:get('" + NAME + "')//doc[text() contains text " +
+                  "'dogs'" + using + "]))");
+              });
+            }
+          }
+        }
+      }
+    }
+    completed();
+  }
+
+  /** Full-text results for included elements and mixed content. */
+  @Test public void fullTextIndexIncludes() {
+    for(final String include : new String[] { "", "p", "b,i" }) {
+      for(final boolean mixed : new boolean[] { false, true }) {
+        compare(r -> {
+          r.cmd(new Set(MainOptions.FTINCLUDE, include));
+          r.cmd(new Set(MainOptions.FTMIXED, mixed));
+          r.cmd(new Set(MainOptions.FTINDEX, true));
+          r.cmd(new CreateDB(NAME, DOCS));
+          r.index();
+          r.query(tokens());
+          for(final String term : new String[] { "content", "con", "emphasis", "mixed", "dogs" }) {
+            r.query(search(term));
+            r.query(fullText(term, ""));
+          }
+          r.query("db:get('" + NAME + "')//p[. contains text 'content'] ! name()");
+        });
+      }
+    }
+    completed();
+  }
+
+  /** Full-text results for query options, operators and functions. */
+  @Test public void fullTextQueryOptions() {
+    for(final boolean stemming : new boolean[] { false, true }) {
+      compare(r -> {
+        r.cmd(new Set(MainOptions.STEMMING, stemming));
+        r.cmd(new Set(MainOptions.FTINDEX, true));
+        r.cmd(new CreateDB(NAME, DOCS));
+        for(final String options : new String[] { "'mode': 'any'", "'mode': 'any word'",
+            "'mode': 'all'", "'ordered': true()",
+            "'distance': { 'min': 0, 'max': 2, 'unit': 'words' }",
+            "'window': { 'size': 4, 'unit': 'words' }",
+            "'scope': { 'same': true(), 'unit': 'sentence' }" }) {
+          for(final String term : new String[] { "the dogs", "dogs lazy", "lazy dogs", "the",
+              "fox dog", "quick brown foxes jumped over the lazy dogs" }) {
+            r.query(search(term, options));
+          }
+        }
+        final String docs = "db:get('" + NAME + "')//doc";
+        for(final String selection : new String[] {
+            "'dogs' ftand 'fox'", "'dogs' ftor 'café'", "'dogs' ftand ftnot 'lazy'",
+            "'dogs' not in 'lazy dogs'", "'the' at start", "'dogs' at end",
+            "'dogs are running a fox runs and a dog ran' entire content",
+            "('quick' ftand 'dogs') distance at most 6 words",
+            "('quick' ftand 'dogs') window 3 words", "('dogs' ftand 'quick') ordered",
+            "'dog' occurs at least 2 times", "('fox' ftand 'dog') same sentence",
+            "'the lazy dogs' using stop words ('the')", "'dogs' weight { 0.5 } ftor 'fox'",
+            "{ 'lazy', 'dogs' } all words", "{ 'lazy', 'brown' } any word" }) {
+          r.query("string-join(" + docs + "[text() contains text " + selection +
+            "] ! string(), '|')");
+        }
+        r.query("for $d score $s in " + docs + "[text() contains text 'dogs' ftor 'fox'] " +
+          "return string($d) || ' ' || round($s, 6)");
+        r.query("ft:search('" + NAME + "', ('dogs', 'fox')) ! (string() || ' ' || " +
+          "round(ft:score(.), 6))");
+        r.query("serialize(ft:extract(" + docs + "[text() contains text 'fox'], 'b', 1))");
+        r.query("serialize(ft:mark(" + docs + "[text() contains text 'dogs' ftor 'fox'], 'hit'))");
+        r.query("string-join(ft:tokens('" + NAME + "', 'd') ! (. || ':' || @count), ' ')");
+      });
+    }
+    // thesaurus in a database, which may have been created with other full-text options
+    for(final boolean diacritics : new boolean[] { false, true }) {
+      compare(r -> {
+        r.cmd(new Set(MainOptions.DIACRITICS, diacritics));
+        r.cmd(new CreateDB(NAME, THESAURUS));
+        r.cmd(new Set(MainOptions.DIACRITICS, false));
+        for(final String term : new String[] { "car", "cafe", "café" }) {
+          r.query("<x>automobile coffee</x>[text() contains text '" + term +
+            "' using thesaurus at '" + NAME + "'] ! string()");
+          r.query("ft:thesaurus(db:get('" + NAME + "'), '" + term + "')");
+        }
+      });
+    }
+    completed();
+  }
+
+  /** Full-text results after document and node updates, with and without UPDINDEX. */
+  @Test public void fullTextIndexUpdates() {
+    for(final boolean updindex : new boolean[] { false, true }) {
+      final List<String> disk = compare(r -> {
+        r.cmd(new Set(MainOptions.UPDINDEX, updindex));
+        r.cmd(new Set(MainOptions.FTINDEX, true));
+        r.cmd(new CreateDB(NAME, DOCS));
+        r.probe();
+        r.cmd(new Add("more.xml", "<doc>More dogs and foxes here</doc>"));
+        r.probe();
+        r.query("db:add('" + NAME + "', <doc>Additional quick dogs</doc>, 'add.xml')");
+        r.probe();
+        final String root = "db:get('" + NAME + "', '" + NAME + ".xml')/docs";
+        r.query("insert node <doc>inserted lazy fox</doc> into " + root);
+        r.probe();
+        r.query("replace value of node " + root + "/doc[1]/text() with 'replaced dogs text'");
+        r.probe();
+        r.query("delete node " + root + "/doc[contains(., 'CAFE')]");
+        r.probe();
+        r.query("rename node " + root + "/doc[2] as 'item'");
+        r.probe();
+        r.query("replace node " + root + "/doc[3] with <doc>new node with HUNDE and dogs</doc>");
+        r.probe();
+        r.query("insert node text { ' appended fox' } into " + root + "/doc[last()]/p");
+        r.probe();
+        r.query("db:put('" + NAME + "', <doc>put lazy dogs</doc>, 'more.xml')");
+        r.probe();
+        r.query("db:delete('" + NAME + "', 'add.xml')");
+        r.probe();
+        r.cmd(new Put("more.xml", "<doc>replaced again with fox</doc>"));
+        r.probe();
+        r.cmd(new Delete("more.xml"));
+        r.probe();
+        r.cmd(new Add("a/one.xml", "<doc>first dogs</doc>"));
+        r.cmd(new Add("a/two.xml", "<doc>second fox</doc>"));
+        r.cmd(new Rename("a/one.xml", "b/one.xml"));
+        r.probe();
+        r.query("db:rename('" + NAME + "', 'a', 'c')");
+        r.query("db:put('" + NAME + "', <doc>put dogs</doc>, 'c/two.xml')");
+        r.cmd(new Add("dir", path("dir")));
+        r.probe();
+        r.query("db:get('" + NAME + "') ! db:path(.)");
+        r.cmd(new Optimize());
+        r.probe();
+        r.query(tokens());
+      });
+      assertTrue(disk.stream().anyMatch(s -> s.contains("inserted lazy fox")), disk::toString);
+    }
+    completed();
+  }
+
+  /** Full-text results after generated update histories. */
+  @Test public void fullTextIndexHistories() {
+    for(int seed = 1; seed <= 4; seed++) {
+      for(final boolean updindex : new boolean[] { false, true }) {
+        final int s = seed;
+        compare(r -> {
+          final Random rnd = new Random(s);
+          final StringBuilder doc = new StringBuilder("<r>");
+          for(int w = 0; w < 120; w++) doc.append("<w>").append(words(rnd, 4)).append("</w>");
+          r.cmd(new Set(MainOptions.UPDINDEX, updindex));
+          r.cmd(new Set(MainOptions.AUTOOPTIMIZE, s % 2 == 0));
+          r.cmd(new Set(MainOptions.FTINDEX, true));
+          r.cmd(new CreateDB(NAME, doc.append("</r>").toString()));
+          final String ws = "db:get('" + NAME + "')//w";
+          for(int op = 1; op <= 40; op++) {
+            final int n = rnd.nextInt(1000);
+            final String w = "let $w := " + ws + " return $w[" + n + " mod count($w) + 1]";
+            r.query(switch(rnd.nextInt(5)) {
+              case 0 -> "insert node <w>" + words(rnd, 3) + "</w> after (" + w + ")";
+              case 1 -> "replace value of node (" + w + ") with '" + words(rnd, 5) + "'";
+              case 2 -> "delete node (" + w + ")";
+              case 3 -> "insert node text { ' " + words(rnd, 2) + "' } into (" + w + ")";
+              default -> "insert nodes (<w>" + words(rnd, 2) + "</w>, <w>" + words(rnd, 2) +
+                "</w>) before (" + w + ")";
+            });
+            if(op % 10 == 0) {
+              for(int i = 0; i < WORDS.length; i += 2) r.query(search(WORDS[i]));
+              r.query("count(" + ws + "[text() contains text 'fox' using stemming])");
+            }
+          }
+          r.cmd(new Optimize());
+          for(final String word : WORDS) r.query(search(word));
+          r.query(tokens());
+        });
+      }
+    }
+    completed();
+  }
+
+  /** Binary resources: commands and functions for storing, reading, renaming and deleting. */
+  @Test public void binaryResources() {
+    compare(r -> {
+      r.cmd(new CreateDB(NAME, "<root/>"));
+      r.cmd(new BinaryPut("bin/a.bin", path("a.bin")));
+      r.out(new BinaryGet("bin/a.bin"));
+      r.cmd(new BinaryPut("bin/", path("b.txt")));
+      r.out(new BinaryGet("bin/b.txt"));
+      r.cmd(new BinaryPut("bin/a.bin", path("b.txt")));
+      r.out(new BinaryGet("bin/a.bin"));
+      r.resources();
+      r.query("db:put-binary('" + NAME + "', xs:base64Binary('AQIDBA=='), 'x/y.bin')");
+      r.query("db:get-binary('" + NAME + "', 'x/y.bin') => string()");
+      r.query("db:put-binary('" + NAME + "', xs:hexBinary('CAFE'), 'x/y.bin')");
+      r.query("db:get-binary('" + NAME + "', 'x/y.bin') => string()");
+      r.query("db:put-binary('" + NAME + "', xs:hexBinary('0102'), 'x/z/w.bin')");
+      r.resources();
+      r.cmd(new Rename("bin/a.bin", "bin2/a2.bin"));
+      r.resources();
+      r.query("db:rename('" + NAME + "', 'x', 'renamed')");
+      r.resources();
+      r.out(new BinaryGet("renamed/z/w.bin"));
+      r.cmd(new Delete("bin/b.txt"));
+      r.resources();
+      r.query("db:put-binary('" + NAME + "', xs:hexBinary('01'), 'del/a.bin'), " +
+        "db:put-binary('" + NAME + "', xs:hexBinary('02'), 'del/sub/b.bin')");
+      r.cmd(new Delete("del"));
+      r.query("db:delete('" + NAME + "', 'renamed')");
+      r.resources();
+      r.query("for $p in ('bin2/a2.bin', 'renamed/y.bin') return db:exists('" + NAME + "', $p)");
+      r.query("let $m := db:get-binary('" + NAME + "') return " +
+        "sort(map:keys($m)) ! (. || '=' || string($m(.)))");
+    });
+    final String target = export.path();
+    compare(r -> {
+      r.cmd(new CreateDB(NAME, "<root/>"));
+      final String large = "file:read-binary('" + path("large.bin") + "')";
+      r.cmd(new BinaryPut("large.bin", path("large.bin")));
+      r.query("db:get-binary('" + NAME + "', 'large.bin') = " + large);
+      r.query("db:put-binary('" + NAME + "', db:get-binary('" + NAME + "', 'large.bin'), " +
+        "'copy.bin')");
+      r.query("db:put-binary('" + NAME + "', db:get-binary('" + NAME + "', 'large.bin'), " +
+        "'large.bin')");
+      r.query("db:get-binary('" + NAME + "', 'large.bin') = " + large);
+      r.query("db:put-binary('" + NAME + "', string-join((1 to 100000) ! string()), 'text.bin')");
+      r.cmd(new Rename("copy.bin", "moved/copy.bin"));
+      r.query("db:get-binary('" + NAME + "', 'moved/copy.bin') = " + large);
+      r.query("db:get-binary('" + NAME + "', 'text.bin') = " +
+        "bin:encode-string(string-join((1 to 100000) ! string()))");
+      r.resources();
+      r.query("db:list-details('" + NAME + "') ! string-join((string(), @size), ' ')");
+      export.delete();
+      r.cmd(new Export(target));
+      r.query("file:read-binary('" + target + "/moved/copy.bin') = " + large);
+      export.delete();
+    });
+    // paths with trailing slashes
+    compare(r -> {
+      r.cmd(new CreateDB(NAME, "<root/>"));
+      r.query("db:put-binary('" + NAME + "', xs:hexBinary('41'), 'x/bin.txt'), " +
+        "db:put-binary('" + NAME + "', xs:hexBinary('42'), 'bd/b2'), " +
+        "db:put-binary('" + NAME + "', xs:hexBinary('43'), 'bd/sub/b3')");
+      r.query("db:exists('" + NAME + "', 'x/bin.txt/'), db:type('" + NAME + "', 'x/bin.txt/'), " +
+        "string(db:get-binary('" + NAME + "', 'x/bin.txt/'))");
+      r.out(new BinaryGet("x/bin.txt/"));
+      r.cmd(new Delete("x/bin.txt/"));
+      r.resources();
+      r.query("db:rename('" + NAME + "', 'bd/', 'nd')");
+      r.resources();
+      r.cmd(new Rename("nd/", "nd"));
+      r.cmd(new Rename("nd/sub/", "sd"));
+      r.query("let $m := db:get-binary('" + NAME + "') return " +
+        "sort(map:keys($m)) ! (. || '=' || string($m(.)))");
+    });
+    completed();
+  }
+
+  /** Binary resources that are added as raw input. */
+  @Test public void rawResources() {
+    compare(r -> {
+      r.cmd(new CreateDB(NAME, "<root/>"));
+      r.cmd(new Set(MainOptions.PARSER, MainOptions.MainParser.RAW));
+      r.cmd(new Add("raw/c.txt", path("dir/c.txt")));
+      r.cmd(new Set(MainOptions.PARSER, MainOptions.MainParser.XML));
+      r.out(new BinaryGet("raw/c.txt"));
+      r.query("db:add('" + NAME + "', xs:base64Binary('AQID'), 'added.bin')");
+      r.query("db:add('" + NAME + "', 123, 'added-value')");
+      r.query("db:add('" + NAME + "', <a>added doc</a>, 'added.xml')");
+      r.query("db:add('" + NAME + "', '" + path("dir/doc.xml") + "', 'raw.xml', " +
+        "{ 'parser': 'raw' })");
+      r.query("db:get-binary('" + NAME + "', 'added.bin') => string()");
+      r.query("db:get-value('" + NAME + "', 'added-value')");
+      r.resources();
+    });
+    compare(r -> {
+      r.cmd(new Set(MainOptions.ADDRAW, true));
+      r.cmd(new CreateDB(NAME, input.path() + "/dir"));
+      r.resources();
+      r.out(new BinaryGet("c.txt"));
+      r.out(new BinaryGet("sub/d.bin"));
+      r.query("db:get('" + NAME + "') ! string()");
+    });
+    // raw files of directories that are added at the paths of existing resources or below a binary
+    compare(r -> {
+      r.cmd(new CreateDB(NAME, "<root/>"));
+      r.query("db:put-binary('" + NAME + "', xs:hexBinary('01'), 'x/c.txt'), " +
+        "db:put-binary('" + NAME + "', xs:hexBinary('02'), 'x/sub/d.bin/e'), " +
+        "db:put-binary('" + NAME + "', xs:hexBinary('03'), 'y'), " +
+        "db:add('" + NAME + "', <old/>, 'z/old.xml')");
+      for(final String target : new String[] { "x/", "x/", "y/" }) {
+        r.query("db:add('" + NAME + "', '" + path("dir") + "', '" + target + "', " +
+          "{ 'addraw': true() })");
+        r.resources();
+      }
+      r.cmd(new Set(MainOptions.ADDRAW, true));
+      r.cmd(new Add("y/", path("dir")));
+      r.cmd(new Add("y/z/", path("dir/sub")));
+      r.query("db:put('" + NAME + "', '" + path("dir") + "', 'z/', { 'addraw': true() })");
+      r.resources();
+    });
+    completed();
+  }
+
+  /** Value resources: storing, reading, replacing and deleting. */
+  @Test public void valueResources() {
+    compare(r -> {
+      r.cmd(new CreateDB(NAME, "<root/>"));
+      r.query("db:put-value('" + NAME + "', (1, 'two', 3.0e0, xs:date('2001-01-01')), 'v/seq')");
+      r.query(value("v/seq"));
+      r.query("db:put-value('" + NAME + "', { 'a': [ 1, 2 ], 'b': <x>node</x> }, 'v/map')");
+      r.query(value("v/map"));
+      r.query("db:put-value('" + NAME + "', [], 'empty-array')");
+      r.query("db:put-value('" + NAME + "', (), 'nothing')");
+      r.query(value("nothing"));
+      r.query("db:put-value('" + NAME + "', 42, 'v/seq')");
+      r.query(value("v/seq"));
+      r.query("let $m := db:get-value('" + NAME + "') return " +
+        "sort(map:keys($m)) ! (. || '=' || serialize($m(.), { 'method': 'adaptive' }))");
+      r.resources();
+      r.query("db:delete('" + NAME + "', 'v/map')");
+      r.resources();
+      r.cmd(new Delete("nothing"));
+      r.resources();
+      r.query("db:delete('" + NAME + "', 'v')");
+      r.resources();
+    });
+    completed();
+  }
+
+  /** Listings, resource details and database information. */
+  @Test public void resourceListings() {
+    compare(r -> {
+      r.cmd(new CreateDB(NAME, "<a/>"));
+      r.query("db:add('" + NAME + "', <b/>, 'dir/b.xml')");
+      r.cmd(new BinaryPut("dir/c.bin", path("a.bin")));
+      r.cmd(new BinaryPut("dir/sub/d.bin", path("dir/sub/d.bin")));
+      for(final String dir : new String[] { "", "dir", "dir/sub", "missing" }) {
+        r.out(new Dir(dir));
+      }
+      r.query("db:put-value('" + NAME + "', 'value', 'dir/v')");
+      r.query("db:put-value('" + NAME + "', 'top', 'top')");
+      r.info();
+      for(final String dir : new String[] { "", "dir", "dir/sub", "missing" }) r.listing(dir);
+      r.query("db:info('" + NAME + "')//(documents, binaries, values) ! string()");
+      for(final String dir : new String[] { "", "dir", "dir/sub", "dir/", "missing" }) {
+        r.query("db:list('" + NAME + "', '" + dir + "')");
+        r.query("sort(db:dir('" + NAME + "', '" + dir + "') ! string-join((name(), string(), " +
+          "@type, @content-type, @size[../@type != 'value']), ' '))");
+        r.query("db:list-details('" + NAME + "', '" + dir + "') ! string-join((string(), " +
+          "@type, @content-type, @size[../@type != 'value']), ' ')");
+      }
+      for(final String path : new String[] { "a.xml", NAME + ".xml", "dir/b.xml", "dir/c.bin",
+          "dir/sub/d.bin", "dir/v", "top", "dir", "missing" }) {
+        r.query("db:exists('" + NAME + "', '" + path + "')");
+        r.query("db:type('" + NAME + "', '" + path + "')");
+        r.query("db:content-type('" + NAME + "', '" + path + "')");
+      }
+      r.query("sort(map:keys(db:get-value('" + NAME + "')))");
+      r.query("sort(map:keys(db:get-binary('" + NAME + "')))");
+      // modification dates of resources that are stored, and replaced more than a second later,
+      // and of directories that are created, and whose entries are changed more than a second later
+      final long stored = System.currentTimeMillis();
+      r.query("('gone/a.bin', 'gone/b.bin', 'nest/sub/a.bin', 'from/a.bin', 'from/b.bin', " +
+        "'to/c.bin', 'empty/sub/a.bin', 'empty/b.bin', 'dsrc/sub/a.bin', 'ksrc/sub/a.bin') ! " +
+        "db:put-binary('" + NAME + "', xs:hexBinary('01'), .)");
+      // a directory is created with the resources that are stored below it
+      r.modified(stored, System.currentTimeMillis(), "nest", true);
+      final String nest = r.date("nest"), ksrc = r.date("ksrc"), sub = r.date("ksrc/sub");
+      for(int i = 1; i <= 2; i++) {
+        if(i == 2) Performance.sleep(1100);
+        final long start = System.currentTimeMillis();
+        r.query("db:put-binary('" + NAME + "', xs:hexBinary('0" + i + "'), 'dates/b.bin'), " +
+          "db:put-value('" + NAME + "', " + i + ", 'dates/v')");
+        if(i == 2) {
+          r.query("db:delete('" + NAME + "', 'gone/b.bin')");
+          r.query("db:put-binary('" + NAME + "', xs:hexBinary('02'), 'nest/sub/b.bin')");
+          r.query("db:rename('" + NAME + "', 'from/b.bin', 'to/b.bin')");
+          r.query("db:delete('" + NAME + "', 'empty/sub/a.bin')");
+          r.query("db:rename('" + NAME + "', 'dsrc', 'made')");
+          r.cmd(new Rename("ksrc", "kept/moved"));
+          r.cmd(new OptimizeAll());
+        }
+        final long end = System.currentTimeMillis();
+        r.modified(start, end, "dates", i == 1);
+        if(i == 2) {
+          // a directory is modified when an entry is created, deleted, moved in or moved out
+          final String[] changed = { "gone", "from", "to", "empty", "made", "kept" };
+          for(final String dir : changed) r.modified(start, end, dir);
+          // a directory keeps its date when only its subdirectories change, or when it is moved
+          r.kept("nest", nest);
+          r.kept("kept/moved", ksrc);
+          r.kept("kept/moved/sub", sub);
+        }
+      }
+    });
+    completed();
+  }
+
+  /** Exports of documents and binary resources. */
+  @Test public void resourceExport() {
+    final String target = export.path();
+    compare(r -> {
+      r.cmd(new CreateDB(NAME, "<a>doc</a>"));
+      r.query("db:add('" + NAME + "', <b>nested</b>, 'dir/b.xml')");
+      r.cmd(new BinaryPut("dir/c.bin", path("a.bin")));
+      r.query("db:put-binary('" + NAME + "', xs:hexBinary('0102'), 'top.bin')");
+      r.query("db:put-value('" + NAME + "', 'value', 'dir/v')");
+      export.delete();
+      r.cmd(new Export(target));
+      r.exported(target, NAME + ".xml", "dir/b.xml", "dir/c.bin", "top.bin");
+      export.delete();
+      r.query("db:export('" + NAME + "', '" + target + "')");
+      r.exported(target, NAME + ".xml", "dir/b.xml", "dir/c.bin", "top.bin");
+      export.delete();
+    });
+    completed();
+  }
+
+  /** Documents, binaries and values that are stored at the same path. */
+  @Test public void samePath() {
+    compare(r -> {
+      r.cmd(new CreateDB(NAME, "<a/>"));
+      r.query("db:add('" + NAME + "', <p/>, 'p')");
+      r.resources();
+      r.query("db:put-binary('" + NAME + "', xs:hexBinary('01'), 'p')");
+      r.resources();
+      r.query("db:put-value('" + NAME + "', 'v', 'p')");
+      r.resources();
+      r.query("db:put-binary('" + NAME + "', xs:hexBinary('02'), 'p')");
+      r.resources();
+      r.query("db:put('" + NAME + "', <p2/>, 'p')");
+      r.resources();
+      r.query("db:put-binary('" + NAME + "', xs:hexBinary('03'), 'p', { 'replace': false() })");
+      r.query("db:put-value('" + NAME + "', 'w', 'p', { 'replace': false() })");
+      r.resources();
+      r.cmd(new BinaryPut("p", path("b.txt")));
+      r.resources();
+      r.cmd(new Set(MainOptions.REPLACE, false));
+      r.cmd(new BinaryPut("p", path("a.bin")));
+      r.cmd(new Put("p", "<p3/>"));
+      r.resources();
+      r.cmd(new Set(MainOptions.REPLACE, true));
+      r.cmd(new Put("p", "<p4/>"));
+      r.resources();
+      r.query("db:put-value('" + NAME + "', 'x', 'd/x')");
+      r.query("db:put-binary('" + NAME + "', xs:hexBinary('04'), 'd/x')");
+      r.query("db:put-binary('" + NAME + "', xs:hexBinary('05'), 'f')");
+      r.query("db:rename('" + NAME + "', 'f', 'd/x')");
+      r.resources();
+      r.cmd(new Rename("d", "e"));
+      r.resources();
+      r.cmd(new Delete("e"));
+      r.resources();
+    });
+    for(final boolean updindex : new boolean[] { false, true }) {
+      compare(r -> {
+        r.cmd(new Set(MainOptions.UPDINDEX, updindex));
+        r.cmd(new Set(MainOptions.FTINDEX, true));
+        r.cmd(new CreateDB(NAME, DOCS));
+        r.cmd(new Add("p.xml", "<doc>lazy dogs in p</doc>"));
+        r.query("db:put-value('" + NAME + "', 'v', 'val')");
+        r.query("db:put-binary('" + NAME + "', xs:hexBinary('02'), 'p.xml')");
+        r.probe();
+        r.query("db:put('" + NAME + "', <doc>back again dogs</doc>, 'val')");
+        r.probe();
+        r.cmd(new Optimize());
+        r.resources();
+        r.index();
+        r.query("db:optimize('" + NAME + "', false(), { 'ftindex': false() })");
+        r.resources();
+      });
+    }
+    completed();
+  }
+
+  /** Errors raised for resources. */
+  @Test public void resourceErrors() {
+    compare(r -> {
+      r.cmd(new CreateDB(NAME, "<a/>"));
+      r.query("db:put-binary('" + NAME + "', xs:hexBinary('01'), 'b')");
+      r.query("db:put-value('" + NAME + "', 1, 'v')");
+      r.query("db:put-binary('" + NAME + "', xs:hexBinary('02'), 'dir/x')");
+      r.query("db:put-value('" + NAME + "', 2, 'vdir/x')");
+      for(final String path : new String[] { "missing", "dir", "vdir", "v", "b" }) {
+        r.query("db:get-binary('" + NAME + "', '" + path + "')");
+        r.query("db:get-value('" + NAME + "', '" + path + "')");
+        r.query("db:type('" + NAME + "', '" + path + "')");
+        r.query("db:content-type('" + NAME + "', '" + path + "')");
+        r.out(new BinaryGet(path));
+      }
+      r.query("db:add('" + NAME + "', xs:hexBinary('09'), 'b')");
+      r.query("db:add('" + NAME + "', 2, 'v')");
+      r.query("db:put-binary('" + NAME + "', xs:hexBinary('03'), 'dir')");
+      r.query("db:put-value('" + NAME + "', 3, 'vdir')");
+      r.query("db:put-binary('" + NAME + "', xs:hexBinary('04'), 'b/c')");
+      r.query("db:put-value('" + NAME + "', 4, 'v/w')");
+      r.query("db:put-binary('" + NAME + "', xs:hexBinary('05'), '')");
+      r.query("db:put-value('" + NAME + "', 5, 'x/')");
+      r.query("db:put-binary('" + NAME + "', xs:hexBinary('06'), 'p'), " +
+        "db:put-binary('" + NAME + "', xs:hexBinary('07'), 'p')");
+      r.query("db:put-value('" + NAME + "', 6, 'q'), db:put-value('" + NAME + "', 7, 'q')");
+      r.query("db:add('" + NAME + "', xs:hexBinary('08'), 's'), " +
+        "db:add('" + NAME + "', xs:hexBinary('09'), 's')");
+      r.query("db:rename('" + NAME + "', 'b', 'r1'), db:rename('" + NAME + "', 'b', 'r2')");
+      r.query("db:rename('" + NAME + "', 'dir', 'b')");
+      r.query("db:rename('" + NAME + "', 'b', 'dir')");
+      r.cmd(new BinaryPut("dir", path("a.bin")));
+      for(final String target : new String[] { "b/c", "b/c/d", "b/c/d/e" }) {
+        r.cmd(new BinaryPut(target, path("a.bin")));
+      }
+      r.cmd(new Rename("dir", "dir/sub"));
+      r.cmd(new Rename("vdir", "vdir/sub"));
+      r.resources();
+    });
+    // renaming binaries and directories to the path of an existing resource or below a binary
+    compare(r -> {
+      r.cmd(new CreateDB(NAME, "<a/>"));
+      r.cmd(new BinaryPut("x.bin", path("a.bin")));
+      r.cmd(new BinaryPut("y.bin", path("b.txt")));
+      r.query("db:put-binary('" + NAME + "', xs:hexBinary('01'), 'b'), " +
+        "db:put-binary('" + NAME + "', xs:hexBinary('02'), 'dir/x')");
+      r.cmd(new Rename("x.bin", "y.bin"));
+      r.cmd(new Rename("x.bin", "dir"));
+      r.cmd(new Rename("dir", "y.bin"));
+      r.cmd(new Rename("dir/x", "b/y"));
+      r.cmd(new Rename("dir", "b/d"));
+      r.query("db:rename('" + NAME + "', 'dir/x', 'b/z')");
+      r.query("db:rename('" + NAME + "', 'dir', 'b/e')");
+      r.resources();
+    });
+    completed();
+  }
+
+  /**
+   * A main-memory database with a larger full-text index and resources creates no files. Neither
+   * do documents that are added to it, nor index structures that are built in parts, after the
+   * MAINMEM option has been switched off.
+   */
+  @Test public void noFiles() {
+    final Random rnd = new Random(7);
+    final StringBuilder doc = new StringBuilder("<r>");
+    for(int w = 0; w < 4000; w++) doc.append("<w>").append(words(rnd, 6)).append("</w>");
+    final String xml = doc.append("</r>").toString(), replaced = words(rnd, 3);
+    compare(r -> {
+      r.cmd(new Set(MainOptions.UPDINDEX, true));
+      r.cmd(new Set(MainOptions.STOPWORDS, new IOFile(input, "stopwords.txt").path()));
+      r.cmd(new Set(MainOptions.FTINDEX, true));
+      r.cmd(new CreateDB(NAME, xml));
+      r.query(search("dogs"));
+      final String ws = "db:get('" + NAME + "')//w";
+      r.query("for $w in " + ws + "[position() mod 7 = 0] return " +
+        "replace value of node $w with 'replaced dogs " + replaced + "'");
+      r.query("delete node " + ws + "[position() mod 11 = 0]");
+      r.query("insert node (1 to 500) ! <w>new fox {.}</w> into db:get('" + NAME + "')/r");
+      r.query(search("dogs"));
+      r.query(search("fox"));
+      r.cmd(new Optimize());
+      r.query(search("dogs"));
+      r.query(tokens());
+      r.query("db:put-binary('" + NAME + "', xs:hexBinary('0102'), 'b/c.bin')");
+      r.query("db:put-value('" + NAME + "', (1 to 1000), 'v/numbers')");
+      r.cmd(new BinaryPut("b/a.bin", path("a.bin")));
+      r.query("db:rename('" + NAME + "', 'b', 'c')");
+      r.query("db:delete('" + NAME + "', 'c/c.bin')");
+      r.resources();
+    });
+    // every route that builds an instance for new documents
+    final String file = path("dir/doc.xml"), dir = path("dir");
+    final List<Scenario> routes = List.of(
+      r -> r.cmd(new Add("add.xml", "<add>added dogs</add>")),
+      r -> r.cmd(new Add("file.xml", file)),
+      r -> {
+        r.cmd(new Set(MainOptions.ADDRAW, true));
+        r.cmd(new Add("d/", dir));
+      },
+      r -> r.cmd(new Put(NAME + ".xml", "<put>put fox</put>")),
+      r -> r.cmd(new Put("put.xml", file)),
+      r -> r.query("db:add('" + NAME + "', <x>added node</x>, 'x.xml')"),
+      r -> r.query("db:add('" + NAME + "', '" + file + "', 'f.xml')"),
+      r -> r.query("db:add('" + NAME + "', '" + dir + "', 'r/', { 'addraw': true() })"),
+      r -> r.query("db:put('" + NAME + "', '" + file + "', 'p.xml')"));
+    for(final Scenario route : routes) compare(r -> mainMemOff(r, "<a><b>x</b></a>", route));
+    // index structures that are built in parts (more than 65536 full-text tokens), OPTIMIZE ALL
+    final StringBuilder large = new StringBuilder("<r>");
+    for(int w = 0; w < 12000; w++) {
+      large.append("<w a='").append(w % 50).append("'>").append(words(rnd, 6)).append("</w>");
+    }
+    final String parts = large.append("</r>").toString();
+    compare(r -> mainMemOff(r, parts, rt -> {
+      for(final CmdIndex index : new CmdIndex[] { CmdIndex.FULLTEXT, CmdIndex.TEXT,
+          CmdIndex.ATTRIBUTE, CmdIndex.TOKEN }) {
+        rt.cmd(new CreateIndex(index));
+      }
+      rt.query(tokens());
+      rt.cmd(new OptimizeAll());
+      rt.query(tokens());
+    }));
+    completed();
+  }
+
+  /**
+   * Creates the test database, switches off the MAINMEM option and runs a route with a memory
+   * limit of 0, so that instances and index structures that are moved to disk when they get large
+   * are moved at once. A main-memory database stays in main memory when the option is switched off.
+   * The option is restored before the resources are recorded: without it, the nodes of a
+   * main-memory database are not treated as database nodes.
+   * @param r results
+   * @param input input of the database
+   * @param route route
+   */
+  private static void mainMemOff(final Results r, final String input, final Scenario route) {
+    final boolean mainmem = context.options.get(MainOptions.MAINMEM);
+    r.cmd(new CreateDB(NAME, input));
+    set(MainOptions.MAINMEM, false);
+    MemoryLimit.max(0);
+    try {
+      route.run(r);
+    } finally {
+      MemoryLimit.max(MemoryLimit.MAX);
+      set(MainOptions.MAINMEM, mainmem);
+    }
+    r.resources();
+  }
+
+  /**
+   * OPTIMIZE ALL leaves a main-memory database as it leaves the disk database: node ids, element
+   * and attribute names, documents, resources, indexes, the options taken from the session and from
+   * the database, and the stop words of the database. After each rebuild, the facets and the name
+   * and path index information are compared as well. Node ids and names are also compared after
+   * the updates that precede the rebuild.
+   */
+  @Test public void optimizeAllRebuild() {
+    for(final boolean updindex : new boolean[] { true, false }) {
+      compare(r -> {
+        resetIndexOptions();
+        r.cmd(new Set(MainOptions.UPDINDEX, updindex));
+        for(final BooleanOption option : new BooleanOption[] { MainOptions.TEXTINDEX,
+            MainOptions.ATTRINDEX, MainOptions.TOKENINDEX, MainOptions.FTINDEX }) {
+          r.cmd(new Set(option, true));
+        }
+        r.cmd(new CreateDB(NAME));
+        r.cmd(new Add("a.xml", "<root xmlns:n='urn:n'><p id='a' class='x y'>alpha beta</p>" +
+          "<q lang='en'>gamma <i>delta</i></q><old name='z' n:k='1'><deep>epsilon</deep></old>" +
+          "<p id='b'>alpha zeta</p></root>"));
+        r.cmd(new Add("dir/b.xml", "<doc><item n='1'>one</item><item n='2'>two</item>" +
+          "<gone x='1'/></doc>"));
+        r.query("db:put-binary('" + NAME + "', xs:hexBinary('0102'), 'bin/a.bin'), " +
+          "db:put-value('" + NAME + "', (1, 'two'), 'v/seq')");
+        final String a = "db:get('" + NAME + "', 'a.xml')";
+        final String b = "db:get('" + NAME + "', 'dir/b.xml')";
+        r.query("delete node " + a + "//old");
+        r.query("rename node " + a + "//q as 'quote'");
+        r.query("insert node <new kind='k'>alpha theta</new> as first into " + a + "/root");
+        r.query("delete node " + b + "//gone");
+        r.query("replace value of node " + b + "//item[1] with 'uno'");
+        r.query("delete node " + b + "//item[2]/@n");
+        r.nodes();
+        r.names();
+        r.cmd(new OptimizeAll());
+        r.nodes();
+        r.names();
+        r.facets();
+        r.properties();
+        r.info();
+        r.resources();
+        r.query("db:text('" + NAME + "', 'uno') ! db:node-id(.)");
+        r.query("db:attribute('" + NAME + "', 'k') ! db:node-id(.)");
+        r.query("db:token('" + NAME + "', 'y') ! db:node-id(.)");
+        r.query(search("alpha"));
+        r.query("insert node <after n='1'>alpha</after> into " + a + "/root");
+        r.nodes();
+        r.names();
+        r.query(search("alpha"));
+        r.cmd(new OptimizeAll());
+        r.nodes();
+        r.names();
+        r.facets();
+      });
+    }
+    // options that the rebuilt database takes from the session
+    compare(r -> {
+      resetIndexOptions();
+      r.cmd(new Set(MainOptions.UPDINDEX, false));
+      r.cmd(new CreateDB(NAME, "<a><b>text</b></a>"));
+      r.properties();
+      r.cmd(new Set(MainOptions.UPDINDEX, true));
+      r.cmd(new Set(MainOptions.AUTOOPTIMIZE, true));
+      r.cmd(new OptimizeAll());
+      r.facets();
+      r.properties();
+      r.query("insert node <c>more</c> into db:get('" + NAME + "')/a");
+      r.properties();
+      r.nodes();
+    });
+    // index and full-text options of the database, which differ from those of the session
+    compare(r -> {
+      resetIndexOptions();
+      r.cmd(new Set(MainOptions.FTINDEX, true));
+      r.cmd(new Set(MainOptions.CASESENS, true));
+      r.cmd(new Set(MainOptions.STEMMING, true));
+      r.cmd(new Set(MainOptions.TEXTINCLUDE, "p"));
+      r.cmd(new Set(MainOptions.MAXLEN, 12));
+      r.cmd(new CreateDB(NAME, "<a><p>Running Dogs</p><q>Running Dogs</q><p>running dog</p></a>"));
+      r.cmd(new Set(MainOptions.FTINDEX, false));
+      r.cmd(new Set(MainOptions.CASESENS, false));
+      r.cmd(new Set(MainOptions.STEMMING, false));
+      r.cmd(new Set(MainOptions.TEXTINCLUDE, ""));
+      r.cmd(new Set(MainOptions.MAXLEN, 96));
+      r.cmd(new OptimizeAll());
+      r.facets();
+      r.query("string-join(('ftindex', 'casesens', 'stemming', 'textinclude', 'maxlen') ! " +
+        "(. || '=' || db:property('" + NAME + "', .)), ' ')");
+      r.query(search("Running"));
+      r.query(search("dogs"));
+      r.query("db:text('" + NAME + "', 'Running Dogs') ! db:node-id(.)");
+    });
+    // stop words of the database, whose file has been deleted before the rebuild
+    final IOFile stopwords = new IOFile(input, "stopwords-optimize.txt");
+    compare(r -> {
+      resetIndexOptions();
+      write(stopwords, "the\nand\n");
+      r.cmd(new Set(MainOptions.FTINDEX, true));
+      r.cmd(new Set(MainOptions.STOPWORDS, stopwords.path()));
+      r.cmd(new CreateDB(NAME, "<docs><doc>the fox and the dog</doc><doc>a cat</doc></docs>"));
+      stopwords.delete();
+      r.cmd(new Set(MainOptions.STOPWORDS, ""));
+      r.cmd(new OptimizeAll());
+      r.facets();
+      for(final String term : new String[] { "the", "and", "fox", "a" }) r.query(search(term));
+      r.query("db:property('" + NAME + "', 'stopwords')");
+    });
+    // random update histories
+    for(int seed = 1; seed <= 3; seed++) {
+      final int s = seed;
+      compare(r -> history(r, s));
+    }
+    completed();
+  }
+
+  /** OPTIMIZE ALL and db:optimize with all structures raise the errors of the disk database. */
+  @Test public void optimizeAllErrors() {
+    compare(r -> {
+      resetIndexOptions();
+      r.cmd(new OptimizeAll());
+      r.cmd(new CreateDB(NAME, "<a><b/></a>"));
+      // the database is pinned by the query
+      r.xquery("db:optimize('" + NAME + "', true())");
+      r.xquery("db:optimize('" + NAME + "', true(), { 'textindex': true() })");
+      r.cmd(new OptimizeAll());
+      r.xquery("db:optimize('" + NAME + "')");
+      r.nodes();
+      // the database is opened by another session. A separate context is used, as a failed
+      // OPTIMIZE ALL keeps the pin of the session that runs it
+      final String name = NAME + "2";
+      final Context ctx = new Context(context.soptions), other = new Context(ctx);
+      try {
+        ctx.options.set(MainOptions.MAINMEM, context.options.get(MainOptions.MAINMEM));
+        r.cmd(ctx, new CreateDB(name, "<a><b/></a>"));
+        r.cmd(other, new Open(name));
+        r.cmd(ctx, new OptimizeAll());
+        r.cmd(ctx, new Optimize());
+        r.xquery(ctx, "db:optimize('" + name + "', true())");
+        r.xquery(other, "db:optimize('" + name + "', true())");
+        r.xquery(other, "count(db:get('" + name + "')//b)");
+        r.cmd(other, new Close());
+      } finally {
+        other.close();
+        ctx.close();
+        execute(new DropDB(name));
+      }
+    });
+    completed();
+  }
+
+  /** INFO DB, db:info and db:property report a thesaurus index exactly as for the disk database. */
+  @Test public void thesaurusIndexState() {
+    compare(r -> {
+      resetIndexOptions();
+      r.cmd(new Set(MainOptions.THESINDEX, true));
+      r.cmd(new CreateDB(NAME, THESAURUS));
+      r.thesaurus();
+      r.query("insert node <entry/> into db:get('" + NAME + "')/*");
+      r.thesaurus();
+      r.cmd(new Optimize());
+      r.thesaurus();
+      r.query(optimize("{ 'thesindex': false() }"));
+      r.thesaurus();
+      r.query(optimize("{ 'thesindex': true() }"));
+      r.thesaurus();
+      r.query(optimize("{ 'casesens': true() }"));
+      r.thesaurus();
+      r.cmd(new CreateIndex(CmdIndex.TEXT));
+      r.cmd(new DropIndex(CmdIndex.TEXT));
+      r.thesaurus();
+      r.query("delete node db:get('" + NAME + "')/*/*[last()]");
+      r.thesaurus();
+      r.cmd(new CreateIndex(CmdIndex.FULLTEXT));
+      r.thesaurus();
+      r.cmd(new OptimizeAll());
+      r.thesaurus();
+      r.query(optimize("{ 'autooptimize': true() }"));
+      r.query("insert node <entry/> into db:get('" + NAME + "')/*");
+      r.thesaurus();
+      r.cmd(new OptimizeAll());
+      r.thesaurus();
+    });
+    // database created without the index
+    compare(r -> {
+      resetIndexOptions();
+      r.cmd(new CreateDB(NAME, THESAURUS));
+      r.thesaurus();
+      r.cmd(new OptimizeAll());
+      r.thesaurus();
+      r.query(optimize("{ 'thesindex': true() }"));
+      r.thesaurus();
+      r.query("delete node db:get('" + NAME + "')/*/*[last()]");
+      r.thesaurus();
+      r.cmd(new OptimizeAll());
+      r.thesaurus();
+    });
+    completed();
+  }
+
+  // HELPERS ======================================================================================
+
+  /**
+   * Resets the index options that OPTIMIZE ALL adopts from the database.
+   */
+  private static void resetIndexOptions() {
+    for(final Option<?> option : INDEX_OPTIONS) set(option, option.value());
+  }
+
+  /**
+   * Runs random updates, rebuilds the database with OPTIMIZE ALL and records its node ids and
+   * names before and after the rebuild, and its facets, properties and contents.
+   * @param r results
+   * @param seed seed of the random generator
+   */
+  private static void history(final Results r, final int seed) {
+    resetIndexOptions();
+    final Random rnd = new Random(seed);
+    r.cmd(new Set(MainOptions.UPDINDEX, seed % 2 == 0));
+    r.cmd(new Set(MainOptions.TEXTINDEX, true));
+    r.cmd(new Set(MainOptions.ATTRINDEX, true));
+    r.cmd(new Set(MainOptions.FTINDEX, true));
+    r.cmd(new CreateDB(NAME, "<r><e1 a1='dogs'>dogs run</e1><e2>fox</e2></r>"));
+    for(int round = 0; round < 2; round++) {
+      for(int u = 0; u < 25; u++) r.query(update(rnd));
+      r.nodes();
+      r.names();
+      r.cmd(new OptimizeAll());
+      r.nodes();
+      r.names();
+      r.facets();
+      r.properties();
+      r.query("serialize(db:get('" + NAME + "'))");
+      r.query(search("dogs"));
+    }
+  }
+
+  /**
+   * Returns a random update of an element, attribute or text node.
+   * @param rnd random generator
+   * @return query
+   */
+  private static String update(final Random rnd) {
+    final String root = "db:get('" + NAME + "')/r", name = "e" + (rnd.nextInt(6) + 1);
+    final String attr = "a" + (rnd.nextInt(4) + 1), text = words(rnd, 2);
+    final String[] update = switch(rnd.nextInt(6)) {
+      case 0 -> new String[] { root + "/descendant-or-self::*", "insert node <" + name + ' ' +
+        attr + "='" + text + "'>" + text + "</" + name + "> into $n" };
+      case 1 -> new String[] { root + "//*", "delete node $n" };
+      case 2 -> new String[] { root + "//*", "rename node $n as '" + name + "'" };
+      case 3 -> new String[] { root + "/descendant-or-self::*[not(@" + attr + ")]",
+        "insert node attribute " + attr + " { '" + text + "' } into $n" };
+      case 4 -> new String[] { root + "//@*", "delete node $n" };
+      default -> new String[] { root + "//text()", "replace value of node $n with '" + text + "'" };
+    };
+    return "for $n in (" + update[0] + ")[position() = " + rnd.nextInt(1000) +
+      " mod last() + 1] return " + update[1];
+  }
+
+  /**
+   * Returns a query that optimizes the database with the specified options.
+   * @param options options
+   * @return query
+   */
+  private static String optimize(final String options) {
+    return "db:optimize('" + NAME + "', false(), " + options + ")";
+  }
+
+  /**
+   * Runs a scenario on a disk database and on a main-memory database and compares the results.
+   * @param scenario scenario
+   * @return results of the disk database
+   */
+  private static List<String> compare(final Scenario scenario) {
+    final List<String> disk = run(false, scenario);
+    final List<String> mainmem;
+    try(Watch watch = new Watch()) {
+      mainmem = run(true, scenario);
+      assertEquals(List.of(), watch.created(), "Files were created for a main-memory database");
+    }
+    assertFalse(context.soptions.dbPath(NAME).exists(), "Database directory was created");
+    final int ds = disk.size(), ms = mainmem.size();
+    for(int i = 0; i < Math.min(ds, ms); i++) {
+      assertEquals(disk.get(i), mainmem.get(i), "Step " + (i + 1) + " differs");
+    }
+    assertEquals(ds, ms, "Number of steps differs");
+    return disk;
+  }
+
+  /**
+   * Runs a scenario.
+   * @param mainmem main-memory flag
+   * @param scenario scenario
+   * @return results
+   */
+  private static List<String> run(final boolean mainmem, final Scenario scenario) {
+    reset();
+    set(MainOptions.MAINMEM, mainmem);
+    final Results results = new Results();
+    try {
+      scenario.run(results);
+    } finally {
+      execute(new Close());
+      reset();
+      execute(new DropDB(NAME));
+    }
+    return results.list;
+  }
+
+  /**
+   * Records that the calling test has run to its end: if the system property
+   * {@code ef072f.completed} names a directory, a file with the name of the test is created in it.
+   * A test that is reported as successful without such a file has not run to its end, for example
+   * because an error was suppressed.
+   */
+  private static void completed() {
+    final String dir = System.getProperty("ef072f.completed");
+    if(dir == null) return;
+    final String name = StackWalker.getInstance().walk(frames -> frames.skip(1).findFirst()).
+      orElseThrow().getMethodName();
+    try {
+      Files.writeString(Paths.get(dir, name), name);
+    } catch(final IOException ex) {
+      throw new UncheckedIOException(ex);
+    }
+  }
+
+  /** Resets the options that are changed by the scenarios. */
+  private static void reset() {
+    for(final Option<?> option : OPTIONS) set(option, option.value());
+  }
+
+  /**
+   * Returns the path to an input file.
+   * @param name name of the file
+   * @return path
+   */
+  private static String path(final String name) {
+    return new IOFile(input, name).path();
+  }
+
+  /**
+   * Returns random words.
+   * @param rnd random generator
+   * @param count number of words
+   * @return words
+   */
+  private static String words(final Random rnd, final int count) {
+    return IntStream.range(0, count).mapToObj(i -> WORDS[rnd.nextInt(WORDS.length)]).
+      collect(Collectors.joining(" "));
+  }
+
+  /**
+   * Returns a query that searches the full-text index.
+   * @param term search term
+   * @return query
+   */
+  private static String search(final String term) {
+    return "string-join(ft:search('" + NAME + "', '" + term + "') ! string(), '|')";
+  }
+
+  /**
+   * Returns a query that searches the full-text index with options.
+   * @param term search term
+   * @param options options
+   * @return query
+   */
+  private static String search(final String term, final String options) {
+    return "string-join(ft:search('" + NAME + "', '" + term + "', { " + options +
+      " }) ! string(), '|')";
+  }
+
+  /**
+   * Returns a query with a full-text expression.
+   * @param term search term
+   * @param using match options
+   * @return query
+   */
+  private static String fullText(final String term, final String using) {
+    return "string-join(db:get('" + NAME + "')//*[text() contains text '" + term + "'" + using +
+      "] ! string(), '|')";
+  }
+
+  /**
+   * Returns a query that lists the tokens of the full-text index.
+   * @return query
+   */
+  private static String tokens() {
+    return "string-join(ft:tokens('" + NAME + "') ! (. || ':' || @count), ' ')";
+  }
+
+  /**
+   * Returns a query that returns a value resource.
+   * @param path path
+   * @return query
+   */
+  private static String value(final String path) {
+    return "serialize(db:get-value('" + NAME + "', '" + path + "'), { 'method': 'adaptive' })";
+  }
+
+  /** Scenario. */
+  @FunctionalInterface
+  private interface Scenario {
+    /**
+     * Runs the scenario.
+     * @param results results
+     */
+    void run(Results results);
+  }
+
+  /** Results of a scenario. */
+  private static final class Results {
+    /** Results. */
+    private final List<String> list = new ArrayList<>();
+
+    /**
+     * Runs a command and records its info or error message.
+     * @param cmd command
+     */
+    void cmd(final Command cmd) {
+      list.add(cmd + " -> " + result(cmd, false));
+    }
+
+    /**
+     * Runs a command and records its output or error message.
+     * @param cmd command
+     */
+    void out(final Command cmd) {
+      list.add(cmd + " -> " + result(cmd, true));
+    }
+
+    /**
+     * Runs a command and returns its info or output, or its error message.
+     * @param cmd command
+     * @param output return output instead of info
+     * @return result
+     */
+    private static String result(final Command cmd, final boolean output) {
+      try {
+        final String out = cmd.execute(context);
+        return output ? out : "ok: " + timeless(cmd.info());
+      } catch(final BaseXException ex) {
+        return "failed: " + timeless(ex.getMessage());
+      }
+    }
+
+    /**
+     * Removes the measured times and the path of the database directory from an info or error
+     * message.
+     * @param message message
+     * @return message without times and database directory
+     */
+    private static String timeless(final String message) {
+      return message.replace(context.soptions.dbPath(NAME).path() + '/', "").
+        replaceAll(" in \\d+(\\.\\d+)? ms", "").trim();
+    }
+
+    /**
+     * Runs a query and records its result or the code of its error.
+     * @param query query
+     */
+    void query(final String query) {
+      query(query, query);
+    }
+
+    /**
+     * Runs a query and records its result or the code of its error.
+     * @param label label of the result
+     * @param query query
+     */
+    private void query(final String label, final String query) {
+      String result;
+      try {
+        result = eval(query);
+      } catch(final QueryIOException ex) {
+        result = "error " + string(ex.getCause().qname().prefixId());
+      } catch(final QueryException ex) {
+        result = "error " + string(ex.qname().prefixId());
+      } catch(final IOException ex) {
+        result = "error " + ex.getClass().getSimpleName();
+      }
+      list.add(label + " -> " + result);
+    }
+
+    /**
+     * Records whether the database has a full-text index.
+     */
+    void index() {
+      try {
+        list.add("db:info ftindex -> " + eval("db:info('" + NAME + "')//ftindex/string()"));
+      } catch(final QueryException | IOException ex) {
+        list.add("db:info ftindex -> " + ex);
+      }
+      info();
+      final String output = output(new InfoIndex(CmdIndexInfo.FULLTEXT));
+      list.add("INFO INDEX FULLTEXT -> " +
+        (output == null ? "failed" : output.contains(Text.NOT_AVAILABLE) ? "absent" : "present"));
+    }
+
+    /**
+     * Records the resources listed by the LIST command, without the sizes of value resources.
+     * @param path path
+     */
+    void listing(final String path) {
+      final Command cmd = new org.basex.core.cmd.List(NAME, path);
+      final String output = output(cmd);
+      list.add(cmd + " -> " + (output == null ? "failed" :
+        output.replaceAll("(?m)^(\\S+ +value +\\S+ +)\\d+", "$1")));
+    }
+
+    /**
+     * Records the resource counts and index flags of the database information.
+     */
+    void info() {
+      final String output = output(new InfoDB());
+      final String props = output == null ? "failed" : Stream.of(output.split("\\R")).
+        map(String::trim).filter(l -> l.matches("(DOCUMENTS|BINARIES|VALUES|FTINDEX): .*")).
+        collect(Collectors.joining(", "));
+      list.add("INFO DB -> " + props);
+    }
+
+    /**
+     * Records the database information and every database property, except for those that depend
+     * on files or on the clock: the size and the timestamp of the database directory (SIZE,
+     * TIMESTAMP), which a main-memory database does not have, and the time of the last update
+     * (INPUTDATE).
+     */
+    void database() {
+      final String output = output(new InfoDB());
+      list.add("INFO DB -> " + (output == null ? "failed" : Stream.of(output.split("\\R")).
+        map(String::trim).filter(l -> l.matches("[A-Z]+: .*") &&
+          !l.matches("(SIZE|TIMESTAMP|INPUTDATE): .*")).collect(Collectors.joining(", "))));
+      query("let $db := '" + NAME + "' return string-join(sort(map:keys(db:property-map($db)))" +
+        "[not(. = ('size', 'timestamp', 'inputdate'))] ! (. || '=' || db:property($db, .)), ' ')");
+    }
+
+    /**
+     * Records the full-text results of the database.
+     */
+    void probe() {
+      for(final String term : new String[] { "dogs", "fox", "lazy", "replaced", "hunde", "put",
+          "more", "inserted", "additional", "appended" }) {
+        query(search(term));
+      }
+      query("count(db:get('" + NAME + "')//*[text() contains text 'dogs'])");
+      query("ft:count(ft:search('" + NAME + "', 'dogs'))");
+      query("db:get('" + NAME + "')//text()[. contains text 'fo.*' using wildcards] ! string()");
+    }
+
+    /**
+     * Records the resources of the database.
+     */
+    void resources() {
+      query("db:list-details('" + NAME + "') ! string-join((string(), @type, @content-type, " +
+        "@size[../@type != 'value']), ' ')");
+      query("let $m := db:get-binary('" + NAME + "') return " +
+        "sort(map:keys($m)) ! (. || '=' || string($m(.)))");
+      query("let $m := db:get-value('" + NAME + "') return " +
+        "sort(map:keys($m)) ! (. || '=' || serialize($m(.), { 'method': 'adaptive' }))");
+      query("db:get('" + NAME + "') ! (db:path(.) || '=' || serialize(.))");
+    }
+
+    /**
+     * Records if the modification dates of the resources in a directory lie in the time span in
+     * which the resources were stored. The span is extended by a second, as file systems may store
+     * dates with a lower precision or take them from a coarser clock.
+     * @param start time before the resources were stored
+     * @param end time after the resources were stored
+     * @param dir name of a directory in the root directory of the database
+     * @param created also check the date of the directory, which was created in the time span
+     */
+    void modified(final long start, final long end, final String dir, final boolean created) {
+      query("modification dates in " + dir, "(db:list-details('" + NAME + "', '" + dir + "'), " +
+        "db:dir('" + NAME + "', '" + dir + "')" + (created ? ", " + dir(dir) : "") + ") ! " +
+        span(start, end));
+    }
+
+    /**
+     * Records if the modification date of a directory lies in a time span in which entries were
+     * created in it, deleted from it or moved into or out of it, extended by a second as in
+     * {@link #modified(long, long, String, boolean)}.
+     * @param start time before the changes
+     * @param end time after the changes
+     * @param dir name of a directory in the root directory of the database
+     */
+    void modified(final long start, final long end, final String dir) {
+      query("modification date of " + dir, dir(dir) + " ! " + span(start, end));
+    }
+
+    /**
+     * Returns the modification date of a directory.
+     * @param dir path to the directory
+     * @return date, or an empty string if the directory does not exist or the query fails
+     */
+    String date(final String dir) {
+      try {
+        return eval(dir(dir) + " ! string(@modified-date)");
+      } catch(final QueryException | IOException ex) {
+        return "";
+      }
+    }
+
+    /**
+     * Records if a directory has a modification date that was returned by {@link #date} before.
+     * @param dir path to the directory
+     * @param date date
+     */
+    void kept(final String dir, final String date) {
+      query("modification date of " + dir + " kept",
+        "exists(" + dir(dir) + "[@modified-date = '" + date + "'])");
+    }
+
+    /**
+     * Returns a query that checks if the modification dates of the context items lie in a time
+     * span, extended by a second.
+     * @param start start of the time span
+     * @param end end of the time span
+     * @return query
+     */
+    private static String span(final long start, final long end) {
+      return "(convert:dateTime-to-integer(xs:dateTime(@modified-date)) - " + start + ") ! " +
+        "(. >= -1000 and . <= " + (end - start + 1000) + ")";
+    }
+
+    /**
+     * Returns a query for the entry of a directory in the listing of its parent directory.
+     * @param dir path to the directory
+     * @return query
+     */
+    private static String dir(final String dir) {
+      final int slash = dir.lastIndexOf('/');
+      return "db:dir('" + NAME + "', '" + dir.substring(0, Math.max(slash, 0)) + "')[. = '" +
+        dir.substring(slash + 1) + "']";
+    }
+
+    /**
+     * Records the exported documents and binary resources.
+     * @param target target directory
+     * @param paths paths of the exported documents and binary resources
+     */
+    void exported(final String target, final String... paths) {
+      for(final String path : paths) {
+        final IOFile file = new IOFile(target, path);
+        try {
+          list.add("exported " + path + " -> " + (file.exists() ? string(file.read()) : "missing"));
+        } catch(final IOException ex) {
+          list.add("exported " + path + " -> " + ex);
+        }
+      }
+    }
+
+    /**
+     * Runs a command.
+     * @param cmd command
+     * @return output, or {@code null} if the command failed
+     */
+    private static String output(final Command cmd) {
+      try {
+        return cmd.execute(context);
+      } catch(final BaseXException ex) {
+        Util.debug(ex);
+        return null;
+      }
+    }
+
+    /**
+     * Runs a command in another session and records its info or error message.
+     * @param ctx database context of the session
+     * @param cmd command
+     */
+    void cmd(final Context ctx, final Command cmd) {
+      String result;
+      try {
+        cmd.execute(ctx);
+        result = "ok: " + timeless(cmd.info());
+      } catch(final BaseXException ex) {
+        result = "failed: " + timeless(ex.getMessage());
+      }
+      list.add(cmd + " -> " + result);
+    }
+
+    /**
+     * Runs a query as command and records its result, or the code and message of its error.
+     * @param query query
+     */
+    void xquery(final String query) {
+      xquery(context, query);
+    }
+
+    /**
+     * Runs a query as command in a session and records its result, or the code and message of
+     * its error.
+     * @param ctx database context of the session
+     * @param query query
+     */
+    void xquery(final Context ctx, final String query) {
+      final XQuery cmd = new XQuery(query);
+      String result;
+      try {
+        result = "ok: " + cmd.execute(ctx);
+      } catch(final BaseXException ex) {
+        // the message starts with the location of the query
+        result = "failed: " + timeless(ex.getMessage().replaceFirst("^Stopped at .*\\R", ""));
+      }
+      list.add(cmd + " -> " + result);
+    }
+
+    /**
+     * Records the node ids and pre values of all nodes of the database.
+     */
+    void nodes() {
+      query("db:get('" + NAME + "') ! string-join((descendant-or-self::node() ! (., @*)) ! " +
+        "(db:node-id(.) || ':' || db:node-pre(.)), ' ')");
+    }
+
+    /**
+     * Records the element and attribute names of the database as sorted sets.
+     */
+    void names() {
+      for(final String type : new String[] { "element", "attribute" }) {
+        query("string-join(sort(index:" + type + "-names('" + NAME + "')), ' ')");
+      }
+    }
+
+    /**
+     * Records the facets of the database and the information on its name and path indexes.
+     */
+    void facets() {
+      query("serialize(index:facets('" + NAME + "'))");
+      for(final CmdIndexInfo type : new CmdIndexInfo[] { CmdIndexInfo.ELEMNAME,
+          CmdIndexInfo.ATTRNAME, CmdIndexInfo.PATH }) {
+        out(new InfoIndex(type));
+      }
+    }
+
+    /**
+     * Records the index and update properties of the database.
+     */
+    void properties() {
+      query("string-join(('textindex', 'attrindex', 'tokenindex', 'ftindex', 'thesindex', " +
+        "'updindex', 'autooptimize', 'uptodate', 'inputpath', 'inputsize') ! " +
+        "(. || '=' || db:property('" + NAME + "', .)), ' ')");
+    }
+
+    /**
+     * Records if INFO DB, db:info and db:property report a thesaurus index.
+     */
+    void thesaurus() {
+      final String output = output(new InfoDB());
+      list.add("INFO DB -> " + (output == null ? "failed" : Stream.of(output.split("\\R")).
+        map(String::trim).filter(l -> l.startsWith("THESINDEX:")).
+        collect(Collectors.joining(", "))));
+      query("db:info('" + NAME + "')//thesindex/string()");
+      query("db:property('" + NAME + "', 'thesindex')");
+    }
+  }
+
+  /** Records files that are created in the database directory and the temporary directory. */
+  private static final class Watch implements AutoCloseable {
+    /** Prefix of the marker files. */
+    private static final String MARKER = "marker-ef072f-";
+    /** Watch service. */
+    private final WatchService service;
+    /** Watched directories. */
+    private final Map<WatchKey, Path> dirs = new HashMap<>();
+    /** Markers that are created after the scenario. */
+    private final List<Path> markers = new ArrayList<>();
+    /** Entries of the watched directories before the scenario. */
+    private final java.util.Set<Path> before;
+
+    /**
+     * Constructor.
+     */
+    Watch() {
+      try {
+        service = FileSystems.getDefault().newWatchService();
+        final IOFile dbpath = context.soptions.dbPath();
+        dbpath.md();
+        try(Stream<Path> paths = Files.walk(dbpath.file().toPath())) {
+          for(final Path path : paths.filter(Files::isDirectory).toList()) register(path);
+        }
+        register(Paths.get(Prop.TEMPDIR));
+        before = entries();
+      } catch(final IOException ex) {
+        throw new UncheckedIOException(ex);
+      }
+    }
+
+    /**
+     * Returns all entries of the database directory and the entries of the temporary directory.
+     * @return paths
+     * @throws IOException I/O exception
+     */
+    private static java.util.Set<Path> entries() throws IOException {
+      final java.util.Set<Path> entries = new HashSet<>();
+      try(Stream<Path> paths = Files.walk(context.soptions.dbPath().file().toPath())) {
+        paths.forEach(entries::add);
+      }
+      try(Stream<Path> paths = Files.list(Paths.get(Prop.TEMPDIR))) {
+        paths.forEach(entries::add);
+      }
+      return entries;
+    }
+
+    /**
+     * Registers a directory.
+     * @param dir directory
+     * @throws IOException I/O exception
+     */
+    private void register(final Path dir) throws IOException {
+      dirs.put(dir.register(service, ENTRY_CREATE), dir);
+    }
+
+    /**
+     * Returns the paths of all files and directories that have been created.
+     * @return paths
+     */
+    List<String> created() {
+      final List<String> created = new ArrayList<>();
+      try {
+        // a marker in each watched directory: all earlier events have been reported once it is seen
+        for(final Path dir : new HashSet<>(dirs.values())) {
+          if(Files.isDirectory(dir)) {
+            markers.add(Files.createTempFile(dir, MARKER, ".tmp"));
+          }
+        }
+        final java.util.Set<Path> pending = new HashSet<>(markers);
+        while(!pending.isEmpty()) {
+          final WatchKey key = service.poll(30, TimeUnit.SECONDS);
+          assertNotNull(key, "Missing file events: " + pending);
+          final Path dir = dirs.get(key);
+          for(final WatchEvent<?> event : key.pollEvents()) {
+            if(event.kind() == OVERFLOW) fail("Too many file events");
+            final Path path = dir.resolve((Path) event.context());
+            final String name = path.getFileName().toString();
+            // ignored: markers (also of other test runs), temporary directory of the test runner
+            if(!pending.remove(path) && !name.startsWith(MARKER) &&
+                !name.startsWith("surefire")) {
+              created.add(path.toString());
+            }
+          }
+          key.reset();
+        }
+        // entries that exist now, also if no event was reported for them
+        for(final Path path : entries()) {
+          final String name = path.getFileName().toString();
+          if(!before.contains(path) && !markers.contains(path) && !name.startsWith(MARKER) &&
+              !name.startsWith("surefire") && !created.contains(path.toString())) {
+            created.add(path.toString());
+          }
+        }
+      } catch(final IOException ex) {
+        throw new UncheckedIOException(ex);
+      } catch(final InterruptedException ex) {
+        throw new IllegalStateException(ex);
+      }
+      return created;
+    }
+
+    @Override
+    public void close() {
+      try {
+        for(final Path marker : markers) Files.deleteIfExists(marker);
+        service.close();
+      } catch(final IOException ex) {
+        throw new UncheckedIOException(ex);
+      }
+    }
+  }
+}
diff --git a/basex-core/src/test/java/org/basex/query/func/DbModuleTest.java b/basex-core/src/test/java/org/basex/query/func/DbModuleTest.java
index 91701751c7764766419369d78a51c83b4ffdab97..b8a8411247cce2106093821d63e87f176baa8e65 100644
--- a/basex-core/src/test/java/org/basex/query/func/DbModuleTest.java
+++ b/basex-core/src/test/java/org/basex/query/func/DbModuleTest.java
@@ -69,18 +69,6 @@ public final class DbModuleTest extends SandboxTest {
     execute(new DropDB(NAME));
   }
 
-  /** Test method. */
-  @Test public void addMainMem() {
-    final Function func = _DB_ADD;
-    execute(new DropDB(NAME));
-    set(MainOptions.MAINMEM, true);
-    execute(new CreateDB(NAME, XML));
-    error(func.args(NAME, " xs:base64Binary('AQID')", "b.bin"), DB_MAINMEM_X);
-    error(func.args(NAME, 123, "v"), DB_MAINMEM_X);
-    error(func.args(NAME, XML, "r.xml", " { 'parser': 'raw' }"), UPDBERROR_X);
-    assertFalse(context.soptions.dbPath(NAME).exists());
-  }
-
   /** Test method. */
   @Test public void add() {
     final Function func = _DB_ADD;
diff --git a/test.sh b/test.sh
new file mode 100755
index 0000000000000000000000000000000000000000..2e414f364921cc96f0fc7cf8b545cc0c436166c8
--- /dev/null
+++ b/test.sh
@@ -0,0 +1,148 @@
+#!/usr/bin/env bash
+# Runs the basex-core tests for storage, indexes, full-text, updates, commands and the db/ft modules
+# (base), or the tests for main-memory databases (new), and writes one JUnit report.
+#
+#   ./test.sh --output_path <junit.xml> {base|new}
+#
+# base: random access files, data, indexes, builders, full-text queries, index queries, updates,
+#       CommandTest, XMLCommandTest, DbModuleTest, FtModuleTest
+#       (StoppableInputStreamTest is left out: it depends on wall-clock delays over HTTP;
+#        the server variants of the command and module tests are left out: they bind fixed ports)
+# new:  MainMemDatabaseef072fTest, with a small segment threshold so that full-text index updates
+#       write and merge segments, and with a private temporary directory, so that only files of
+#       the test JVM are seen; a test only counts as passed if it has run to its end
+set -uo pipefail
+
+usage() { echo "usage: $0 --output_path <junit.xml> {base|new}" >&2; exit 2; }
+
+OUTPUT_PATH=""
+MODE=""
+while [ $# -gt 0 ]; do
+  case "$1" in
+    --output_path | --output-path)
+      [ $# -ge 2 ] || usage
+      [ -z "$OUTPUT_PATH" ] || [ "$OUTPUT_PATH" = "$2" ] || usage
+      OUTPUT_PATH="$2"; shift 2 ;;
+    --output_path=* | --output-path=*)
+      OUTPUT_PATH="${1#*=}"; shift ;;
+    base | new)
+      [ -z "$MODE" ] || [ "$MODE" = "$1" ] || usage
+      MODE="$1"; shift ;;
+    *) usage ;;
+  esac
+done
+[ -n "$OUTPUT_PATH" ] && [ -n "$MODE" ] || usage
+case "$OUTPUT_PATH" in /*) ;; *) OUTPUT_PATH="$PWD/$OUTPUT_PATH" ;; esac
+if [ -d "$OUTPUT_PATH" ] || [ -L "$OUTPUT_PATH" ]; then echo "output path must be a regular file" >&2; exit 2; fi
+mkdir -p "$(dirname "$OUTPUT_PATH")" || exit 2
+rm -f "$OUTPUT_PATH"
+
+cd "$(dirname "${BASH_SOURCE[0]}")" || exit 2
+ROOT="$PWD"
+export TZ=UTC LANG=C.UTF-8 LC_ALL=C.UTF-8
+
+SCRATCH="$(mktemp -d "${TMPDIR:-/tmp}/repo-tests.XXXXXX")" || exit 2
+cleanup() { rm -rf "$SCRATCH"; }
+trap cleanup EXIT INT TERM
+LOG="$SCRATCH/run.log"
+REPORTS="$SCRATCH/reports"
+COMPLETED="$SCRATCH/completed"
+mkdir -p "$REPORTS" "$COMPLETED" "$SCRATCH/tmp"
+
+# Build parallelism from available memory (about 2 GB per job), never above the CPU count.
+mem_kb=$(awk '/MemAvailable/ {print $2}' /proc/meminfo 2>/dev/null || echo 4194304)
+if [ -r /sys/fs/cgroup/memory.max ] && [ "$(cat /sys/fs/cgroup/memory.max)" != max ]; then
+  cg_kb=$(( $(cat /sys/fs/cgroup/memory.max) / 1024 )); [ "$cg_kb" -lt "$mem_kb" ] && mem_kb=$cg_kb
+fi
+JOBS=$(( mem_kb / 2097152 )); [ "$JOBS" -ge 1 ] || JOBS=1
+CPUS=$(nproc 2>/dev/null || echo 1); [ "$JOBS" -le "$CPUS" ] || JOBS=$CPUS
+export JOBS
+
+# ---- BLOCK 1: identities -------------------------------------------------------------------------
+MVN=(mvn -o -B -ntp -pl basex-core -Dsurefire.failIfNoSpecifiedTests=false -DtrimStackTrace=false)
+[ -d /opt/m2 ] && MVN+=(-Dmaven.repo.local=/opt/m2)
+NEW_FILES=( "basex-core/src/test/java/org/basex/core/MainMemDatabaseef072fTest.java" )
+NEW_ID_REGEX='@Test\s+public\s+void\s+(\w+)\('
+MIN_BASE_CASES=900
+REPORT_DIR="basex-core/target/surefire-reports"
+# ---- END BLOCK 1 ---------------------------------------------------------------------------------
+
+# ---- BLOCK 2: base ------------------------------------------------------------------------------
+run_base() {
+  rm -rf "$REPORT_DIR"
+  "${MVN[@]}" test -Dtest='org.basex.io.random.*Test,org.basex.data.*Test,org.basex.index.**.*Test,'\
+'org.basex.build.*Test,org.basex.query.ft.*Test,org.basex.query.index.*Test,org.basex.query.up.*Test,'\
+'CommandTest,XMLCommandTest,DbModuleTest,FtModuleTest'
+  local s=$?
+  cp "$REPORT_DIR"/TEST-*.xml "$REPORTS"/ 2>/dev/null
+  return $s
+}
+# ---- END BLOCK 2 ---------------------------------------------------------------------------------
+
+# ---- BLOCK 3: new -------------------------------------------------------------------------------
+run_new() {
+  rm -rf "$REPORT_DIR"
+  "${MVN[@]}" test -Dtest='MainMemDatabaseef072fTest' "-DargLine=-Dorg.basex.segmentthreshold=64 \
+-Djava.io.tmpdir=$SCRATCH/tmp -Def072f.completed=$COMPLETED"
+  local s=$?
+  cp "$REPORT_DIR"/TEST-*.xml "$REPORTS"/ 2>/dev/null
+  return $s
+}
+# ---- END BLOCK 3 ---------------------------------------------------------------------------------
+
+if [ "$MODE" = new ]; then run_new >"$LOG" 2>&1 </dev/null; else run_base >"$LOG" 2>&1 </dev/null; fi
+STATUS=$?
+cat "$LOG"
+
+python3 - "$MODE" "$REPORTS" "$OUTPUT_PATH.part" "$LOG" "$NEW_ID_REGEX" "$MIN_BASE_CASES" "$STATUS" "$COMPLETED" "${NEW_FILES[@]}" <<'PY'
+import glob, os, re, sys
+import xml.etree.ElementTree as ET
+mode, reports, out, log, id_re, min_base, status, completed = sys.argv[1:9]
+new_files = sys.argv[9:]
+root = ET.Element("testsuites")
+seen = set()
+for path in sorted(glob.glob(os.path.join(reports, "**", "*.xml"), recursive=True)):
+    try:
+        r = ET.parse(path).getroot()
+    except ET.ParseError:
+        continue
+    suites = [r] if r.tag == "testsuite" else r.findall("testsuite")
+    for s in suites:
+        root.append(s)
+        for c in s.iter("testcase"):
+            if c.find("skipped") is None:
+                seen.add(c.get("name"))
+tail = open(log, errors="replace").read()[-4000:]
+def add_failures(name, names, msg):
+    s = ET.SubElement(root, "testsuite", name=name, tests=str(len(names)), failures=str(len(names)), errors="0")
+    for n in names:
+        c = ET.SubElement(s, "testcase", classname=name, name=n)
+        ET.SubElement(c, "failure", message=msg).text = tail
+if mode == "new":
+    declared = []
+    for f in new_files:
+        if os.path.exists(f):
+            declared += re.findall(id_re, open(f, errors="replace").read())
+    # a new test that is reported as successful must have run to its end
+    for c in root.iter("testcase"):
+        name = c.get("name")
+        if name in declared and all(c.find(t) is None for t in ("failure", "error", "skipped")) \
+                and not os.path.isfile(os.path.join(completed, name)):
+            ET.SubElement(c, "failure", message="the test did not run to its end").text = tail
+    missing = [n for n in dict.fromkeys(declared) if n not in seen]
+    if missing:
+        add_failures("not-run", missing, "the test did not run (build, collection or crash); see log tail")
+    if not declared and not seen:
+        add_failures("harness", ["new_tests_selected"], "no new tests were found")
+else:
+    total = sum(1 for _ in root.iter("testcase"))
+    if total < int(min_base):
+        add_failures("harness", ["base_tests_selected"], f"only {total} base tests ran")
+ET.ElementTree(root).write(out, encoding="utf-8", xml_declaration=True)
+bad = any(c.find("failure") is not None or c.find("error") is not None for c in root.iter("testcase"))
+sys.exit(1 if bad else 0)
+PY
+REPORT_STATUS=$?
+mv -f "$OUTPUT_PATH.part" "$OUTPUT_PATH" 2>/dev/null || { echo "could not write report" >&2; exit 2; }
+if [ "$STATUS" -ne 0 ]; then exit "$STATUS"; fi
+exit "$REPORT_STATUS"

__SHIPD_PATCH_CONTENT__
git apply test.patch

# Create Dockerfile
cat > Dockerfile << '__SHIPD_DOCKERFILE_CONTENT__'
FROM public.ecr.aws/d3j8x8q7/olympus-base-jvm:latest

# The base image ships Temurin 25.0.3+9 in /opt/jdk-25 and Maven 3.9.9; its default java is OpenJDK 17, which is
# below the project's minimum (enforcer: Java [21,)). BaseX CI builds and tests on Temurin 21 and 25.
ENV JAVA_HOME=/opt/jdk-25
ENV PATH="/opt/jdk-25/bin:${PATH}"
ENV LANG=C.UTF-8 LC_ALL=C.UTF-8 TZ=UTC

# One shared local repository for every user, so the non-root runtime user finds the warmed cache.
RUN [ -x "${JAVA_HOME}/bin/javac" ] && java -version && mvn -v \
 && MAVEN_CONF="$(dirname "$(readlink -f "$(command -v mvn)")")/../conf/settings.xml" \
 && sed -i 's|<!-- localRepository|<localRepository>/opt/m2</localRepository>\n  <!-- localRepository|' "$MAVEN_CONF" \
 && grep -q '<localRepository>/opt/m2</localRepository>' "$MAVEN_CONF" \
 && mkdir -p /opt/m2

WORKDIR /app
COPY . .

# Git checks repository ownership: trust only the repository in /app.
RUN git config --system --add safe.directory /app

# Compile main and test sources (no test execution) and resolve everything basex-core's test run needs offline.
# Surefire resolves its JUnit Platform provider and launcher lazily, so they are fetched explicitly.
RUN mvn -B -ntp -pl basex-core -am test-compile \
 && mvn -B -ntp -pl basex-core dependency:go-offline \
 && mvn -B -ntp dependency:get -Dartifact=org.apache.maven.surefire:surefire-junit-platform:3.6.1 \
 && mvn -B -ntp dependency:get -Dartifact=org.junit.platform:junit-platform-launcher:6.1.3 \
 && mvn -o -B -ntp -pl basex-core test-compile

# Drop the root-owned build output: the runtime user rebuilds it offline from /opt/m2 (copying resources onto files it
# does not own fails with "Operation not permitted"), and patched sources never meet stale classes.
# Only the runtime user (uid 1000) gets write access to the sources and the shared local repository.
RUN find /app -name target -type d -prune -exec rm -rf {} + \
 && chown -R 1000:1000 /app /opt/m2

CMD ["/bin/bash"]

__SHIPD_DOCKERFILE_CONTENT__

# Write solution patch (reference only, not applied)
cat > solution.patch << '__SHIPD_SOLUTION_CONTENT__'
diff --git a/basex-core/src/main/java/org/basex/build/Builder.java b/basex-core/src/main/java/org/basex/build/Builder.java
index 25e2b721f9faeb7e5c4013f714e8c388d07f7d4f..b4dc983ff6751788b7087a5530db4c42e87e20ae 100644
--- a/basex-core/src/main/java/org/basex/build/Builder.java
+++ b/basex-core/src/main/java/org/basex/build/Builder.java
@@ -57,8 +57,8 @@ public abstract class Builder extends Job implements XmlHandler {
   /** Current tree height. */
   private int level;
 
-  /** Optional path to binary resources. */
-  private IOFile binariesDir;
+  /** Optional files to which binary resources are written. */
+  private DataFiles binaries;
 
   /** Source locations of the parsed nodes (can be {@code null}). */
   Locations locations;
@@ -123,12 +123,13 @@ public abstract class Builder extends Job implements XmlHandler {
   abstract int size();
 
   /**
-   * Sets the path to the binary database files. The path might differ from the actual database path
-   * if XML data is written to a temporary instance.
-   * @param dbpath database path (can be {@code null})
+   * Sets the files of the database to which binary resources are written. By default, they are
+   * written to the files of the built database, which might differ from the target database if
+   * XML data is written to a temporary instance.
+   * @param files files of the database
    */
-  public final void binariesDir(final IOFile dbpath) {
-    if(dbpath != null) binariesDir = ResourceType.BINARY.dir(dbpath);
+  public final void binaries(final DataFiles files) {
+    binaries = files;
   }
 
   /**
@@ -213,10 +214,10 @@ public abstract class Builder extends Job implements XmlHandler {
    * @throws IOException I/O exception
    */
   public final void binary(final String target, final IO data) throws IOException {
-    if(binariesDir == null) throw new BaseXException(NO_MAINMEM);
-    final IOFile file = new IOFile(binariesDir, target);
-    if(!binariesDir.contains(file)) throw new BaseXException(PATH_INVALID_X, target);
-    BinaryPut.put(data.inputSource(), file);
+    final DataFiles files = binaries != null ? binaries : meta.files();
+    final String file = files.resolve(target, ResourceType.BINARY);
+    if(file == null) throw new BaseXException(PATH_INVALID_X, target);
+    BinaryPut.put(data.inputSource(), files, file);
   }
 
   // PROGRESS INFORMATION =========================================================================
diff --git a/basex-core/src/main/java/org/basex/core/Datas.java b/basex-core/src/main/java/org/basex/core/Datas.java
index da56ba4ca657280fd8fe7c47548f8e66d15e4fb4..2844924fdf51dc330e7113ac31e260e1ee853e71 100644
--- a/basex-core/src/main/java/org/basex/core/Datas.java
+++ b/basex-core/src/main/java/org/basex/core/Datas.java
@@ -38,6 +38,16 @@ public final class Datas {
     list.compute(data, (key, pins) -> pins == null ? 1 : pins + 1);
   }
 
+  /**
+   * Replaces a pinned data reference with a new instance, which adopts its pins.
+   * @param data data reference to be replaced
+   * @param ndata new data reference
+   */
+  public synchronized void replace(final Data data, final Data ndata) {
+    final Integer pins = list.remove(data);
+    if(pins != null) list.put(ndata, pins);
+  }
+
   /**
    * Unpins a data reference and closes the database if no references exist anymore.
    * @param data data reference
diff --git a/basex-core/src/main/java/org/basex/core/cmd/Add.java b/basex-core/src/main/java/org/basex/core/cmd/Add.java
index 940e4d76765b62cb63a2a972662f1c5ec5ef30f5..6847d08e942ee766e68844db7c6e2600dc47d212 100644
--- a/basex-core/src/main/java/org/basex/core/cmd/Add.java
+++ b/basex-core/src/main/java/org/basex/core/cmd/Add.java
@@ -108,10 +108,10 @@ public final class Add extends ACreate {
       final Parser parser = new DirParser(source, options).target(target);
 
       // main memory mode: never write to disk
-      builder = options.get(MainOptions.MAINMEM) ? new MemBuilder(path, parser) :
-        new SpillBuilder(name, parser, soptions);
+      builder = options.get(MainOptions.MAINMEM) || data.inMemory() ?
+        new MemBuilder(path, parser) : new SpillBuilder(name, parser, soptions);
 
-      if(!data.inMemory()) builder.binariesDir(soptions.dbPath(name));
+      builder.binaries(data.meta.files());
       try {
         tmpData = pushJob(builder).build();
       } finally {
diff --git a/basex-core/src/main/java/org/basex/core/cmd/BinaryGet.java b/basex-core/src/main/java/org/basex/core/cmd/BinaryGet.java
index 65fbb40dff2a94071f6f0a7cd8ae300589c08957..8dd8847a9d0de8d9441a4b7c167b224c4f603f79 100644
--- a/basex-core/src/main/java/org/basex/core/cmd/BinaryGet.java
+++ b/basex-core/src/main/java/org/basex/core/cmd/BinaryGet.java
@@ -34,13 +34,12 @@ public final class BinaryGet extends ACreate {
     if(path == null) return error(PATH_INVALID_X, args[0]);
 
     final Data data = context.data();
-    if(data.inMemory()) return error(NO_MAINMEM);
-
-    final IOFile bin = data.meta.file(path, ResourceType.BINARY);
-    if(!bin.exists() || bin.isDir()) return error(RES_NOT_FOUND_X, path);
-
-    try(BufferInput bi = BufferInput.get(bin)) {
-      bi.transferTo(out);
+    try {
+      final IO bin = data.resources.io(path, ResourceType.BINARY);
+      if(bin == null) return error(RES_NOT_FOUND_X, path);
+      try(BufferInput bi = BufferInput.get(bin)) {
+        bi.transferTo(out);
+      }
     } catch(final IOException ex) {
       return error(ex.toString());
     }
diff --git a/basex-core/src/main/java/org/basex/core/cmd/BinaryPut.java b/basex-core/src/main/java/org/basex/core/cmd/BinaryPut.java
index d4fbe862ef939cf813584fd56a0c9bff5f2dbcaa..c1ab6edfbbeed9f969702bbc29ba0251a59f8cca 100644
--- a/basex-core/src/main/java/org/basex/core/cmd/BinaryPut.java
+++ b/basex-core/src/main/java/org/basex/core/cmd/BinaryPut.java
@@ -13,6 +13,7 @@ import org.basex.index.resource.*;
 import org.basex.io.*;
 import org.basex.io.in.*;
 import org.basex.io.out.*;
+import org.basex.query.*;
 import org.basex.query.up.atomic.*;
 import org.basex.util.*;
 import org.basex.util.list.*;
@@ -61,7 +62,6 @@ public final class BinaryPut extends ACreate {
 
     // ensure that the name is not empty and contains no trailing dots
     final Data data = context.data();
-    if(data.inMemory()) return error(NO_MAINMEM);
     if(path.isEmpty()) return error(PATH_INVALID_X, args[0]);
 
     final String pth = path;
@@ -76,8 +76,7 @@ public final class BinaryPut extends ACreate {
    * @throws IOException I/O exception
    */
   private boolean put(final Data data, final String path) throws IOException {
-    final IOFile bin = data.meta.file(path, ResourceType.BINARY);
-    if(bin.isDir()) return error(PATH_IS_DIR_X, path);
+    if(data.resources.isDir(path, ResourceType.BINARY)) return error(PATH_IS_DIR_X, path);
 
     final IntList docs = data.resources.docsAt(path);
     if(options.get(MainOptions.REPLACE) || docs.isEmpty() && data.resources.files(path) == 0) {
@@ -86,34 +85,50 @@ public final class BinaryPut extends ACreate {
       for(final int pre : docs.toArray()) auc.addDelete(pre);
       auc.execute(false);
 
-      put(in, bin);
+      final DataFiles files = data.meta.files();
+      put(in, files, files.path(path, ResourceType.BINARY));
       data.resources.delete(path, ResourceType.VALUE);
     }
     return info(QUERY_EXECUTED_X_X, "", jc().performance);
   }
 
   /**
-   * Writes the specified source to the specified file.
+   * Writes the specified source to a file, replacing a directory with the same name.
    * @param in input source
-   * @param file target file
+   * @param files resource files of the database
+   * @param path path to the target file
    * @throws IOException I/O exception
    */
-  public static void put(final InputSource in, final IOFile file) throws IOException {
-    // replace directory with the same name
-    if(file.isDir()) file.delete();
+  public static void put(final InputSource in, final DataFiles files, final String path)
+      throws IOException {
+    try {
+      files.write(path, out -> {
+        final PrintOutput po = PrintOutput.get(out);
+        put(in, po);
+        po.flush();
+      });
+    } catch(final QueryException ex) {
+      throw new BaseXException(ex);
+    }
+  }
 
-    try(PrintOutput po = new PrintOutput(file)) {
-      final Reader r = in.getCharacterStream();
-      final InputStream is = in.getByteStream();
-      final String id = in.getSystemId();
-      if(r != null) {
-        for(int c; (c = r.read()) != -1;) po.print(c);
-      } else if(is != null) {
-        is.transferTo(po);
-      } else if(id != null) {
-        try(BufferInput bi = BufferInput.get(IO.get(id))) {
-          bi.transferTo(po);
-        }
+  /**
+   * Writes the specified source to the specified output.
+   * @param in input source
+   * @param po output
+   * @throws IOException I/O exception
+   */
+  private static void put(final InputSource in, final PrintOutput po) throws IOException {
+    final Reader r = in.getCharacterStream();
+    final InputStream is = in.getByteStream();
+    final String id = in.getSystemId();
+    if(r != null) {
+      for(int c; (c = r.read()) != -1;) po.print(c);
+    } else if(is != null) {
+      is.transferTo(po);
+    } else if(id != null) {
+      try(BufferInput bi = BufferInput.get(IO.get(id))) {
+        bi.transferTo(po);
       }
     }
   }
diff --git a/basex-core/src/main/java/org/basex/core/cmd/CreateDB.java b/basex-core/src/main/java/org/basex/core/cmd/CreateDB.java
index 162c7f55fe30eed65374a09a13b0d2ac4e7b46c6..0ffe891d41f05a0da8a4990062a09eba91567b09 100644
--- a/basex-core/src/main/java/org/basex/core/cmd/CreateDB.java
+++ b/basex-core/src/main/java/org/basex/core/cmd/CreateDB.java
@@ -91,7 +91,7 @@ public final class CreateDB extends ACreate {
 
         // create disk-based instance
         final DiskBuilder builder = new DiskBuilder(name, parser, soptions, options);
-        builder.binariesDir(soptions.dbPath(name));
+        builder.binaries(DataFiles.get(soptions.dbPath(name)));
         pushJob(builder);
         try {
           builder.build().close();
diff --git a/basex-core/src/main/java/org/basex/core/cmd/CreateIndex.java b/basex-core/src/main/java/org/basex/core/cmd/CreateIndex.java
index 7385e7d3210c886f31e4572f8b7d520826fe53e1..45b0b09364bb8ed36e2500750c0f76a917fcc79e 100644
--- a/basex-core/src/main/java/org/basex/core/cmd/CreateIndex.java
+++ b/basex-core/src/main/java/org/basex/core/cmd/CreateIndex.java
@@ -76,7 +76,7 @@ public final class CreateIndex extends ACreate {
     for(final IndexType type : IndexType.VALUE_INDEXES) {
       if(data.meta.create(type)) create(type, data, cmd);
     }
-    if(data.meta.createthes && data instanceof final DiskData dd) dd.thesIndex(true);
+    if(data.meta.createthes) data.thesIndex(true);
   }
 
   /**
diff --git a/basex-core/src/main/java/org/basex/core/cmd/Delete.java b/basex-core/src/main/java/org/basex/core/cmd/Delete.java
index babdb6e53937a7e496af7ce3fa0b66b7674332f7..47e8ae220deb741df0c8df48595653108113a8f6 100644
--- a/basex-core/src/main/java/org/basex/core/cmd/Delete.java
+++ b/basex-core/src/main/java/org/basex/core/cmd/Delete.java
@@ -5,7 +5,6 @@ import static org.basex.core.Text.*;
 import org.basex.core.users.*;
 import org.basex.data.*;
 import org.basex.index.resource.*;
-import org.basex.io.*;
 import org.basex.query.up.atomic.*;
 import org.basex.util.list.*;
 
@@ -53,12 +52,13 @@ public final class Delete extends ACreate {
    * @return number of deleted files
    */
   static int binaries(final Data data, final String path, final ResourceType type) {
-    final IOFile bin = data.meta.file(path, type);
-    if(bin == null || !bin.exists()) return 0;
-    final int size = bin.files();
-    bin.delete();
+    final DataFiles files = data.meta.files();
+    final String bin = files.path(path, type);
+    if(!files.exists(bin)) return 0;
+    final int size = files.files(bin);
+    files.delete(bin);
     // discard directories that have been emptied
-    bin.parent().deleteEmpty(data.meta.dir(type));
+    files.discard(bin, type);
     return size;
   }
 }
diff --git a/basex-core/src/main/java/org/basex/core/cmd/Dir.java b/basex-core/src/main/java/org/basex/core/cmd/Dir.java
index ef81a83e1fd22d2a7382d223ceb937ea75633c67..05f90381612208c9b78d93d201f17bb4607b165d 100644
--- a/basex-core/src/main/java/org/basex/core/cmd/Dir.java
+++ b/basex-core/src/main/java/org/basex/core/cmd/Dir.java
@@ -11,7 +11,6 @@ import org.basex.core.locks.*;
 import org.basex.core.users.*;
 import org.basex.data.*;
 import org.basex.index.resource.*;
-import org.basex.io.*;
 import org.basex.util.*;
 import org.basex.util.list.*;
 
@@ -58,15 +57,12 @@ public final class Dir extends Command {
       if(set.add(name)) contents.add(entry(dir, name, data.size(pre, Data.DOC), ResourceType.XML));
     }
     // list file resources
-    if(!data.inMemory()) {
-      for(final ResourceType type : Resources.BINARIES) {
-        final IOFile bin = data.meta.file(path, type);
-        bin.children((fn, attrs) -> {
-          final boolean dir = attrs.isDirectory();
-          final String name = dir ? fn : type.dbPath(fn);
-          if(set.add(name)) contents.add(entry(dir, name, attrs.size(), type));
-        });
-      }
+    final DataFiles files = data.meta.files();
+    for(final ResourceType type : Resources.BINARIES) {
+      files.children(files.path(path, type), (fn, dir, size, time) -> {
+        final String name = dir ? fn : type.dbPath(fn);
+        if(set.add(name)) contents.add(entry(dir, name, size, type));
+      });
     }
     out.println(table.sort().finish());
     return true;
diff --git a/basex-core/src/main/java/org/basex/core/cmd/Export.java b/basex-core/src/main/java/org/basex/core/cmd/Export.java
index 2b5cd3d405f751e3496561f4a9cf88281c764f40..1fde9987cae1512561eeced3a0e3d6d0f7d66769 100644
--- a/basex-core/src/main/java/org/basex/core/cmd/Export.java
+++ b/basex-core/src/main/java/org/basex/core/cmd/Export.java
@@ -87,15 +87,9 @@ public final class Export extends Command {
 
     // collect resources to be exported
     final IntList docs = data.resources.docs();
-    final IOFile source;
-    final StringList files;
-    if(data.inMemory()) {
-      source = null;
-      files = new StringList();
-    } else {
-      source = data.meta.dir(ResourceType.BINARY);
-      files = source.descendants();
-    }
+    final DataFiles rf = data.meta.files();
+    final String dir = rf.root(ResourceType.BINARY);
+    final StringList files = rf.descendants(dir);
     if(export != null) {
       export.progPos = 0;
       export.progSize = docs.size() + files.size();
@@ -129,7 +123,9 @@ public final class Export extends Command {
         export.checkStop();
         export.progFile = io;
       }
-      new IOFile(source, file).copyTo(unique(target, io.path()));
+      try(InputStream in = rf.io(rf.child(dir, file), file).inputStream()) {
+        unique(target, io.path()).write(in);
+      }
       if(export != null) export.progPos++;
     }
   }
diff --git a/basex-core/src/main/java/org/basex/core/cmd/List.java b/basex-core/src/main/java/org/basex/core/cmd/List.java
index 3833cb48bae6b56b238a060cffcb77c353162c01..0ee63659764304d14c05221ebbd4feb977b4666c 100644
--- a/basex-core/src/main/java/org/basex/core/cmd/List.java
+++ b/basex-core/src/main/java/org/basex/core/cmd/List.java
@@ -9,7 +9,6 @@ import org.basex.core.locks.*;
 import org.basex.core.users.*;
 import org.basex.data.*;
 import org.basex.index.resource.*;
-import org.basex.io.*;
 import org.basex.util.*;
 import org.basex.util.list.*;
 
@@ -118,10 +117,10 @@ public final class List extends Command {
           add(table, string, data.size(pre, Data.DOC), ResourceType.XML);
         }
         // list file resources
+        final DataFiles files = data.meta.files();
         for(final ResourceType type : Resources.BINARIES) {
-          final IOFile bin = data.meta.dir(type);
           for(final String path : resources.paths(root, type)) {
-            add(table, path, type.filePath(bin, path).length(), type);
+            add(table, path, files.length(files.file(path, type)), type);
           }
         }
       } finally {
diff --git a/basex-core/src/main/java/org/basex/core/cmd/Optimize.java b/basex-core/src/main/java/org/basex/core/cmd/Optimize.java
index 5fa545f8becff49fca308c88037aa076519c88ad..59a472173517945415afff4b4c4ca7254bb3c3ac 100644
--- a/basex-core/src/main/java/org/basex/core/cmd/Optimize.java
+++ b/basex-core/src/main/java/org/basex/core/cmd/Optimize.java
@@ -178,9 +178,9 @@ public final class Optimize extends ACreate {
       }
     }
     // create or drop thesaurus index, or recreate it if the full-text options have changed
-    if(data instanceof final DiskData dd && (meta.createthes != meta.thesindex ||
-        meta.thesindex && !dd.thesIndex().compatible(new FTOpt().assign(meta)))) {
-      dd.thesIndex(meta.createthes);
+    if(meta.createthes != meta.thesindex ||
+        meta.thesindex && !data.thesIndex().compatible(new FTOpt().assign(meta))) {
+      data.thesIndex(meta.createthes);
     }
   }
 
diff --git a/basex-core/src/main/java/org/basex/core/cmd/OptimizeAll.java b/basex-core/src/main/java/org/basex/core/cmd/OptimizeAll.java
index 11845cf9b19986a9d65c627430532fcf925406d7..74cc918fc6b234f9ca529cb514e647be946bffd0 100644
--- a/basex-core/src/main/java/org/basex/core/cmd/OptimizeAll.java
+++ b/basex-core/src/main/java/org/basex/core/cmd/OptimizeAll.java
@@ -38,17 +38,22 @@ public final class OptimizeAll extends ACreate {
   @Override
   protected boolean run() {
     final Data data = context.data();
+    final String name = data.meta.name;
     if(!update(data, () -> {
+      Data ndata = null;
       try {
-        optimizeAll(data, context, options, this);
+        ndata = optimizeAll(data, context, options, this);
         return true;
       } finally {
-        context.closeDB();
+        // main-memory database: continue with the rebuilt instance
+        if(ndata != null) context.openDB(ndata);
+        else context.closeDB();
       }
     })) return false;
 
-    final Open open = new Open(data.meta.name);
-    return open.run(context) ? info(DB_OPTIMIZED_X, data.meta.name, jc().performance) :
+    if(data.inMemory()) return info(DB_OPTIMIZED_X, name, jc().performance);
+    final Open open = new Open(name);
+    return open.run(context) ? info(DB_OPTIMIZED_X, name, jc().performance) :
       error(open.info());
   }
 
@@ -70,20 +75,19 @@ public final class OptimizeAll extends ACreate {
 
   /**
    * Optimizes all data structures and closes the database.
-   * Recreates the database, drops the old instance and renames the recreated instance.
-   * @param data disk data
+   * A disk-based database is recreated, the old instance is dropped and the recreated instance is
+   * renamed. A main-memory instance is rebuilt and replaced by the new instance.
+   * @param data data
    * @param context database context
    * @param options main options
    * @param cmd command reference or {@code null}
+   * @return rebuilt main-memory instance, or {@code null} if the database is disk-based
    * @throws IOException I/O exception
    */
-  public static void optimizeAll(final Data data, final Context context, final MainOptions options,
+  public static Data optimizeAll(final Data data, final Context context, final MainOptions options,
       final OptimizeAll cmd) throws IOException {
 
-    if(data.inMemory()) throw new BaseXException(NO_MAINMEM);
-
-    final DiskData odata = (DiskData) data;
-    final MetaData ometa = odata.meta;
+    final MetaData ometa = data.meta;
 
     // check if database is also pinned by other users
     final String name = ometa.name;
@@ -110,9 +114,12 @@ public final class OptimizeAll extends ACreate {
     options.set(MainOptions.MAXCATS, ometa.maxcats);
 
     // build database and index structures
+    final DBParser parser = new DBParser(data, options);
+    if(data instanceof final MemData odata) return optimizeAll(odata, parser, context, cmd);
+
+    final DiskData odata = (DiskData) data;
     final StaticOptions sopts = context.soptions;
     final String tmpName = sopts.createTempDb(name);
-    final DBParser parser = new DBParser(odata, options);
     final DiskBuilder builder = new DiskBuilder(tmpName, parser, sopts, options);
     if(cmd != null) cmd.pushJob(builder);
 
@@ -129,12 +136,7 @@ public final class OptimizeAll extends ACreate {
 
     // adopt original meta data, create new index structures
     final MetaData nmeta = ndata.meta;
-    for(final IndexType type : IndexType.VALUE_INDEXES) nmeta.create(type, ometa.create(type));
-    nmeta.createthes = ometa.createthes;
-    nmeta.original = ometa.original;
-    nmeta.inputsize = ometa.inputsize;
-    nmeta.time = ometa.time;
-    nmeta.dirty = true;
+    adopt(ometa, nmeta);
     try {
       try {
         StopWords.copy(odata, ndata);
@@ -151,6 +153,60 @@ public final class OptimizeAll extends ACreate {
       DropDB.drop(tmpName, sopts);
       throw th;
     }
+    return null;
+  }
+
+  /**
+   * Rebuilds a main-memory database. The old instance is replaced by the new one and closed.
+   * @param odata main-memory data
+   * @param parser parser for the contents of the database
+   * @param context database context
+   * @param cmd command reference or {@code null}
+   * @return new instance
+   * @throws IOException I/O exception
+   */
+  private static MemData optimizeAll(final MemData odata, final DBParser parser,
+      final Context context, final OptimizeAll cmd) throws IOException {
+
+    // create new instance with identical contents
+    final MemBuilder builder = new MemBuilder(odata.meta.name, parser);
+    if(cmd != null) cmd.pushJob(builder);
+    final MemData ndata;
+    try {
+      ndata = builder.build();
+    } finally {
+      if(cmd != null) cmd.popJob();
+    }
+
+    // adopt original meta data, create new index structures
+    final MetaData ometa = odata.meta, nmeta = ndata.meta;
+    adopt(ometa, nmeta);
+    StopWords.copy(odata, ndata);
+    CreateIndex.create(ndata, cmd);
+
+    // move the directories of file resources to new instance (as on disk), replace old instance
+    final DataFiles source = ometa.files(), target = nmeta.files();
+    for(final ResourceType type : Resources.BINARIES) {
+      final String dir = source.root(type);
+      if(source.isDir(dir)) target.move(source, dir, target.root(type));
+    }
+    context.datas.replace(odata, ndata);
+    odata.close();
+    return ndata;
+  }
+
+  /**
+   * Adopts the original meta data that is not assigned by the builder.
+   * @param ometa original meta data
+   * @param nmeta meta data of the new instance
+   */
+  private static void adopt(final MetaData ometa, final MetaData nmeta) {
+    for(final IndexType type : IndexType.VALUE_INDEXES) nmeta.create(type, ometa.create(type));
+    nmeta.createthes = ometa.createthes;
+    nmeta.original = ometa.original;
+    nmeta.inputsize = ometa.inputsize;
+    nmeta.time = ometa.time;
+    nmeta.dirty = true;
   }
 
   /**
@@ -174,8 +230,8 @@ public final class OptimizeAll extends ACreate {
    * @author Leo Woerteler
    */
   private static final class DBParser extends Parser {
-    /** Disk data. */
-    private final DiskData data;
+    /** Data reference. */
+    private final Data data;
     /** Data size. */
     private final int size;
     /** Current PRE value. */
@@ -183,10 +239,10 @@ public final class OptimizeAll extends ACreate {
 
     /**
      * Constructor.
-     * @param data disk data
+     * @param data data reference
      * @param options main options
      */
-    DBParser(final DiskData data, final MainOptions options) {
+    DBParser(final Data data, final MainOptions options) {
       super(data.meta.original, options);
       this.data = data;
       size = data.nodes();
diff --git a/basex-core/src/main/java/org/basex/core/cmd/Rename.java b/basex-core/src/main/java/org/basex/core/cmd/Rename.java
index 23d1271d61ebc666b9e3bc5ec23d8fd2ca1deee0..d7d87a443d7dab5e1d0e609a394e29c013633796 100644
--- a/basex-core/src/main/java/org/basex/core/cmd/Rename.java
+++ b/basex-core/src/main/java/org/basex/core/cmd/Rename.java
@@ -4,6 +4,7 @@ import static org.basex.core.Text.*;
 import static org.basex.util.Token.*;
 
 import java.io.*;
+import java.nio.file.*;
 
 import org.basex.core.users.*;
 import org.basex.data.*;
@@ -65,13 +66,14 @@ public final class Rename extends ACreate {
       }
 
       // rename file resources
+      final DataFiles files = data.meta.files();
       for(final ResourceType type : Resources.BINARIES) {
-        final IOFile src = data.meta.file(source, type);
-        if(src != null && src.exists()) {
+        final String src = files.path(source, type);
+        if(files.exists(src)) {
           try {
-            src.moveTo(new IOFile(data.meta.dir(type), target), false);
+            files.move(src, files.target(target, type), false);
             // discard directories that have been emptied
-            src.parent().deleteEmpty(data.meta.dir(type));
+            files.discard(src, type);
           } catch(final IOException ex) {
             Util.debug(ex);
             ok = !info(NAME_INVALID_X, target);
diff --git a/basex-core/src/main/java/org/basex/data/Data.java b/basex-core/src/main/java/org/basex/data/Data.java
index 43c204e333458b62585ff6268b726f8340a7107b..00c5e7a4fdc5fdf4cfba4ceca89af4297c4d81a6 100644
--- a/basex-core/src/main/java/org/basex/data/Data.java
+++ b/basex-core/src/main/java/org/basex/data/Data.java
@@ -1,5 +1,6 @@
 package org.basex.data;
 
+import static org.basex.data.DataText.*;
 import static org.basex.util.Token.*;
 
 import java.io.*;
@@ -13,6 +14,7 @@ import org.basex.index.path.*;
 import org.basex.index.query.*;
 import org.basex.index.resource.*;
 import org.basex.index.stats.*;
+import org.basex.index.thes.*;
 import org.basex.index.value.*;
 import org.basex.io.*;
 import org.basex.io.random.*;
@@ -129,6 +131,8 @@ public abstract class Data {
 
   /** Table access file. */
   protected TableAccess table;
+  /** Thesaurus index (can be {@code null}). */
+  private ThesIndex thesIndex;
   /** Closed flag. */
   protected boolean closed;
 
@@ -146,6 +150,36 @@ public abstract class Data {
    */
   public void close() {
     closed = true;
+    if(thesIndex != null) thesIndex.close();
+  }
+
+  /**
+   * Returns the thesaurus index.
+   * @return index
+   * @throws IOException I/O exception
+   */
+  public final synchronized ThesIndex thesIndex() throws IOException {
+    if(thesIndex == null) thesIndex = new ThesIndex(this);
+    return thesIndex;
+  }
+
+  /**
+   * Creates or drops the thesaurus index.
+   * @param create create or drop index
+   * @throws IOException I/O exception
+   */
+  public final synchronized void thesIndex(final boolean create) throws IOException {
+    if(thesIndex != null) {
+      thesIndex.close();
+      thesIndex = null;
+    }
+    meta.drop(DATATHS + ".*");
+    meta.thesindex = false;
+    meta.dirty = true;
+    if(create) {
+      ThesIndex.create(this);
+      meta.thesindex = true;
+    }
   }
 
   /**
diff --git a/basex-core/src/main/java/org/basex/data/DataFiles.java b/basex-core/src/main/java/org/basex/data/DataFiles.java
new file mode 100644
index 0000000000000000000000000000000000000000..1e04736986c7b02c93890abdcf737355442e6862
--- /dev/null
+++ b/basex-core/src/main/java/org/basex/data/DataFiles.java
@@ -0,0 +1,319 @@
+package org.basex.data;
+
+import java.io.*;
+
+import org.basex.index.resource.*;
+import org.basex.io.*;
+import org.basex.io.in.DataInput;
+import org.basex.io.out.DataOutput;
+import org.basex.io.random.*;
+import org.basex.query.*;
+import org.basex.util.*;
+import org.basex.util.list.*;
+
+/**
+ * Files of a database: the files in the directory of a database on disk, or the files of a
+ * main-memory database. Paths of files and directories are returned by {@link #root()},
+ * {@link #root(ResourceType)}, {@link #path}, {@link #file}, {@link #target}, {@link #resolve}
+ * and {@link #child}, and passed on to the other functions.
+ *
+ * @author BaseX Team, BSD License
+ */
+public abstract class DataFiles {
+  /**
+   * Returns the files of a database.
+   * @param dir database directory ({@code null} for a new main-memory database)
+   * @return files
+   */
+  public static DataFiles get(final IOFile dir) {
+    return dir != null ? new DiskFiles(dir) : new MemFiles();
+  }
+
+  /** Visitor for the children of a directory. */
+  @FunctionalInterface
+  public interface Visitor {
+    /**
+     * Visits a child.
+     * @param name name of the child
+     * @param dir directory flag
+     * @param size size
+     * @param time time of the last modification
+     */
+    void visit(String name, boolean dir, long size, long time);
+  }
+
+  /** Writer of the contents of a file. */
+  @FunctionalInterface
+  public interface Writer {
+    /**
+     * Writes the contents.
+     * @param out output stream (will be closed by the caller)
+     * @throws IOException I/O exception
+     * @throws QueryException query exception
+     */
+    void write(OutputStream out) throws IOException, QueryException;
+  }
+
+  // PATHS ========================================================================================
+
+  /**
+   * Returns the database directory.
+   * @return path
+   */
+  public abstract String root();
+
+  /**
+   * Returns the directory of all resources of the specified type.
+   * @param type resource type
+   * @return path
+   */
+  public abstract String root(ResourceType type);
+
+  /**
+   * Returns the path to the directory with the specified database path, if it exists, or to the
+   * file of the resource.
+   * @param path database path
+   * @param type resource type
+   * @return path
+   */
+  public abstract String path(String path, ResourceType type);
+
+  /**
+   * Returns the path to the file of a resource.
+   * @param path database path
+   * @param type resource type
+   * @return path
+   */
+  public abstract String file(String path, ResourceType type);
+
+  /**
+   * Returns the path that results from appending a database path to the directory of a type.
+   * @param path database path
+   * @param type resource type
+   * @return path
+   */
+  public abstract String target(String path, ResourceType type);
+
+  /**
+   * Returns the path to the file of a resource with a path that has not been normalized.
+   * @param path path of the resource
+   * @param type resource type
+   * @return path, or {@code null} if the path does not point to a file in the directory of the type
+   */
+  public abstract String resolve(String path, ResourceType type);
+
+  /**
+   * Returns the path to a child of a directory.
+   * @param dir path to the directory
+   * @param name name or relative path of the child
+   * @return path
+   */
+  public abstract String child(String dir, String name);
+
+  // FILES AND DIRECTORIES ========================================================================
+
+  /**
+   * Checks if a file or directory exists.
+   * @param path path
+   * @return result of check
+   */
+  public abstract boolean exists(String path);
+
+  /**
+   * Checks if a directory exists.
+   * @param path path
+   * @return result of check
+   */
+  public abstract boolean isDir(String path);
+
+  /**
+   * Checks if a file exists.
+   * @param path path
+   * @return result of check
+   */
+  public final boolean isFile(final String path) {
+    return exists(path) && !isDir(path);
+  }
+
+  /**
+   * Returns the size of a file.
+   * @param path path
+   * @return size ({@code 0} if the file does not exist)
+   */
+  public abstract long length(String path);
+
+  /**
+   * Returns the time of the last modification of a file.
+   * @param path path
+   * @return time in milliseconds
+   */
+  public abstract long time(String path);
+
+  /**
+   * Returns the number of files at the specified path.
+   * @param path path to a file or directory
+   * @return number of files
+   */
+  public abstract int files(String path);
+
+  /**
+   * Visits the children of a directory.
+   * @param dir path to the directory
+   * @param visitor visitor
+   */
+  public abstract void children(String dir, Visitor visitor);
+
+  /**
+   * Returns the relative paths of all files below a directory.
+   * @param dir path to the directory
+   * @return paths
+   */
+  public abstract StringList descendants(String dir);
+
+  /**
+   * Returns a reference to the contents of an existing file.
+   * @param path path
+   * @param name name of the reference
+   * @return reference
+   * @throws IOException I/O exception, for example if the file does not exist
+   */
+  public abstract IO io(String path, String name) throws IOException;
+
+  /**
+   * Creates or replaces a file, and replaces a directory with the same path.
+   * @param path path
+   * @param writer writer of the contents
+   * @throws IOException I/O exception
+   * @throws QueryException query exception
+   */
+  public abstract void write(String path, Writer writer) throws IOException, QueryException;
+
+  /**
+   * Creates a directory and its parents.
+   * @param dir path to the directory
+   */
+  public abstract void md(String dir);
+
+  /**
+   * Moves a file or directory. Nothing happens if source and target are the same.
+   * @param source source path
+   * @param target target path
+   * @param replace replace an existing target
+   * @throws IOException I/O exception, or if the target exists and is not replaced
+   */
+  public abstract void move(String source, String target, boolean replace) throws IOException;
+
+  /**
+   * Moves a file of other database files to these files. An existing target file is replaced.
+   * A directory can be moved between the files of main-memory databases.
+   * @param from files of the source
+   * @param source source path
+   * @param target target path
+   * @throws IOException I/O exception, or if the source file does not exist
+   */
+  public abstract void move(DataFiles from, String source, String target) throws IOException;
+
+  /**
+   * Copies a file of other database files to these files. An existing target file is replaced.
+   * @param from files of the source
+   * @param source source path
+   * @param target target path
+   * @throws IOException I/O exception, or if the source file does not exist
+   */
+  public final void copy(final DataFiles from, final String source, final String target)
+      throws IOException {
+    try(InputStream in = from.io(source, source).inputStream(); DataOutput out = output(target)) {
+      in.transferTo(out);
+    }
+  }
+
+  /**
+   * Deletes a file or directory.
+   * @param path path
+   */
+  public abstract void delete(String path);
+
+  /**
+   * Deletes the parent directories of a deleted or moved file or directory that have been
+   * emptied.
+   * @param path path
+   * @param type resource type
+   */
+  public abstract void discard(String path, ResourceType type);
+
+  // DATABASE FILES ===============================================================================
+
+  /**
+   * Returns positional access to a file, which is created if it does not exist.
+   * @param path path
+   * @return access
+   * @throws IOException I/O exception
+   */
+  public abstract DataAccess access(String path) throws IOException;
+
+  /**
+   * Returns an output for writing a file. An existing file is replaced.
+   * @param path path
+   * @return output
+   * @throws IOException I/O exception
+   */
+  public abstract DataOutput output(String path) throws IOException;
+
+  /**
+   * Returns an output stream that appends bytes to a file.
+   * @param path path
+   * @return output stream
+   * @throws IOException I/O exception
+   */
+  public abstract OutputStream append(String path) throws IOException;
+
+  /**
+   * Returns an input for reading an existing file.
+   * @param path path
+   * @return input
+   * @throws IOException I/O exception
+   */
+  public final DataInput input(final String path) throws IOException {
+    return new DataInput(io(path, path));
+  }
+
+  /**
+   * Returns the contents of a file.
+   * @param path path
+   * @return contents (empty if the file does not exist)
+   * @throws IOException I/O exception
+   */
+  public final byte[] read(final String path) throws IOException {
+    return exists(path) ? io(path, path).read() : Token.EMPTY;
+  }
+
+  /**
+   * Truncates or extends a file.
+   * @param path path
+   * @param length new length
+   * @throws IOException I/O exception
+   */
+  public abstract void truncate(String path, long length) throws IOException;
+
+  /**
+   * Renames a file. An existing target file is replaced.
+   * @param source source path
+   * @param target target path
+   * @throws IOException I/O exception
+   */
+  public abstract void rename(String source, String target) throws IOException;
+
+  /**
+   * Returns the names of the files in the database directory.
+   * @return names
+   */
+  public abstract StringList names();
+
+  /**
+   * Deletes the files and directories in the database directory whose names match the specified
+   * pattern.
+   * @param pattern regular expression
+   * @return success flag
+   */
+  public abstract boolean drop(String pattern);
+}
diff --git a/basex-core/src/main/java/org/basex/data/DiskData.java b/basex-core/src/main/java/org/basex/data/DiskData.java
index 5e94b5184f5d94410adc0aa3cecc08d86fbd91e9..d724f98b542fa66a5a6a300f197fc72379cd430f 100644
--- a/basex-core/src/main/java/org/basex/data/DiskData.java
+++ b/basex-core/src/main/java/org/basex/data/DiskData.java
@@ -13,7 +13,6 @@ import org.basex.index.*;
 import org.basex.index.ft.*;
 import org.basex.index.name.*;
 import org.basex.index.path.*;
-import org.basex.index.thes.*;
 import org.basex.index.value.*;
 import org.basex.io.*;
 import org.basex.io.in.DataInput;
@@ -57,8 +56,6 @@ public final class DiskData extends Data {
   private DataAccess texts;
   /** Values access file. */
   private DataAccess values;
-  /** Thesaurus index (can be {@code null}). */
-  private ThesIndex thesIndex;
 
   /**
    * Default constructor, called from {@link Open#open}.
@@ -202,7 +199,6 @@ public final class DiskData extends Data {
       close(IndexType.ATTRIBUTE);
       close(IndexType.TOKEN);
       close(IndexType.FULLTEXT);
-      if(thesIndex != null) thesIndex.close();
     } catch(final IOException ex) {
       Util.stack(ex);
     }
@@ -238,35 +234,6 @@ public final class DiskData extends Data {
     }
   }
 
-  /**
-   * Returns the thesaurus index.
-   * @return index
-   * @throws IOException I/O exception
-   */
-  public synchronized ThesIndex thesIndex() throws IOException {
-    if(thesIndex == null) thesIndex = new ThesIndex(this);
-    return thesIndex;
-  }
-
-  /**
-   * Creates or drops the thesaurus index.
-   * @param create create or drop index
-   * @throws IOException I/O exception
-   */
-  public synchronized void thesIndex(final boolean create) throws IOException {
-    if(thesIndex != null) {
-      thesIndex.close();
-      thesIndex = null;
-    }
-    meta.drop(DATATHS + ".*");
-    meta.thesindex = false;
-    meta.dirty = true;
-    if(create) {
-      ThesIndex.create(this);
-      meta.thesindex = true;
-    }
-  }
-
   @Override
   public void dropIndex(final IndexType type) throws BaseXException {
     // the reference is invalidated by close: retrieve it first
diff --git a/basex-core/src/main/java/org/basex/data/DiskFiles.java b/basex-core/src/main/java/org/basex/data/DiskFiles.java
new file mode 100644
index 0000000000000000000000000000000000000000..b3b5b5931d9c21b83c21255ac8baffd46c35eebd
--- /dev/null
+++ b/basex-core/src/main/java/org/basex/data/DiskFiles.java
@@ -0,0 +1,197 @@
+package org.basex.data;
+
+import java.io.*;
+import java.nio.file.*;
+
+import org.basex.core.cmd.*;
+import org.basex.index.resource.*;
+import org.basex.io.*;
+import org.basex.io.out.*;
+import org.basex.io.out.DataOutput;
+import org.basex.io.random.*;
+import org.basex.query.*;
+import org.basex.util.list.*;
+
+/**
+ * Files in the directory of a database on disk. Paths are absolute file paths.
+ *
+ * @author BaseX Team, BSD License
+ */
+final class DiskFiles extends DataFiles {
+  /** Database directory. */
+  private final IOFile dir;
+
+  /**
+   * Constructor.
+   * @param dir database directory
+   */
+  DiskFiles(final IOFile dir) {
+    this.dir = dir;
+  }
+
+  @Override
+  public String root() {
+    return dir.path();
+  }
+
+  @Override
+  public String root(final ResourceType type) {
+    return type.dir(dir).path();
+  }
+
+  @Override
+  public String path(final String path, final ResourceType type) {
+    final IOFile bin = type.dir(dir), file = new IOFile(bin, path);
+    return (file.isDir() ? file : type.filePath(bin, path)).path();
+  }
+
+  @Override
+  public String file(final String path, final ResourceType type) {
+    return type.filePath(type.dir(dir), path).path();
+  }
+
+  @Override
+  public String target(final String path, final ResourceType type) {
+    return new IOFile(type.dir(dir), path).path();
+  }
+
+  @Override
+  public String resolve(final String path, final ResourceType type) {
+    final IOFile bin = type.dir(dir), file = type.filePath(bin, path);
+    return bin.contains(file) ? file.path() : null;
+  }
+
+  @Override
+  public String child(final String path, final String name) {
+    return new IOFile(path, name).path();
+  }
+
+  @Override
+  public boolean exists(final String path) {
+    return new IOFile(path).exists();
+  }
+
+  @Override
+  public boolean isDir(final String path) {
+    return new IOFile(path).isDir();
+  }
+
+  @Override
+  public long length(final String path) {
+    return new IOFile(path).length();
+  }
+
+  @Override
+  public long time(final String path) {
+    return new IOFile(path).timeStamp();
+  }
+
+  @Override
+  public int files(final String path) {
+    return new IOFile(path).files();
+  }
+
+  @Override
+  public void children(final String path, final Visitor visitor) {
+    new IOFile(path).children((name, attrs) -> visitor.visit(name, attrs.isDirectory(),
+      attrs.size(), attrs.lastModifiedTime().toMillis()));
+  }
+
+  @Override
+  public StringList descendants(final String path) {
+    return new IOFile(path).descendants();
+  }
+
+  @Override
+  public IO io(final String path, final String name) {
+    return new IOFile(path);
+  }
+
+  @Override
+  public void write(final String path, final Writer writer) throws IOException, QueryException {
+    // replace an existing file or directory: inputs that are reading the old file keep its contents
+    final IOFile file = new IOFile(path);
+    file.delete();
+    try(BufferOutput out = new BufferOutput(file)) {
+      writer.write(out);
+    }
+  }
+
+  @Override
+  public void md(final String path) {
+    new IOFile(path).md();
+  }
+
+  @Override
+  public void move(final String source, final String target, final boolean replace)
+      throws IOException {
+    final IOFile trg = new IOFile(target);
+    if(replace) trg.delete();
+    new IOFile(source).moveTo(trg, false);
+  }
+
+  @Override
+  public void move(final DataFiles from, final String source, final String target)
+      throws IOException {
+    if(from instanceof DiskFiles) {
+      new IOFile(source).moveTo(new IOFile(target), false);
+    } else {
+      if(!from.isFile(source)) throw new NoSuchFileException(source);
+      try(InputStream in = from.io(source, source).inputStream()) {
+        new IOFile(target).write(in);
+      }
+      from.delete(source);
+    }
+  }
+
+  @Override
+  public void delete(final String path) {
+    new IOFile(path).delete();
+  }
+
+  @Override
+  public void discard(final String path, final ResourceType type) {
+    new IOFile(path).parent().deleteEmpty(type.dir(dir));
+  }
+
+  @Override
+  public DataAccess access(final String path) throws IOException {
+    return new DataAccess(new IOFile(path));
+  }
+
+  @Override
+  public DataOutput output(final String path) throws IOException {
+    return new DataOutput(new IOFile(path));
+  }
+
+  @Override
+  public OutputStream append(final String path) throws IOException {
+    return new IOFile(path).outputStream(true);
+  }
+
+  @Override
+  public void truncate(final String path, final long length) throws IOException {
+    try(RandomAccessFile raf = new RandomAccessFile(new IOFile(path).file(), "rw")) {
+      raf.setLength(length);
+    }
+  }
+
+  @Override
+  public void rename(final String source, final String target) throws IOException {
+    new IOFile(source).moveTo(new IOFile(target), true);
+  }
+
+  @Override
+  public StringList names() {
+    final StringList names = new StringList();
+    for(final IOFile file : dir.children()) {
+      if(!file.isDir()) names.add(file.name());
+    }
+    return names;
+  }
+
+  @Override
+  public boolean drop(final String pattern) {
+    return DropDB.drop(dir, pattern);
+  }
+}
diff --git a/basex-core/src/main/java/org/basex/data/MemData.java b/basex-core/src/main/java/org/basex/data/MemData.java
index d9eead911446df8b65527f3901dbd27f6dcd90d1..b6c1825af4b495a3284dbbc60e6d959042fd6b92 100644
--- a/basex-core/src/main/java/org/basex/data/MemData.java
+++ b/basex-core/src/main/java/org/basex/data/MemData.java
@@ -7,6 +7,7 @@ import java.lang.ref.Cleaner.*;
 
 import org.basex.core.*;
 import org.basex.index.*;
+import org.basex.index.ft.*;
 import org.basex.index.name.*;
 import org.basex.index.path.*;
 import org.basex.index.value.*;
@@ -74,18 +75,22 @@ public final class MemData extends Data {
   }
 
   /**
-   * Assigns the last node ID after the instance has been built.
+   * Assigns the last node ID after the instance has been built, and finalizes the meta data.
    */
   public void finishBuild() {
     lastid = nodes() - 1;
     if(meta.updindex) idmap.finish(lastid);
+    // as on disk, where the meta data of a new database is written
+    meta.dirty = true;
+    flush(true);
   }
 
   @Override
   public void createIndex(final IndexType type, final Command cmd) throws IOException {
+    if(type == IndexType.FULLTEXT) dropIndex(type);
     final IndexBuilder ib = switch(type) {
       case TEXT, ATTRIBUTE, TOKEN -> new MemValuesBuilder(this, type);
-      case FULLTEXT               -> throw new BaseXException(NO_MAINMEM);
+      case FULLTEXT               -> new FTBuilder(this);
       default                     -> throw Util.notExpected();
     };
     try {
@@ -98,12 +103,16 @@ public final class MemData extends Data {
 
   @Override
   public void dropIndex(final IndexType type) throws BaseXException {
-    switch(type) {
-      case TEXT, ATTRIBUTE, TOKEN -> { }
-      case FULLTEXT -> throw new BaseXException(NO_MAINMEM);
+    final ValueIndex index = switch(type) {
+      case TEXT, ATTRIBUTE, TOKEN -> null;
+      case FULLTEXT -> ftIndex;
       default -> throw Util.notExpected();
-    }
+    };
     set(type, null);
+    if(index != null) {
+      index.close();
+      if(!index.drop()) throw new BaseXException(INDEX_NOT_DROPPED_X, type);
+    }
   }
 
   /**
@@ -127,11 +136,40 @@ public final class MemData extends Data {
 
   @Override
   public void finishUpdate(final MainOptions opts) {
+    // OPTIMIZE ALL will close the database before this function is called
+    if(closed) return;
+
     for(final ValueIndex index : valueIndexes()) index.finishUpdate();
+    flush(opts.get(MainOptions.AUTOFLUSH));
   }
 
   @Override
-  public void flush(final boolean all) { }
+  public void flush(final boolean all) {
+    // the meta data is updated whenever a disk database writes it (DiskData.flush and write),
+    // except for the shared meta data of query fragments, which must not be modified
+    if(!all || meta.shared) return;
+    // flush the indexes first, as they may update the meta data
+    for(final ValueIndex index : valueIndexes()) index.flush(false);
+    // drop indexes that have been outdated by updates
+    for(final IndexType type : IndexType.VALUE_INDEXES) {
+      final Index index = index(type);
+      if(index != null && !meta.index(type)) {
+        set(type, null);
+        index.close();
+        index.drop();
+      }
+    }
+    if(!meta.dirty) return;
+    meta.size = nodes();
+    meta.lastid = lastid;
+    // instances without name are query fragments, which keep no statistics
+    if(!meta.name.isEmpty()) {
+      elemNames.finishStats();
+      attrNames.finishStats();
+      paths().finishStats();
+    }
+    meta.dirty = false;
+  }
 
   /**
    * Assigns an action that releases reserved memory when the instance is closed.
diff --git a/basex-core/src/main/java/org/basex/data/MemFiles.java b/basex-core/src/main/java/org/basex/data/MemFiles.java
new file mode 100644
index 0000000000000000000000000000000000000000..ddee4eaf307512246a357b39ca74ad73824accbc
--- /dev/null
+++ b/basex-core/src/main/java/org/basex/data/MemFiles.java
@@ -0,0 +1,448 @@
+package org.basex.data;
+
+import java.io.*;
+import java.nio.file.*;
+import java.util.*;
+import java.util.function.*;
+import java.util.regex.*;
+
+import org.basex.index.resource.*;
+import org.basex.io.*;
+import org.basex.io.out.DataOutput;
+import org.basex.io.random.*;
+import org.basex.query.*;
+import org.basex.util.*;
+import org.basex.util.list.*;
+
+/**
+ * Files of a main-memory database, organized like the files in the directory of a disk database.
+ * Paths are relative and separated by slashes. Directories exist as long as they contain files.
+ * As on disk, a directory has its own modification time, which changes whenever an entry is
+ * created in it, deleted from it or moved, and directories that have been emptied are deleted
+ * by {@link #discard}.
+ *
+ * @author BaseX Team, BSD License
+ */
+final class MemFiles extends DataFiles {
+  /** Files, sorted by their paths. */
+  private final TreeMap<String, MemFile> files = new TreeMap<>();
+  /** Modification times of the directories, sorted by their paths. */
+  private final TreeMap<String, Long> dirs = new TreeMap<>();
+
+  @Override
+  public String root() {
+    return "";
+  }
+
+  @Override
+  public String root(final ResourceType type) {
+    return type.dirName();
+  }
+
+  @Override
+  public String path(final String path, final ResourceType type) {
+    final String dir = type.dirPath(path);
+    return isDir(dir) ? dir : type.filePath(path);
+  }
+
+  @Override
+  public String file(final String path, final ResourceType type) {
+    return type.filePath(path);
+  }
+
+  @Override
+  public String target(final String path, final ResourceType type) {
+    return type.dirPath(path);
+  }
+
+  @Override
+  public String resolve(final String path, final ResourceType type) {
+    // paths are not resolved by a file system: reject paths that cannot be normalized
+    final String norm = MetaData.normPath(path);
+    return norm == null || norm.isEmpty() || Strings.endsWith(norm, '/') ? null :
+      type.filePath(norm);
+  }
+
+  @Override
+  public String child(final String dir, final String name) {
+    return dir.isEmpty() ? name : dir + '/' + name;
+  }
+
+  @Override
+  public synchronized boolean exists(final String path) {
+    return files.containsKey(path) || isDir(path);
+  }
+
+  @Override
+  public synchronized boolean isDir(final String path) {
+    final String prefix = prefix(path);
+    final String key = files.ceilingKey(prefix);
+    return key != null && key.startsWith(prefix);
+  }
+
+  @Override
+  public synchronized long length(final String path) {
+    final MemFile file = files.get(path);
+    return file != null ? file.length() : 0;
+  }
+
+  @Override
+  public synchronized long time(final String path) {
+    final MemFile file = files.get(path);
+    return file != null ? file.time() : 0;
+  }
+
+  @Override
+  public synchronized int files(final String path) {
+    return files.containsKey(path) ? 1 : below(path).size();
+  }
+
+  @Override
+  public synchronized void children(final String dir, final Visitor visitor) {
+    // the files of a directory are adjacent
+    final String prefix = prefix(dir);
+    final int pl = prefix.length();
+    String child = null;
+    for(final Map.Entry<String, MemFile> entry : below(dir).entrySet()) {
+      final String name = entry.getKey().substring(pl);
+      final MemFile file = entry.getValue();
+      final int slash = name.indexOf('/');
+      final String nm = slash == -1 ? null : name.substring(0, slash);
+      if(child != null && !child.equals(nm)) {
+        visitor.visit(child, true, 0, dirs.getOrDefault(prefix + child, 0L));
+        child = null;
+      }
+      if(nm == null) {
+        visitor.visit(name, false, file.length(), file.time());
+      } else {
+        child = nm;
+      }
+    }
+    if(child != null) visitor.visit(child, true, 0, dirs.getOrDefault(prefix + child, 0L));
+  }
+
+  @Override
+  public synchronized StringList descendants(final String dir) {
+    final StringList list = new StringList();
+    final int pl = prefix(dir).length();
+    for(final String key : below(dir).keySet()) list.add(key.substring(pl));
+    return list;
+  }
+
+  @Override
+  public synchronized IO io(final String path, final String name) throws IOException {
+    final MemFile file = files.get(path);
+    if(file == null) throw new NoSuchFileException(path);
+    return new IOMem(file, name);
+  }
+
+  @Override
+  public void write(final String path, final Writer writer) throws IOException, QueryException {
+    // the file is only added if it has been completely written
+    final MemFile file = new MemFile();
+    try(OutputStream out = file.outputStream()) {
+      writer.write(out);
+    }
+    synchronized(this) {
+      if(isDir(path)) delete(path);
+      put(path, file);
+    }
+  }
+
+  @Override
+  public void md(final String dir) {
+    // directories exist as long as they contain files
+  }
+
+  @Override
+  public synchronized void move(final String source, final String target, final boolean replace)
+      throws IOException {
+    if(source.equals(target)) return;
+    if(replace) delete(target);
+    else if(exists(target)) throw new FileAlreadyExistsException(target);
+    rename(source, target);
+  }
+
+  @Override
+  public void move(final DataFiles from, final String source, final String target)
+      throws IOException {
+    if(from instanceof final MemFiles mf && mf.isDir(source)) {
+      // as on disk, the moved files and directories keep their modification times
+      final Map<String, MemFile> moved = new LinkedHashMap<>();
+      final Map<String, Long> times = new LinkedHashMap<>();
+      mf.tree(source, moved, times);
+      final String trg = prefix(target);
+      synchronized(this) {
+        for(final String path : moved.keySet()) checkParents(trg + path);
+        insert(target, moved, times, System.currentTimeMillis());
+      }
+      from.delete(source);
+      return;
+    }
+    // the source must exist: a missing file is never added
+    if(!from.isFile(source)) throw new NoSuchFileException(source);
+    if(from instanceof final MemFiles mf) {
+      put(target, mf.get(source));
+    } else {
+      final MemFile file = new MemFile();
+      try(InputStream in = from.io(source, source).inputStream();
+          OutputStream out = file.outputStream()) {
+        in.transferTo(out);
+      }
+      put(target, file);
+    }
+    from.delete(source);
+  }
+
+  @Override
+  public synchronized void delete(final String path) {
+    final String pth = trim(path);
+    if(!exists(pth) && !dirs.containsKey(pth)) return;
+    if(files.remove(pth) == null) below(pth).clear();
+    clear(pth);
+    final String parent = parent(pth);
+    if(parent != null) dirs.put(parent, System.currentTimeMillis());
+  }
+
+  @Override
+  public synchronized void discard(final String path, final ResourceType type) {
+    // directories without files are listed nowhere; as on disk, deleting them changes their parents
+    final String root = root(type);
+    final long time = System.currentTimeMillis();
+    for(String dir = parent(trim(path)); dir != null && !dir.equals(root) && !isDir(dir) &&
+        dirs(dir).isEmpty() && dirs.remove(dir) != null; dir = parent(dir)) {
+      final String parent = parent(dir);
+      if(parent != null) dirs.put(parent, time);
+    }
+  }
+
+  @Override
+  public synchronized DataAccess access(final String path) throws IOException {
+    return new DataAccess(get(path, true));
+  }
+
+  @Override
+  public synchronized DataOutput output(final String path) throws IOException {
+    final MemFile file = new MemFile();
+    put(path, file);
+    return new DataOutput(file.outputStream());
+  }
+
+  @Override
+  public synchronized OutputStream append(final String path) {
+    return get(path, true).outputStream();
+  }
+
+  @Override
+  public synchronized void truncate(final String path, final long length) throws IOException {
+    get(path, true).length(length);
+  }
+
+  @Override
+  public synchronized void rename(final String source, final String target) throws IOException {
+    if(!exists(source)) throw new NoSuchFileException(source);
+    checkParents(target);
+    if(isDir(source) && (target.equals(source) || target.startsWith(prefix(source)))) {
+      throw new FileSystemException(source, target, "Directory cannot be moved into itself");
+    }
+    // as on disk, the moved file or directory keeps its time, and both parents are modified
+    final long now = System.currentTimeMillis();
+    final MemFile file = files.remove(source);
+    if(file != null) {
+      created(target, now);
+      files.put(target, file);
+    } else {
+      final Map<String, MemFile> moved = new LinkedHashMap<>();
+      final Map<String, Long> times = new LinkedHashMap<>();
+      tree(source, moved, times);
+      below(source).clear();
+      clear(source);
+      insert(target, moved, times, now);
+    }
+    final String parent = parent(source);
+    if(parent != null) dirs.put(parent, now);
+  }
+
+  @Override
+  public synchronized StringList names() {
+    final StringList list = new StringList();
+    for(final String path : files.keySet()) {
+      if(path.indexOf('/') == -1) list.add(path);
+    }
+    return list;
+  }
+
+  @Override
+  public synchronized boolean drop(final String pattern) {
+    // the name of an entry in the database directory is the first segment of a path
+    final Pattern p = Pattern.compile(pattern);
+    final Predicate<String> matches = path -> {
+      final int slash = path.indexOf('/');
+      return p.matcher(slash == -1 ? path : path.substring(0, slash)).matches();
+    };
+    files.keySet().removeIf(matches);
+    dirs.keySet().removeIf(matches);
+    return true;
+  }
+
+  /**
+   * Returns an existing file.
+   * @param path path
+   * @return file, or {@code null} if it does not exist
+   */
+  private synchronized MemFile get(final String path) {
+    return files.get(path);
+  }
+
+  /**
+   * Returns a file, which is created if it does not exist.
+   * @param path path
+   * @param create create a missing file
+   * @return file
+   */
+  private MemFile get(final String path, final boolean create) {
+    MemFile file = files.get(path);
+    if(file == null && create) {
+      created(path, System.currentTimeMillis());
+      file = new MemFile();
+      files.put(path, file);
+    }
+    return file;
+  }
+
+  /**
+   * Adds a file, replacing an existing file with the same path.
+   * @param path path
+   * @param file file
+   * @throws IOException if a parent of the path is a file
+   */
+  private synchronized void put(final String path, final MemFile file) throws IOException {
+    checkParents(path);
+    clear(path);
+    created(path, System.currentTimeMillis());
+    files.put(path, file);
+  }
+
+  /**
+   * Returns the files and the modification times of the directories of a directory.
+   * @param dir path to the directory
+   * @param moved map for the files, with paths relative to the directory
+   * @param times map for the times, with paths relative to the directory (empty for itself)
+   */
+  private synchronized void tree(final String dir, final Map<String, MemFile> moved,
+      final Map<String, Long> times) {
+    final String prefix = prefix(dir);
+    final int pl = prefix.length();
+    below(dir).forEach((path, file) -> moved.put(path.substring(pl), file));
+    final Long time = dirs.get(dir);
+    if(time != null) times.put("", time);
+    dirs(dir).forEach((path, tm) -> times.put(path.substring(pl), tm));
+  }
+
+  /**
+   * Adds the files and the directories of a moved directory: as on disk, the moved directories
+   * keep their modification times, and the parent directory of the target is modified.
+   * @param target path to the target directory
+   * @param moved files, with paths relative to the moved directory (see {@link #tree})
+   * @param times times, with paths relative to the moved directory (see {@link #tree})
+   * @param time time of the modification
+   */
+  private void insert(final String target, final Map<String, MemFile> moved,
+      final Map<String, Long> times, final long time) {
+    created(target, time);
+    dirs.put(target, time);
+    final String prefix = prefix(target);
+    moved.forEach((path, file) -> files.put(prefix + path, file));
+    times.forEach((path, tm) -> dirs.put(path.isEmpty() ? target : prefix + path, tm));
+  }
+
+  /**
+   * Records that an entry is created: as on disk, its parent directory is modified, and missing
+   * parent directories are created.
+   * @param path path of the entry
+   * @param time time of the modification
+   */
+  private void created(final String path, final long time) {
+    for(String dir = parent(path); dir != null; dir = parent(dir)) {
+      final boolean exists = dirs.containsKey(dir) || isDir(dir);
+      dirs.put(dir, time);
+      if(exists) break;
+    }
+  }
+
+  /**
+   * Removes the modification times of a directory and of the directories below it.
+   * @param path path to the directory
+   */
+  private void clear(final String path) {
+    dirs.remove(path);
+    dirs(path).clear();
+  }
+
+  /**
+   * Returns the modification times of the directories below a directory.
+   * @param path path to the directory
+   * @return view on the times
+   */
+  private SortedMap<String, Long> dirs(final String path) {
+    final String prefix = prefix(path);
+    return prefix.isEmpty() ? dirs : dirs.subMap(prefix, prefix + Character.MAX_VALUE);
+  }
+
+  /**
+   * Returns the path to the parent directory.
+   * @param path path
+   * @return parent, or {@code null} if the path has no parent directory
+   */
+  private static String parent(final String path) {
+    final int slash = path.lastIndexOf('/');
+    return slash == -1 ? null : path.substring(0, slash);
+  }
+
+  /**
+   * Removes trailing slashes.
+   * @param path path
+   * @return path without trailing slashes
+   */
+  private static String trim(final String path) {
+    int l = path.length();
+    while(l > 0 && path.charAt(l - 1) == '/') l--;
+    return path.substring(0, l);
+  }
+
+  /**
+   * Checks that no parent of the specified path is a file. The same exceptions are raised as on
+   * disk, where the missing parent directories are created: if the parent directory is a file, it
+   * already exists; otherwise, the path one level below the file is not a directory.
+   * @param path path
+   * @throws IOException I/O exception
+   */
+  private void checkParents(final String path) throws IOException {
+    for(int s = path.indexOf('/'); s != -1; s = path.indexOf('/', s + 1)) {
+      final String parent = path.substring(0, s);
+      if(!files.containsKey(parent)) continue;
+      final int n = path.indexOf('/', s + 1);
+      if(n == -1) throw new FileAlreadyExistsException(parent);
+      throw new FileSystemException(path.substring(0, n), null, "Not a directory");
+    }
+  }
+
+  /**
+   * Returns the files below the specified directory.
+   * @param path path to the directory
+   * @return view on the files
+   */
+  private SortedMap<String, MemFile> below(final String path) {
+    final String prefix = prefix(path);
+    return prefix.isEmpty() ? files : files.subMap(prefix, prefix + Character.MAX_VALUE);
+  }
+
+  /**
+   * Returns the prefix of the files below a directory.
+   * @param path path to the directory
+   * @return prefix
+   */
+  private static String prefix(final String path) {
+    return path.isEmpty() || path.endsWith("/") ? path : path + '/';
+  }
+}
diff --git a/basex-core/src/main/java/org/basex/data/MetaData.java b/basex-core/src/main/java/org/basex/data/MetaData.java
index 716c7781361c83c5d2c1bf1e17386eb1559e1c66..7c5a3fb49f00d14bd0062fbbc81cf89b9fe73a64 100644
--- a/basex-core/src/main/java/org/basex/data/MetaData.java
+++ b/basex-core/src/main/java/org/basex/data/MetaData.java
@@ -10,12 +10,12 @@ import java.util.*;
 
 import org.basex.build.*;
 import org.basex.core.*;
-import org.basex.core.cmd.*;
 import org.basex.index.*;
 import org.basex.index.resource.*;
 import org.basex.io.*;
 import org.basex.io.in.DataInput;
 import org.basex.io.out.DataOutput;
+import org.basex.io.random.*;
 import org.basex.util.*;
 import org.basex.util.ft.*;
 import org.basex.util.list.*;
@@ -132,6 +132,8 @@ public final class MetaData {
 
   /** Database directory. Set to {@code null} if database is in main memory. */
   private final IOFile dir;
+  /** Files of the database. */
+  private final DataFiles files;
   /** Flag for out-of-date indexes. */
   private boolean oldindex;
   /** Serialized XML parsing options (main-memory instances). */
@@ -162,6 +164,7 @@ public final class MetaData {
   public MetaData(final MetaData meta) {
     name = meta.name;
     dir = meta.dir;
+    files = meta.files;
     original = meta.original;
     inputsize = meta.inputsize;
     time = meta.time;
@@ -219,6 +222,7 @@ public final class MetaData {
   private MetaData(final String name, final IOFile dir, final MainOptions options) {
     this.name = name;
     this.dir = dir;
+    files = DataFiles.get(dir);
     createtext = options.get(MainOptions.TEXTINDEX);
     createattr = options.get(MainOptions.ATTRINDEX);
     createtoken = options.get(MainOptions.TOKENINDEX);
@@ -329,7 +333,7 @@ public final class MetaData {
    * @return number of resources
    */
   public int resources(final ResourceType type) {
-    return dir != null ? dir(type).files() : 0;
+    return files.files(files.root(type));
   }
 
   /**
@@ -337,17 +341,19 @@ public final class MetaData {
    * @return statistics
    */
   public DiskStats diskStats() {
+    // main-memory database: no disk size
+    if(dir == null) return new DiskStats(resources(ResourceType.BINARY),
+        resources(ResourceType.VALUE), 0);
+
     // number of binaries, number of values, disk size
     final long[] stats = new long[3];
-    if(dir != null) {
-      final Path binaries = dir(ResourceType.BINARY).file().toPath();
-      final Path values = dir(ResourceType.VALUE).file().toPath();
-      dir.walk(null, (path, attrs) -> {
-        if(path.startsWith(binaries)) stats[0]++;
-        else if(path.startsWith(values)) stats[1]++;
-        stats[2] += attrs.size();
-      });
-    }
+    final Path binaries = dir(ResourceType.BINARY).file().toPath();
+    final Path values = dir(ResourceType.VALUE).file().toPath();
+    dir.walk(null, (path, attrs) -> {
+      if(path.startsWith(binaries)) stats[0]++;
+      else if(path.startsWith(values)) stats[1]++;
+      stats[2] += attrs.size();
+    });
     return new DiskStats((int) stats[0], (int) stats[1], stats[2]);
   }
 
@@ -367,6 +373,14 @@ public final class MetaData {
     return dir != null ? dir.timeStamp() : 0;
   }
 
+  /**
+   * Returns the files of the database.
+   * @return files
+   */
+  public DataFiles files() {
+    return files;
+  }
+
   /**
    * Returns a database file for the specified filename.
    * Should only be called if database is disk-based.
@@ -386,20 +400,6 @@ public final class MetaData {
     return dir == null ? null : type.dir(dir);
   }
 
-  /**
-   * Returns the resource with the specified path.
-   * @param path internal file path
-   * @param type resource type
-   * @return path, or {@code null} if this is a main-memory database
-   */
-  public IOFile file(final String path, final ResourceType type) {
-    if(dir != null) {
-      final IOFile bin = dir(type), file = new IOFile(bin, path);
-      return file.isDir() ? file : type.filePath(bin, path);
-    }
-    return null;
-  }
-
   /**
    * Returns a file that indicates ongoing updates.
    * @return updating file
@@ -410,12 +410,142 @@ public final class MetaData {
 
   /**
    * Drops the specified database files.
-   * Should only be called if database is disk-based.
    * @param pattern file pattern
    * @return result of check
    */
   public synchronized boolean drop(final String pattern) {
-    return dir != null && DropDB.drop(dir, pattern + IO.BASEXSUFFIX);
+    return files.drop(pattern + IO.BASEXSUFFIX);
+  }
+
+  // DATABASE FILES ===============================================================================
+
+  /**
+   * Returns the path to a database file.
+   * @param filename filename
+   * @return path
+   */
+  private String path(final String filename) {
+    return files.child(files.root(), filename + IO.BASEXSUFFIX);
+  }
+
+  /**
+   * Returns positional access to a database file, which is created if it does not exist.
+   * @param filename filename
+   * @return access
+   * @throws IOException I/O exception
+   */
+  public DataAccess access(final String filename) throws IOException {
+    return files.access(path(filename));
+  }
+
+  /**
+   * Returns an output for writing a database file. An existing file is replaced.
+   * @param filename filename
+   * @return output
+   * @throws IOException I/O exception
+   */
+  public DataOutput output(final String filename) throws IOException {
+    return files.output(path(filename));
+  }
+
+  /**
+   * Returns an output stream that appends bytes to a database file.
+   * @param filename filename
+   * @return output stream
+   * @throws IOException I/O exception
+   */
+  public OutputStream append(final String filename) throws IOException {
+    return files.append(path(filename));
+  }
+
+  /**
+   * Returns an input for reading an existing database file.
+   * @param filename filename
+   * @return input
+   * @throws IOException I/O exception
+   */
+  public DataInput input(final String filename) throws IOException {
+    return files.input(path(filename));
+  }
+
+  /**
+   * Returns the contents of a database file.
+   * @param filename filename
+   * @return contents (empty if the file does not exist)
+   * @throws IOException I/O exception
+   */
+  public byte[] read(final String filename) throws IOException {
+    return files.read(path(filename));
+  }
+
+  /**
+   * Checks if a database file exists.
+   * @param filename filename
+   * @return result of check
+   */
+  public boolean exists(final String filename) {
+    return files.exists(path(filename));
+  }
+
+  /**
+   * Returns the length of a database file.
+   * @param filename filename
+   * @return length ({@code 0} if the file does not exist)
+   */
+  public long length(final String filename) {
+    return files.length(path(filename));
+  }
+
+  /**
+   * Truncates a database file.
+   * @param filename filename
+   * @param length new length
+   * @throws IOException I/O exception
+   */
+  public void truncate(final String filename, final long length) throws IOException {
+    files.truncate(path(filename), length);
+  }
+
+  /**
+   * Deletes a database file.
+   * @param filename filename
+   */
+  public void delete(final String filename) {
+    files.delete(path(filename));
+  }
+
+  /**
+   * Renames a database file. An existing target file is replaced.
+   * @param source filename of the source
+   * @param target filename of the target
+   * @throws IOException I/O exception
+   */
+  public void rename(final String source, final String target) throws IOException {
+    files.rename(path(source), path(target));
+  }
+
+  /**
+   * Copies a database file of another database. An existing file is replaced.
+   * @param from meta data of the other database
+   * @param filename filename
+   * @throws IOException I/O exception
+   */
+  public void copy(final MetaData from, final String filename) throws IOException {
+    files.copy(from.files, from.path(filename), path(filename));
+  }
+
+  /**
+   * Returns the filenames of all database files.
+   * @return filenames
+   */
+  public StringList filenames() {
+    final StringList list = new StringList();
+    for(final String name : files.names()) {
+      if(name.endsWith(IO.BASEXSUFFIX)) {
+        list.add(name.substring(0, name.length() - IO.BASEXSUFFIX.length()));
+      }
+    }
+    return list;
   }
 
   /**
diff --git a/basex-core/src/main/java/org/basex/gui/dialog/DialogProps.java b/basex-core/src/main/java/org/basex/gui/dialog/DialogProps.java
index 2591d0f7d90a625285c1b1c5bfc7e333679fbcbb..b8681ddaaef4c7a8e31a973648ed3ac8e06fa974 100644
--- a/basex-core/src/main/java/org/basex/gui/dialog/DialogProps.java
+++ b/basex-core/src/main/java/org/basex/gui/dialog/DialogProps.java
@@ -250,9 +250,8 @@ public final class DialogProps extends BaseXDialog {
     for(final BaseXButton button : buttons) {
       if(button != null) button.setEnabled(idle);
     }
-    buttons[IndexType.FULLTEXT.ordinal()].setEnabled(idle && !data.inMemory());
     optimize.setEnabled(idle && !data.meta.uptodate);
-    optimizeAll.setEnabled(idle && !data.inMemory());
+    optimizeAll.setEnabled(idle);
   }
 
   /**
diff --git a/basex-core/src/main/java/org/basex/index/IndexBuffer.java b/basex-core/src/main/java/org/basex/index/IndexBuffer.java
index ae27629bcad0f29fac64654b3184c9a3d7805fe0..bcea3d98c772102f636a21e5c7d81a2340213ff9 100644
--- a/basex-core/src/main/java/org/basex/index/IndexBuffer.java
+++ b/basex-core/src/main/java/org/basex/index/IndexBuffer.java
@@ -1,12 +1,9 @@
 package org.basex.index;
 
-import static org.basex.util.Token.*;
-
 import java.io.*;
 import java.util.*;
 
 import org.basex.data.*;
-import org.basex.io.*;
 import org.basex.io.out.*;
 import org.basex.io.out.DataOutput;
 import org.basex.util.*;
@@ -23,8 +20,8 @@ import org.basex.util.list.*;
 public class IndexBuffer {
   /** Data reference. */
   private final Data data;
-  /** Log file. */
-  private final IOFile file;
+  /** Name of the log file. */
+  private final String file;
   /** References per key length (the last entry for longer keys): key, [id, pos, generation]*. */
   private final TokenObjectMap<IntList>[] keys;
   /** Current generation of each unit. */
@@ -41,24 +38,22 @@ public class IndexBuffer {
   /**
    * Constructor.
    * @param data data reference
-   * @param file log file
+   * @param file name of the log file
    * @param committed committed length of the log ({@code -1} if unknown)
    * @param refs number of references in the committed log
    * @throws IOException I/O exception
    */
   @SuppressWarnings("unchecked")
-  public IndexBuffer(final Data data, final IOFile file, final long committed, final int refs)
+  public IndexBuffer(final Data data, final String file, final long committed, final int refs)
       throws IOException {
     this.data = data;
     this.file = file;
     keys = new TokenObjectMap[data.meta.maxlen + 2];
-    final long fl = file.length();
+    final long fl = data.meta.length(file);
     if(committed >= 0 && fl >= committed) {
       // records written after the last commit are discarded, the log is replayed on demand
       if(fl > committed) {
-        try(RandomAccessFile raf = new RandomAccessFile(file.file(), "rw")) {
-          raf.setLength(committed);
-        }
+        data.meta.truncate(file, committed);
       }
       length = committed;
       appended = refs;
@@ -79,7 +74,7 @@ public class IndexBuffer {
     final int ts = toks.size();
     if(loaded) index(id, toks, poss);
     else appended += ts;
-    if(log == null) log = new DataOutput(BufferOutput.get(file.outputStream(true)));
+    if(log == null) log = new DataOutput(BufferOutput.get(data.meta.append(file)));
     length += log.writeNum(id) + log.writeNum(ts);
     for(int t = 0; t < ts; t++) {
       length += log.writeToken(toks.get(t)) + log.writeNum(poss.get(t));
@@ -138,7 +133,7 @@ public class IndexBuffer {
     if(log != null) log.flush();
     appended = 0;
     length = 0;
-    final byte[] bytes = file.exists() ? file.read() : EMPTY;
+    final byte[] bytes = data.meta.read(file);
     final int bl = bytes.length;
     final TokenList toks = new TokenList();
     final IntList poss = new IntList();
@@ -170,7 +165,7 @@ public class IndexBuffer {
       index(id, toks, poss);
       end = p;
     }
-    if(end < bl) file.write(Arrays.copyOf(bytes, end));
+    if(end < bl) data.meta.truncate(file, end);
     length = end;
     loaded = true;
   }
@@ -367,7 +362,7 @@ public class IndexBuffer {
     length = 0;
     loaded = true;
     close();
-    file.delete();
+    data.meta.delete(file);
   }
 
   /**
diff --git a/basex-core/src/main/java/org/basex/index/IndexSegment.java b/basex-core/src/main/java/org/basex/index/IndexSegment.java
index c7be27f823f7ce3dadd3aacc512f7c4aea6d5aba..95ca19a713856ac5a2755bdf0a5fff1c895d1ace 100644
--- a/basex-core/src/main/java/org/basex/index/IndexSegment.java
+++ b/basex-core/src/main/java/org/basex/index/IndexSegment.java
@@ -4,7 +4,6 @@ import java.io.*;
 import java.util.*;
 
 import org.basex.data.*;
-import org.basex.io.*;
 import org.basex.io.in.DataInput;
 import org.basex.io.out.DataOutput;
 import org.basex.util.hash.*;
@@ -39,10 +38,9 @@ public abstract class IndexSegment {
     this.data = data;
     this.number = number;
     this.prefix = prefix;
-    final IOFile file = data.meta.dbFile(prefix + 's');
-    if(file.exists()) {
+    if(data.meta.exists(prefix + 's')) {
       superseded = new IntSet();
-      try(DataInput in = new DataInput(file)) {
+      try(DataInput in = data.meta.input(prefix + 's')) {
         for(final int id : in.readNums()) superseded.add(id);
       }
     } else {
@@ -61,7 +59,7 @@ public abstract class IndexSegment {
       throws IOException {
     if(ids.length == 0) return;
     Arrays.sort(ids);
-    try(DataOutput out = new DataOutput(data.meta.dbFile(prefix + 's'))) {
+    try(DataOutput out = data.meta.output(prefix + 's')) {
       out.writeNums(ids);
     }
   }
diff --git a/basex-core/src/main/java/org/basex/index/SegmentedIndex.java b/basex-core/src/main/java/org/basex/index/SegmentedIndex.java
index 5d3494065f32b5e3b54ca56225a4778014419713..bada48522c913aa6dd10668876290eeff5111f36 100644
--- a/basex-core/src/main/java/org/basex/index/SegmentedIndex.java
+++ b/basex-core/src/main/java/org/basex/index/SegmentedIndex.java
@@ -12,7 +12,6 @@ import org.basex.data.*;
 import org.basex.index.query.*;
 import org.basex.index.stats.*;
 import org.basex.index.value.*;
-import org.basex.io.*;
 import org.basex.util.*;
 import org.basex.util.hash.*;
 import org.basex.util.list.*;
@@ -332,13 +331,13 @@ public abstract class SegmentedIndex extends ValueIndex {
   protected final void orphans(final String base, final String suffixes, final String tmp,
       final int[] numbers) {
     final Pattern pattern = Pattern.compile(Pattern.quote(base) + "(?:(\\d+)[" + suffixes +
-        "]|tmp\\d+[" + tmp + "])" + Pattern.quote(IO.BASEXSUFFIX));
-    for(final IOFile file : data.meta.dbFile(base).parent().children()) {
-      final Matcher m = pattern.matcher(file.name());
+        "]|tmp\\d+[" + tmp + "])");
+    for(final String file : data.meta.filenames()) {
+      final Matcher m = pattern.matcher(file);
       if(!m.matches()) continue;
       final String number = m.group(1);
       if(number == null || numbers == null ||
-          Arrays.stream(numbers).noneMatch(n -> n == Strings.toInt(number))) file.delete();
+          Arrays.stream(numbers).noneMatch(n -> n == Strings.toInt(number))) data.meta.delete(file);
     }
   }
 
@@ -518,8 +517,7 @@ public abstract class SegmentedIndex extends ValueIndex {
   protected final void rename(final String from, final String to, final String suffixes)
       throws IOException {
     for(final char c : suffixes.toCharArray()) {
-      final IOFile file = data.meta.dbFile(from + c);
-      if(file.exists()) file.moveTo(data.meta.dbFile(to + c), true);
+      if(data.meta.exists(from + c)) data.meta.rename(from + c, to + c);
     }
   }
 
diff --git a/basex-core/src/main/java/org/basex/index/ft/FTBuffer.java b/basex-core/src/main/java/org/basex/index/ft/FTBuffer.java
index 62540f20f875f6f6834ac2e321e249b62b74cb89..50d5ea89d2a518a605002ed4dc1d898ce0908ce8 100644
--- a/basex-core/src/main/java/org/basex/index/ft/FTBuffer.java
+++ b/basex-core/src/main/java/org/basex/index/ft/FTBuffer.java
@@ -28,7 +28,7 @@ final class FTBuffer extends IndexBuffer implements FTSource {
    * @throws IOException I/O exception
    */
   FTBuffer(final Data data, final long committed, final int refs) throws IOException {
-    super(data, data.meta.dbFile(FTIndex.LOG), committed, refs);
+    super(data, FTIndex.LOG, committed, refs);
   }
 
   @Override
diff --git a/basex-core/src/main/java/org/basex/index/ft/FTList.java b/basex-core/src/main/java/org/basex/index/ft/FTList.java
index 3db2d43454a2a8d4be242bf1c86c7072454646c8..f858fd683d5b4b859049f1ee697e1e1117d3a78a 100644
--- a/basex-core/src/main/java/org/basex/index/ft/FTList.java
+++ b/basex-core/src/main/java/org/basex/index/ft/FTList.java
@@ -51,8 +51,8 @@ final class FTList implements SegmentReader {
    * @throws IOException I/O exception
    */
   FTList(final Data data, final String prefix) throws IOException {
-    str = new DataAccess(data.meta.dbFile(prefix + 'y'));
-    dat = new DataAccess(data.meta.dbFile(prefix + 'z'));
+    str = data.meta.access(prefix + 'y');
+    dat = data.meta.access(prefix + 'z');
     tp = FTSegment.positions(data, prefix, str.length());
     next();
   }
diff --git a/basex-core/src/main/java/org/basex/index/ft/FTSegment.java b/basex-core/src/main/java/org/basex/index/ft/FTSegment.java
index 75201b6ef2b2e5e9bc41bf968c96b6b729f00d4d..da7c41d7fcb3f251eb35de791bb92229baf3d507 100644
--- a/basex-core/src/main/java/org/basex/index/ft/FTSegment.java
+++ b/basex-core/src/main/java/org/basex/index/ft/FTSegment.java
@@ -49,8 +49,8 @@ final class FTSegment extends IndexSegment implements FTSource {
   FTSegment(final Data data, final int number, final IndexBuffer buffer) throws IOException {
     super(data, number, FTIndex.segment(number));
     this.buffer = buffer;
-    dataY = new DataAccess(data.meta.dbFile(prefix + 'y'));
-    dataZ = new DataAccess(data.meta.dbFile(prefix + 'z'));
+    dataY = data.meta.access(prefix + 'y');
+    dataZ = data.meta.access(prefix + 'z');
     positions = positions(data, prefix, dataY.length());
   }
 
@@ -67,7 +67,7 @@ final class FTSegment extends IndexSegment implements FTSource {
       throws IOException {
     final int[] positions = new int[data.meta.maxlen + 3];
     Arrays.fill(positions, -1);
-    try(DataAccess dataX = new DataAccess(data.meta.dbFile(prefix + 'x'))) {
+    try(DataAccess dataX = data.meta.access(prefix + 'x')) {
       for(int is = dataX.readNum(); --is >= 0;) {
         final int p = dataX.readNum();
         positions[p] = dataX.read4();
@@ -292,7 +292,7 @@ final class FTSegment extends IndexSegment implements FTSource {
 
   @Override
   public long length() {
-    return data.meta.dbFile(prefix + 'x').length() + dataY.length() + dataZ.length();
+    return data.meta.length(prefix + 'x') + dataY.length() + dataZ.length();
   }
 
   @Override
diff --git a/basex-core/src/main/java/org/basex/index/ft/FTSegmentWriter.java b/basex-core/src/main/java/org/basex/index/ft/FTSegmentWriter.java
index 35ac8b9330474b77a8862dac85ed1e71fc9eeaf6..311b32b14ede89674882a85358ac339d8100d988 100644
--- a/basex-core/src/main/java/org/basex/index/ft/FTSegmentWriter.java
+++ b/basex-core/src/main/java/org/basex/index/ft/FTSegmentWriter.java
@@ -37,7 +37,7 @@ final class FTSegmentWriter implements SegmentWriter {
     final DataOutput[] outs = new DataOutput[3];
     try {
       for(int o = 0; o < 3; o++) {
-        outs[o] = new DataOutput(data.meta.dbFile(prefix + FTIndex.FILES.charAt(o)));
+        outs[o] = data.meta.output(prefix + FTIndex.FILES.charAt(o));
       }
     } catch(final IOException ex) {
       for(final DataOutput out : outs) {
diff --git a/basex-core/src/main/java/org/basex/index/name/Names.java b/basex-core/src/main/java/org/basex/index/name/Names.java
index 2120fed3c7d439f9e29621d1b3de8e1ede8f14ee..e6d6a43da79b39da4b959a822135c8ff2457335a 100644
--- a/basex-core/src/main/java/org/basex/index/name/Names.java
+++ b/basex-core/src/main/java/org/basex/index/name/Names.java
@@ -94,6 +94,14 @@ public final class Names extends TokenSet implements Index {
     return s;
   }
 
+  /**
+   * Finalizes the statistics of all names, as when the index is written.
+   * Names that have none, such as names added by updates, get empty statistics.
+   */
+  public void finishStats() {
+    for(int i = 1; i < size; i++) createStats(i).finish();
+  }
+
   @Override
   public void write(final DataOutput out) throws IOException {
     super.write(out);
diff --git a/basex-core/src/main/java/org/basex/index/path/PathIndex.java b/basex-core/src/main/java/org/basex/index/path/PathIndex.java
index 5ab607d0333683c1497a17bb85272ecfb854de3a..698a340abb5d2bcc1ef11f923a16ae3aa02b96a1 100644
--- a/basex-core/src/main/java/org/basex/index/path/PathIndex.java
+++ b/basex-core/src/main/java/org/basex/index/path/PathIndex.java
@@ -78,6 +78,15 @@ public final class PathIndex implements Index {
     root.finish(meta, elemNames);
   }
 
+  /**
+   * Finalizes the statistics of all paths, as when the index is written.
+   */
+  public void finishStats() {
+    final ArrayList<PathNode> nodes = new ArrayList<>();
+    root.addDesc(nodes, -1);
+    for(final PathNode node : nodes) node.stats.finish();
+  }
+
   /**
    * Sets the data reference.
    * @param dt reference
diff --git a/basex-core/src/main/java/org/basex/index/resource/Binaries.java b/basex-core/src/main/java/org/basex/index/resource/Binaries.java
index 4958ef7a6b555b6261c87f37f178af81a19e4428..f0c3d80a653ddc0702525e955b5431936ce721ae 100644
--- a/basex-core/src/main/java/org/basex/index/resource/Binaries.java
+++ b/basex-core/src/main/java/org/basex/index/resource/Binaries.java
@@ -3,7 +3,6 @@ package org.basex.index.resource;
 import static org.basex.util.Token.*;
 
 import org.basex.data.*;
-import org.basex.io.*;
 import org.basex.util.*;
 import org.basex.util.hash.*;
 import org.basex.util.list.*;
@@ -28,14 +27,15 @@ final class Binaries {
   static StringList paths(final Data data, final String path, final ResourceType type) {
     final StringList paths = new StringList();
     String norm = MetaData.normPath(path);
-    if(norm != null && !data.inMemory()) {
-      final IOFile bin = data.meta.dir(type), root = new IOFile(bin, norm);
-      if(root.isDir()) {
+    if(norm != null) {
+      final DataFiles files = data.meta.files();
+      final String root = files.target(norm, type);
+      if(files.isDir(root)) {
         if(!(norm.isEmpty() || norm.endsWith("/"))) norm += '/';
-        for(final String relative : root.descendants()) {
+        for(final String relative : files.descendants(root)) {
           paths.add(type.dbPath(norm + relative));
         }
-      } else if(type.filePath(bin, norm).exists()) {
+      } else if(files.exists(files.file(norm, type))) {
         paths.add(norm);
       }
     }
@@ -52,16 +52,12 @@ final class Binaries {
   static void children(final Data data, final String path, final boolean dir,
       final TokenObjectMap<ResourceType> map) {
 
+    final DataFiles files = data.meta.files();
     for(final ResourceType type : Resources.BINARIES) {
-      final IOFile bin = data.meta.file(path, type);
-      if(bin != null) {
-        final boolean value = type == ResourceType.VALUE;
-        bin.children((fn, attrs) -> {
-          if(dir == attrs.isDirectory()) {
-            map.put(token(value && !dir ? type.dbPath(fn) : fn), type);
-          }
-        });
-      }
+      final boolean value = type == ResourceType.VALUE;
+      files.children(files.path(path, type), (fn, d, size, time) -> {
+        if(dir == d) map.put(token(value && !dir ? type.dbPath(fn) : fn), type);
+      });
     }
   }
 
@@ -73,7 +69,7 @@ final class Binaries {
    * @return result of check
    */
   static boolean isDir(final Data data, final String path, final ResourceType type) {
-    final IOFile bin = data.meta.file(path, type);
-    return bin != null && bin.isDir();
+    final DataFiles files = data.meta.files();
+    return files.isDir(files.path(path, type));
   }
 }
diff --git a/basex-core/src/main/java/org/basex/index/resource/ResourceType.java b/basex-core/src/main/java/org/basex/index/resource/ResourceType.java
index 0ba64d1787127933d0acf42456725716e87ec22e..91ceac5dae4bd1235ea731098551f184afd8b85b 100644
--- a/basex-core/src/main/java/org/basex/index/resource/ResourceType.java
+++ b/basex-core/src/main/java/org/basex/index/resource/ResourceType.java
@@ -14,7 +14,7 @@ public enum ResourceType {
   /** XML document. */
   XML {
     @Override
-    public IOFile dir(final IOFile dbpath) {
+    public String dirName() {
       return null;
     }
 
@@ -28,8 +28,8 @@ public enum ResourceType {
   /** Binary resource. */
   BINARY {
     @Override
-    public IOFile dir(final IOFile dbpath) {
-      return new IOFile(dbpath, "raw");
+    public String dirName() {
+      return "raw";
     }
 
     @Override
@@ -41,8 +41,8 @@ public enum ResourceType {
   /** Value resource. */
   VALUE {
     @Override
-    public IOFile dir(final IOFile dbpath) {
-      return new IOFile(dbpath, "values");
+    public String dirName() {
+      return "values";
     }
 
     @Override
@@ -56,17 +56,26 @@ public enum ResourceType {
     }
 
     @Override
-    public IOFile filePath(final IOFile root, final String path) {
-      return new IOFile(root, path + IO.BASEXSUFFIX);
+    public String fileName(final String path) {
+      return path + IO.BASEXSUFFIX;
     }
   };
 
+  /**
+   * Returns the name of the directory in which resources are stored.
+   * @return name, or {@code null} for XML documents
+   */
+  public abstract String dirName();
+
   /**
    * Returns directory in which resources are stored.
    * @param dbpath path to database directory
    * @return directory or {@code null} for XML documents
    */
-  public abstract IOFile dir(IOFile dbpath);
+  public final IOFile dir(final IOFile dbpath) {
+    final String name = dirName();
+    return name != null ? new IOFile(dbpath, name) : null;
+  }
 
   /**
    * Returns the database path to a resource.
@@ -83,8 +92,46 @@ public enum ResourceType {
    * @param path original file path
    * @return path
    */
-  public IOFile filePath(final IOFile root, final String path) {
-    return new IOFile(root, path);
+  public final IOFile filePath(final IOFile root, final String path) {
+    return new IOFile(root, fileName(path));
+  }
+
+  /**
+   * Returns the path to a resource or directory of a main-memory database.
+   * @param path original file path
+   * @return path, relative to the database
+   */
+  public final String dirPath(final String path) {
+    return path.isEmpty() ? dirName() : trim(dirName() + '/' + path);
+  }
+
+  /**
+   * Returns the path to the file of a resource of a main-memory database.
+   * @param path original file path
+   * @return path, relative to the database
+   */
+  public final String filePath(final String path) {
+    return trim(dirName() + '/' + fileName(path));
+  }
+
+  /**
+   * Removes trailing slashes, as done for the file paths of disk-based databases.
+   * @param path path
+   * @return path without trailing slashes
+   */
+  private static String trim(final String path) {
+    int l = path.length();
+    while(l > 0 && path.charAt(l - 1) == '/') l--;
+    return path.substring(0, l);
+  }
+
+  /**
+   * Returns the name of the file of a resource, relative to the resource directory.
+   * @param path original file path
+   * @return file name
+   */
+  public String fileName(final String path) {
+    return path;
   }
 
   /**
diff --git a/basex-core/src/main/java/org/basex/index/resource/Resources.java b/basex-core/src/main/java/org/basex/index/resource/Resources.java
index 9f62a0c1e0f2d70507dcb6f9fd08d113f4a8640d..e67941be6560a4d6e71e023cae66a7aa106a2609 100644
--- a/basex-core/src/main/java/org/basex/index/resource/Resources.java
+++ b/basex-core/src/main/java/org/basex/index/resource/Resources.java
@@ -133,14 +133,28 @@ public final class Resources {
   }
 
   /**
-   * Returns the file of an existing file resource.
+   * Checks if a file resource exists.
    * @param path path
    * @param type resource type
-   * @return file, or {@code null} if no file exists at the specified path
+   * @return result of check
+   */
+  public boolean exists(final String path, final ResourceType type) {
+    final DataFiles files = data.meta.files();
+    return files.isFile(files.path(path, type));
+  }
+
+  /**
+   * Returns the contents of an existing file resource.
+   * @param path path
+   * @param type resource type
+   * @return file on disk, contents of a main-memory database,
+   *   or {@code null} if no file exists at the specified path
+   * @throws IOException I/O exception
    */
-  public IOFile file(final String path, final ResourceType type) {
-    final IOFile file = data.meta.file(path, type);
-    return file != null && file.exists() && !file.isDir() ? file : null;
+  public IO io(final String path, final ResourceType type) throws IOException {
+    final DataFiles files = data.meta.files();
+    final String file = files.path(path, type);
+    return files.isFile(file) ? files.io(file, path) : null;
   }
 
   /**
@@ -151,7 +165,7 @@ public final class Resources {
   public int files(final String path) {
     int files = 0;
     for(final ResourceType type : BINARIES) {
-      if(file(path, type) != null) files++;
+      if(exists(path, type)) files++;
     }
     return files;
   }
@@ -162,10 +176,11 @@ public final class Resources {
    * @param type resource type
    */
   public void delete(final String path, final ResourceType type) {
-    final IOFile file = file(path, type);
-    if(file != null) {
-      file.delete();
-      file.parent().deleteEmpty(data.meta.dir(type));
+    final DataFiles files = data.meta.files();
+    final String file = files.path(path, type);
+    if(files.isFile(file)) {
+      files.delete(file);
+      files.discard(file, type);
     }
   }
 
diff --git a/basex-core/src/main/java/org/basex/index/stats/Stats.java b/basex-core/src/main/java/org/basex/index/stats/Stats.java
index e418e0a44cd0d28420506ce898d82796e99d8766..818bdd146d709031b48723b60b96e57643d1b403 100644
--- a/basex-core/src/main/java/org/basex/index/stats/Stats.java
+++ b/basex-core/src/main/java/org/basex/index/stats/Stats.java
@@ -72,16 +72,7 @@ public final class Stats {
    * @throws IOException I/O exception
    */
   public void write(final DataOutput out) throws IOException {
-    // finalize statistics: switch to category type if map with distinct values exists
-    if(values != null) {
-      if(values.isEmpty()) {
-        values = null;
-      } else if(!isCategory(type)) {
-        type = type == INTEGER ? INTEGER_CATEGORY :
-               type == DOUBLE ? DOUBLE_CATEGORY : STRING_CATEGORY;
-      }
-    }
-
+    finish();
     out.writeNum(type);
     if(isNumeric(type)) {
       out.writeDouble(min);
@@ -97,6 +88,20 @@ public final class Stats {
     out.writeDouble(0);
   }
 
+  /**
+   * Finalizes the statistics: switches to the category type if a map with distinct values exists.
+   */
+  public void finish() {
+    if(values != null) {
+      if(values.isEmpty()) {
+        values = null;
+      } else if(!isCategory(type)) {
+        type = type == INTEGER ? INTEGER_CATEGORY :
+               type == DOUBLE ? DOUBLE_CATEGORY : STRING_CATEGORY;
+      }
+    }
+  }
+
   /**
    * Adds a value. All values are first treated as integer values. If a value cannot be converted
    * to an integer, it is treated as double value. If conversion fails again, it is handled as
diff --git a/basex-core/src/main/java/org/basex/index/thes/ThesIndex.java b/basex-core/src/main/java/org/basex/index/thes/ThesIndex.java
index cb4a4adcd2d0a0b1372acc54a590e76e75272f26..9d37399e4dd8dc7d6f8b0f5497c778845728bf5b 100644
--- a/basex-core/src/main/java/org/basex/index/thes/ThesIndex.java
+++ b/basex-core/src/main/java/org/basex/index/thes/ThesIndex.java
@@ -8,7 +8,6 @@ import java.io.*;
 import java.util.*;
 
 import org.basex.data.*;
-import org.basex.io.*;
 import org.basex.io.in.DataInput;
 import org.basex.io.out.DataOutput;
 import org.basex.io.random.*;
@@ -59,11 +58,10 @@ public final class ThesIndex implements ThesSource, Closeable {
   public ThesIndex(final Data data) throws IOException {
     final MetaData meta = data.meta;
     // indexes of other formats are ignored
-    final IOFile file = meta.dbFile(DATATHS + 'r');
-    current = file.exists() && startsWith(file.read(), FORMAT);
+    current = startsWith(meta.read(DATATHS + 'r'), FORMAT);
     if(!current) return;
 
-    try(DataInput in = new DataInput(file)) {
+    try(DataInput in = meta.input(DATATHS + 'r')) {
       for(int f = 0; f < FORMAT.length; f++) in.read();
       relations = new TokenSet(in);
       casesens = in.readBool();
@@ -72,10 +70,10 @@ public final class ThesIndex implements ThesSource, Closeable {
       final String ln = string(in.readToken());
       language = ln.isEmpty() ? null : Language.get(ln);
     }
-    labelOffsets = new DataAccess(meta.dbFile(DATATHS + 'l'));
-    labels = new DataAccess(meta.dbFile(DATATHS + 't'));
-    conceptOffsets = new DataAccess(meta.dbFile(DATATHS + 'o'));
-    concepts = new DataAccess(meta.dbFile(DATATHS + 'c'));
+    labelOffsets = meta.access(DATATHS + 'l');
+    labels = meta.access(DATATHS + 't');
+    conceptOffsets = meta.access(DATATHS + 'o');
+    concepts = meta.access(DATATHS + 'c');
     size = labelOffsets.read4(0);
   }
 
@@ -97,8 +95,8 @@ public final class ThesIndex implements ThesSource, Closeable {
     for(int l = 0; l < ls; l++) ids[order[l]] = l;
 
     // l: offsets of labels, t: labels and their concepts
-    try(DataOutput outl = new DataOutput(meta.dbFile(DATATHS + 'l'));
-        DataOutput outt = new DataOutput(meta.dbFile(DATATHS + 't'))) {
+    try(DataOutput outl = meta.output(DATATHS + 'l');
+        DataOutput outt = meta.output(DATATHS + 't')) {
       outl.write4(ls);
       for(int l = 0; l < ls; l++) {
         outl.write5(outt.size());
@@ -108,8 +106,8 @@ public final class ThesIndex implements ThesSource, Closeable {
       }
     }
     // o: offsets of concepts, c: labels and relationships of concepts
-    try(DataOutput outo = new DataOutput(meta.dbFile(DATATHS + 'o'));
-        DataOutput outc = new DataOutput(meta.dbFile(DATATHS + 'c'))) {
+    try(DataOutput outo = meta.output(DATATHS + 'o');
+        DataOutput outc = meta.output(DATATHS + 'c')) {
       for(int c = 0; c < cs; c++) {
         outo.write5(outc.size());
         final int[] conceptLabels = thesaurus.labels(c);
@@ -119,7 +117,7 @@ public final class ThesIndex implements ThesSource, Closeable {
       }
     }
     // r: relationships and options
-    try(DataOutput outr = new DataOutput(meta.dbFile(DATATHS + 'r'))) {
+    try(DataOutput outr = meta.output(DATATHS + 'r')) {
       outr.writeBytes(FORMAT);
       thesaurus.relations().write(outr);
       outr.writeBool(meta.casesens);
diff --git a/basex-core/src/main/java/org/basex/index/value/SegmentedValues.java b/basex-core/src/main/java/org/basex/index/value/SegmentedValues.java
index ffb700956b8fda2fcc33e0a13868bab545e50ad6..133cd72ae905f9e59efe39b950d30b39051d2407 100644
--- a/basex-core/src/main/java/org/basex/index/value/SegmentedValues.java
+++ b/basex-core/src/main/java/org/basex/index/value/SegmentedValues.java
@@ -56,7 +56,7 @@ public final class SegmentedValues extends SegmentedIndex {
     pristine = numbers == null;
     if(meta.updindex) {
       orphans(name, "lrs", "lrt", numbers);
-      buffer = new IndexBuffer(data, meta.dbFile(name + 'b'), pristine ? 0 : state[0],
+      buffer = new IndexBuffer(data, name + 'b', pristine ? 0 : state[0],
           (int) state[1]);
     }
     if(pristine) segments = new IndexSegment[] { new ValueBase(data, type, name) };
diff --git a/basex-core/src/main/java/org/basex/io/IOMem.java b/basex-core/src/main/java/org/basex/io/IOMem.java
new file mode 100644
index 0000000000000000000000000000000000000000..46cf571b56826b4f6c552c6ca64d4077fd0a2e22
--- /dev/null
+++ b/basex-core/src/main/java/org/basex/io/IOMem.java
@@ -0,0 +1,56 @@
+package org.basex.io;
+
+import java.io.*;
+
+import javax.xml.transform.stream.*;
+
+import org.basex.io.random.*;
+import org.xml.sax.*;
+
+/**
+ * {@link IO} reference, representing a file of a main-memory database.
+ *
+ * @author BaseX Team, BSD License
+ */
+public final class IOMem extends IO {
+  /** File. */
+  private final MemFile file;
+
+  /**
+   * Constructor.
+   * @param file file
+   * @param path path
+   */
+  public IOMem(final MemFile file, final String path) {
+    super(path, true);
+    this.file = file;
+    len = file.length();
+  }
+
+  @Override
+  public byte[] read() throws IOException {
+    return file.read();
+  }
+
+  @Override
+  public InputSource inputSource() {
+    final InputSource is = new InputSource(inputStream());
+    is.setSystemId(pth);
+    return is;
+  }
+
+  @Override
+  public StreamSource streamSource() {
+    return new StreamSource(inputStream(), pth);
+  }
+
+  @Override
+  public InputStream inputStream() {
+    return file.inputStream();
+  }
+
+  @Override
+  public long timeStamp() {
+    return file.time();
+  }
+}
diff --git a/basex-core/src/main/java/org/basex/io/random/DataAccess.java b/basex-core/src/main/java/org/basex/io/random/DataAccess.java
index d7ae83731cb840133a5b2463debb34a8c025d408..12d30c827c75c0f877b40e52f16bbf89d73094bc 100644
--- a/basex-core/src/main/java/org/basex/io/random/DataAccess.java
+++ b/basex-core/src/main/java/org/basex/io/random/DataAccess.java
@@ -22,8 +22,10 @@ public final class DataAccess implements Closeable {
   private final Reader[] readers = new Reader[READERS];
   /** Reader with write access; used for updates and if no other reader is available. */
   private final Reader master;
-  /** File reference. */
+  /** File reference ({@code null} if the file is stored in main memory). */
   private final IOFile file;
+  /** File in main memory ({@code null} if the file is stored on disk). */
+  private final MemFile mem;
   /** Indicates if the file supports thread-confined readers. */
   private final boolean poolable;
   /** Indicates if additional readers can be assigned. */
@@ -50,17 +52,39 @@ public final class DataAccess implements Closeable {
    * @throws IOException I/O exception
    */
   public DataAccess(final IOFile file, final boolean poolable) throws IOException {
+    this(file, null, poolable);
+  }
+
+  /**
+   * Constructor, initializing the reader of a file in main memory.
+   * @param mem file in main memory
+   * @throws IOException I/O exception
+   */
+  public DataAccess(final MemFile mem) throws IOException {
+    this(null, mem, false);
+  }
+
+  /**
+   * Constructor, initializing the file reader.
+   * @param file file to be read ({@code null} if the file is stored in main memory)
+   * @param mem file in main memory ({@code null} if the file is stored on disk)
+   * @param poolable assign readers to threads
+   * @throws IOException I/O exception
+   */
+  private DataAccess(final IOFile file, final MemFile mem, final boolean poolable)
+      throws IOException {
     this.file = file;
+    this.mem = mem;
     this.poolable = poolable;
     pooled = poolable;
     Reader reader = null;
     try {
       reader = new Reader(true, null);
       master = reader;
-      length = master.raf.length();
+      length = master.storage.length();
       master.cursor(0);
     } catch(final IOException ex) {
-      if(reader != null) reader.raf.close();
+      if(reader != null) reader.storage.close();
       throw ex;
     }
   }
@@ -75,7 +99,7 @@ public final class DataAccess implements Closeable {
           if(buffer.dirty) master.writeBlock(buffer);
         }
         if(changed) {
-          master.raf.setLength(length);
+          master.storage.length(length);
           changed = false;
         }
         // all data has been written: readers can be assigned again
@@ -92,7 +116,7 @@ public final class DataAccess implements Closeable {
     try {
       drain();
       synchronized(master) {
-        master.raf.close();
+        master.storage.close();
       }
     } catch(final IOException ex) {
       Util.stack(ex);
@@ -463,7 +487,7 @@ public final class DataAccess implements Closeable {
         if(reader != null) {
           readers[r] = null;
           reader.closed = true;
-          reader.raf.close();
+          reader.storage.close();
         }
       }
     }
@@ -475,8 +499,8 @@ public final class DataAccess implements Closeable {
   private final class Reader {
     /** Buffer manager. */
     private final Buffers buffers = new Buffers();
-    /** Reference to the data input stream. */
-    private final RandomAccessFile raf;
+    /** File storage. */
+    private final Storage storage;
     /** Thread this reader is confined to; only assigned while its previous owner is gone. */
     private Thread owner;
     /** Indicates that the reader was closed by a concurrent update. */
@@ -497,7 +521,7 @@ public final class DataAccess implements Closeable {
      * @throws IOException I/O exception
      */
     private Reader(final boolean write, final Thread owner) throws IOException {
-      raf = new RandomAccessFile(file.file(), write ? "rw" : "r");
+      storage = mem != null ? mem : Storage.get(file, write);
       this.owner = owner;
     }
 
@@ -700,8 +724,7 @@ public final class DataAccess implements Closeable {
      */
     private boolean readAhead(final long b, final int count) throws IOException {
       if(scratch == null) scratch = new byte[AHEAD << IO.BLOCKPOWER];
-      raf.seek(b);
-      raf.readFully(scratch, 0, count << IO.BLOCKPOWER);
+      storage.read(b, scratch, count << IO.BLOCKPOWER);
       Array.copyToStart(scratch, 0, IO.BLOCKSIZE, buffers.current().data);
       for(int c = 1; c < count; c++) {
         final long pos = b + ((long) c << IO.BLOCKPOWER);
@@ -737,8 +760,7 @@ public final class DataAccess implements Closeable {
     private void read(final Buffer buffer, final long end) throws IOException {
       // bytes that have not been written to disk yet are zero
       final int len = (int) Math.max(0, Math.min(end - buffer.pos, IO.BLOCKSIZE));
-      raf.seek(buffer.pos);
-      raf.readFully(buffer.data, 0, len);
+      storage.read(buffer.pos, buffer.data, len);
       Arrays.fill(buffer.data, len, IO.BLOCKSIZE, (byte) 0);
     }
 
@@ -748,7 +770,7 @@ public final class DataAccess implements Closeable {
      * @throws IOException I/O exception
      */
     private long end() throws IOException {
-      return Math.min(length, raf.length());
+      return Math.min(length, storage.length());
     }
 
     /**
@@ -835,8 +857,7 @@ public final class DataAccess implements Closeable {
       // blocks behind the end of a truncated file are discarded
       final long pos = buffer.pos, len = Math.min(IO.BLOCKSIZE, length - pos);
       if(len > 0) {
-        raf.seek(pos);
-        raf.write(buffer.data, 0, (int) len);
+        storage.write(pos, buffer.data, (int) len);
       }
       buffer.dirty = false;
     }
diff --git a/basex-core/src/main/java/org/basex/io/random/MemFile.java b/basex-core/src/main/java/org/basex/io/random/MemFile.java
new file mode 100644
index 0000000000000000000000000000000000000000..a0d9ae3d781a7586b9bb9f8157556f6c31f5f1ac
--- /dev/null
+++ b/basex-core/src/main/java/org/basex/io/random/MemFile.java
@@ -0,0 +1,215 @@
+package org.basex.io.random;
+
+import java.io.*;
+import java.util.*;
+
+import org.basex.io.*;
+import org.basex.util.*;
+
+/**
+ * File of a main-memory database.
+ * The contents are stored in blocks, so the size of a file is not limited by the maximum size
+ * of a Java array.
+ *
+ * @author BaseX Team, BSD License
+ */
+public final class MemFile implements Storage {
+  /** Number of bits of the block size. */
+  private static final int BITS = 20;
+  /** Block size. */
+  private static final int SIZE = 1 << BITS;
+
+  /** Blocks. All blocks except for the last one have the full block size. */
+  private byte[][] blocks = {};
+  /** Length of the contents. */
+  private long length;
+  /** Time of the last modification. */
+  private long time = System.currentTimeMillis();
+
+  @Override
+  public synchronized void read(final long pos, final byte[] target, final int len)
+      throws IOException {
+    if(pos < 0 || len < 0 || pos + len > length) throw new EOFException();
+    copy(pos, target, 0, len);
+  }
+
+  @Override
+  public void write(final long pos, final byte[] source, final int len) throws IOException {
+    write(pos, source, 0, len);
+  }
+
+  /**
+   * Writes bytes at the specified position.
+   * @param pos position
+   * @param source bytes to write
+   * @param off offset of the first byte
+   * @param len number of bytes to write
+   * @throws IOException I/O exception
+   */
+  private synchronized void write(final long pos, final byte[] source, final int off,
+      final int len) throws IOException {
+    if(pos < 0 || len < 0) throw new IOException("Invalid position: " + pos);
+    final long end = pos + len;
+    if(end > length) length(end);
+    long p = pos;
+    int o = off, l = len;
+    while(l > 0) {
+      final byte[] block = blocks[(int) (p >>> BITS)];
+      final int bp = (int) (p & SIZE - 1), n = Math.min(l, SIZE - bp);
+      System.arraycopy(source, o, block, bp, n);
+      p += n;
+      o += n;
+      l -= n;
+    }
+    time = System.currentTimeMillis();
+  }
+
+  @Override
+  public synchronized long length() {
+    return length;
+  }
+
+  @Override
+  public synchronized void length(final long len) throws IOException {
+    if(len < 0) throw new IOException("Invalid length: " + len);
+    final int nb = blocks(len);
+    if(len > length) {
+      if(nb > blocks.length) blocks = Arrays.copyOf(blocks, nb);
+      // blocks before the old last block already have the full size
+      for(int b = Math.max(0, blocks(length) - 1); b < nb; b++) {
+        final byte[] block = blocks[b];
+        final int size = b < nb - 1 ? SIZE : (int) (len - ((long) b << BITS));
+        final int cap = block == null ? 0 : block.length;
+        if(cap < size) {
+          final int ns = b < nb - 1 ? SIZE : Math.max(size, Math.min(SIZE, Array.newCapacity(cap)));
+          blocks[b] = block == null ? new byte[ns] : Arrays.copyOf(block, ns);
+        }
+      }
+    } else if(len < length) {
+      // release unused blocks and clear the remaining bytes of the last block
+      blocks = Arrays.copyOf(blocks, nb);
+      if(nb > 0) {
+        final byte[] block = blocks[nb - 1];
+        Arrays.fill(block, (int) (len - ((long) (nb - 1) << BITS)), block.length, (byte) 0);
+      }
+    }
+    length = len;
+    time = System.currentTimeMillis();
+  }
+
+  @Override
+  public void close() { }
+
+  /**
+   * Returns the time of the last modification.
+   * @return time in milliseconds
+   */
+  public synchronized long time() {
+    return time;
+  }
+
+  /**
+   * Returns a copy of the contents.
+   * @return contents
+   * @throws IOException if the file is too large to be returned as a single array
+   */
+  public synchronized byte[] read() throws IOException {
+    if(length > Array.MAX_SIZE) {
+      throw new IOException("File too large to be read at once: " + length + " bytes.");
+    }
+    final byte[] contents = new byte[(int) length];
+    copy(0, contents, 0, contents.length);
+    return contents;
+  }
+
+  /**
+   * Returns an input stream that reads the contents of the file.
+   * @return input stream
+   */
+  public InputStream inputStream() {
+    return new InputStream() {
+      /** Current position. */
+      private long pos;
+
+      @Override
+      public int read() {
+        synchronized(MemFile.this) {
+          if(pos >= length) return -1;
+          final int b = blocks[(int) (pos >>> BITS)][(int) (pos & SIZE - 1)] & 0xFF;
+          pos++;
+          return b;
+        }
+      }
+
+      @Override
+      public int read(final byte[] b, final int off, final int len) {
+        synchronized(MemFile.this) {
+          if(len == 0) return 0;
+          if(pos >= length) return -1;
+          final int n = (int) Math.min(len, length - pos);
+          copy(pos, b, off, n);
+          pos += n;
+          return n;
+        }
+      }
+
+      @Override
+      public long skip(final long n) {
+        synchronized(MemFile.this) {
+          final long s = Math.max(0, Math.min(n, length - pos));
+          pos += s;
+          return s;
+        }
+      }
+    };
+  }
+
+  /**
+   * Returns a buffered output stream that appends bytes to the file.
+   * @return output stream
+   */
+  public OutputStream outputStream() {
+    return new BufferedOutputStream(new OutputStream() {
+      @Override
+      public void write(final int b) throws IOException {
+        write(new byte[] { (byte) b }, 0, 1);
+      }
+
+      @Override
+      public void write(final byte[] b, final int off, final int len) throws IOException {
+        synchronized(MemFile.this) {
+          MemFile.this.write(length, b, off, len);
+        }
+      }
+    }, IO.BLOCKSIZE);
+  }
+
+  /**
+   * Copies bytes from the file to an array.
+   * @param pos position in the file
+   * @param target target array
+   * @param off offset in the target array
+   * @param len number of bytes to copy
+   */
+  private void copy(final long pos, final byte[] target, final int off, final int len) {
+    long p = pos;
+    int o = off, l = len;
+    while(l > 0) {
+      final byte[] block = blocks[(int) (p >>> BITS)];
+      final int bp = (int) (p & SIZE - 1), n = Math.min(l, SIZE - bp);
+      System.arraycopy(block, bp, target, o, n);
+      p += n;
+      o += n;
+      l -= n;
+    }
+  }
+
+  /**
+   * Returns the number of blocks required for the specified length.
+   * @param len length
+   * @return number of blocks
+   */
+  private static int blocks(final long len) {
+    return (int) (len + SIZE - 1 >>> BITS);
+  }
+}
diff --git a/basex-core/src/main/java/org/basex/io/random/Storage.java b/basex-core/src/main/java/org/basex/io/random/Storage.java
new file mode 100644
index 0000000000000000000000000000000000000000..026ceed27791b104c9740267743ce24a99fe56d5
--- /dev/null
+++ b/basex-core/src/main/java/org/basex/io/random/Storage.java
@@ -0,0 +1,83 @@
+package org.basex.io.random;
+
+import java.io.*;
+
+import org.basex.io.*;
+
+/**
+ * Positional access to the bytes of a file.
+ *
+ * @author BaseX Team, BSD License
+ */
+interface Storage extends Closeable {
+  /**
+   * Returns storage for a file on disk.
+   * @param file file
+   * @param write open file for writing
+   * @return storage
+   * @throws IOException I/O exception
+   */
+  static Storage get(final IOFile file, final boolean write) throws IOException {
+    final RandomAccessFile raf = new RandomAccessFile(file.file(), write ? "rw" : "r");
+    return new Storage() {
+      @Override
+      public void read(final long pos, final byte[] bytes, final int len) throws IOException {
+        raf.seek(pos);
+        raf.readFully(bytes, 0, len);
+      }
+
+      @Override
+      public void write(final long pos, final byte[] bytes, final int len) throws IOException {
+        raf.seek(pos);
+        raf.write(bytes, 0, len);
+      }
+
+      @Override
+      public long length() throws IOException {
+        return raf.length();
+      }
+
+      @Override
+      public void length(final long length) throws IOException {
+        raf.setLength(length);
+      }
+
+      @Override
+      public void close() throws IOException {
+        raf.close();
+      }
+    };
+  }
+
+  /**
+   * Reads bytes from the specified position.
+   * @param pos position
+   * @param bytes target array
+   * @param len number of bytes to read
+   * @throws IOException I/O exception, or if the end of the file is reached
+   */
+  void read(long pos, byte[] bytes, int len) throws IOException;
+
+  /**
+   * Writes bytes at the specified position.
+   * @param pos position
+   * @param bytes bytes to write
+   * @param len number of bytes to write
+   * @throws IOException I/O exception
+   */
+  void write(long pos, byte[] bytes, int len) throws IOException;
+
+  /**
+   * Returns the length of the file.
+   * @return length
+   * @throws IOException I/O exception
+   */
+  long length() throws IOException;
+
+  /**
+   * Sets the length of the file.
+   * @param length new length
+   * @throws IOException I/O exception
+   */
+  void length(long length) throws IOException;
+}
diff --git a/basex-core/src/main/java/org/basex/query/QueryParser.java b/basex-core/src/main/java/org/basex/query/QueryParser.java
index 708c616d526423627940800de2923aab921a773b..894368a84e3b4d5546857ce72d8e23dc0e1f2516 100644
--- a/basex-core/src/main/java/org/basex/query/QueryParser.java
+++ b/basex-core/src/main/java/org/basex/query/QueryParser.java
@@ -4961,9 +4961,9 @@ public class QueryParser extends InputParser {
 
     // optional: resolve URI reference
     final String location = string(stringLiteral());
-    // favor database with the same name; files require ADMIN permission
-    final String db = Databases.validName(location) &&
-        qc.context.soptions.dbExists(location) ? location : null;
+    // favor database with the same name (on disk or in main memory); files require ADMIN permission
+    final String db = Databases.validName(location) && (qc.context.soptions.dbExists(location) ||
+        qc.context.datas.pins(location) != 0) ? location : null;
     if(db == null) checkExternal(location, info());
     final IO fl = qc.resources.thesaurus(location, sc, info());
     final byte[] rel = wsConsumeWs(RELATIONSHIP) ? stringLiteral() : EMPTY;
diff --git a/basex-core/src/main/java/org/basex/query/QueryResources.java b/basex-core/src/main/java/org/basex/query/QueryResources.java
index e4e661cca542f1b87aa893041096b144abf85a64..b748d90b33776b0c9b0f25661598991945fcfcb9 100644
--- a/basex-core/src/main/java/org/basex/query/QueryResources.java
+++ b/basex-core/src/main/java/org/basex/query/QueryResources.java
@@ -417,6 +417,16 @@ public final class QueryResources {
     return modules;
   }
 
+  /**
+   * Replaces a database with a new instance. Called during updates.
+   * @param data database to be replaced
+   * @param ndata new database instance
+   */
+  public synchronized void replace(final Data data, final Data ndata) {
+    final int d = datas.indexOf(data);
+    if(d != -1) datas.set(d, ndata);
+  }
+
   /**
    * Removes and closes the specified database. Called during updates.
    * @param name name of database to be removed
diff --git a/basex-core/src/main/java/org/basex/query/expr/ft/ThesAccessor.java b/basex-core/src/main/java/org/basex/query/expr/ft/ThesAccessor.java
index 5df091883e50a8b097e9cc6ab0f211a214045e9e..04c20b3ae8ebe2737a7dceb3f4d9814d19bcec06 100644
--- a/basex-core/src/main/java/org/basex/query/expr/ft/ThesAccessor.java
+++ b/basex-core/src/main/java/org/basex/query/expr/ft/ThesAccessor.java
@@ -139,16 +139,14 @@ public final class ThesAccessor {
    * @throws QueryException query exception
    */
   private synchronized Source source(final FTOpt opt, final QueryContext qc) throws QueryException {
-    // database that may contain a thesaurus index
+    // database on disk or in main memory (temporary main-memory instances are not pinned)
     final Data thesData = db != null ? qc.resources.database(db, qc, false, info) : null;
-    DiskData data = null;
-    if(thesData instanceof final DiskData dd) {
-      data = dd;
-    } else if(node instanceof final DBNode dbnode && node.kind() == Kind.DOCUMENT &&
-        dbnode.data() instanceof final DiskData dd && dd.resources.docs().size() == 1) {
-      data = dd;
+    Data data = thesData;
+    if(data == null && node instanceof final DBNode dbnode && node.kind() == Kind.DOCUMENT) {
+      final Data dt = dbnode.data();
+      if((dt instanceof DiskData || qc.context.datas.pinned(dt)) &&
+          dt.resources.docs().size() == 1) data = dt;
     }
-
     // options for normalizing terms: unassigned options are adopted from the database
     final FTOpt norm = new FTOpt();
     norm.cs = opt.cs;
diff --git a/basex-core/src/main/java/org/basex/query/func/db/DbContentType.java b/basex-core/src/main/java/org/basex/query/func/db/DbContentType.java
index a0cba718a7224642e72f8a8922376e9671e39675..417c8567167836c1d7b76b30dec66271929fc805 100644
--- a/basex-core/src/main/java/org/basex/query/func/db/DbContentType.java
+++ b/basex-core/src/main/java/org/basex/query/func/db/DbContentType.java
@@ -5,7 +5,6 @@ import static org.basex.util.Token.*;
 
 import org.basex.data.*;
 import org.basex.index.resource.*;
-import org.basex.io.*;
 import org.basex.query.*;
 import org.basex.query.value.item.*;
 
@@ -29,8 +28,7 @@ public final class DbContentType extends DbAccessFn {
       type = ResourceType.XML;
     } else {
       for(final ResourceType tp : Resources.BINARIES) {
-        final IOFile bin = data.meta.file(path, tp);
-        if(bin != null && bin.exists() && !bin.isDir()) {
+        if(data.resources.exists(path, tp)) {
           type = tp;
           pt = path;
           break;
diff --git a/basex-core/src/main/java/org/basex/query/func/db/DbDelete.java b/basex-core/src/main/java/org/basex/query/func/db/DbDelete.java
index 51f82054939f505da16fa0b595d76c3151bb0d46..70536fd8b6c4b0c9ac292476b1f81c04f1648014 100644
--- a/basex-core/src/main/java/org/basex/query/func/db/DbDelete.java
+++ b/basex-core/src/main/java/org/basex/query/func/db/DbDelete.java
@@ -2,7 +2,6 @@ package org.basex.query.func.db;
 
 import org.basex.data.*;
 import org.basex.index.resource.*;
-import org.basex.io.*;
 import org.basex.query.*;
 import org.basex.query.up.*;
 import org.basex.query.up.primitives.db.*;
@@ -29,8 +28,7 @@ public final class DbDelete extends DbAccessFn {
     }
     // delete file resources
     for(final ResourceType type : Resources.BINARIES) {
-      final IOFile bin = data.meta.file(path, type);
-      if(bin != null) updates.add(new DBDelete(data, bin, type, info), qc);
+      updates.add(new DBDelete(data, path, type, info), qc);
     }
     return Empty.VALUE;
   }
diff --git a/basex-core/src/main/java/org/basex/query/func/db/DbDir.java b/basex-core/src/main/java/org/basex/query/func/db/DbDir.java
index cb5e79ea19732949c25fd1cd8057d923ecf83886..2e450d5126a38f9d10de89a8a509375e8f8998bd 100644
--- a/basex-core/src/main/java/org/basex/query/func/db/DbDir.java
+++ b/basex-core/src/main/java/org/basex/query/func/db/DbDir.java
@@ -7,7 +7,6 @@ import java.util.*;
 
 import org.basex.data.*;
 import org.basex.index.resource.*;
-import org.basex.io.*;
 import org.basex.query.*;
 import org.basex.query.iter.*;
 import org.basex.query.value.*;
@@ -47,16 +46,12 @@ public final class DbDir extends DbList {
       if(set.add(nm)) vb.add(elem(dir, nm, ts, data.size(pre, Data.DOC), ResourceType.XML));
     }
     // list file resources
-    if(!data.inMemory()) {
-      for(final ResourceType type : Resources.BINARIES) {
-        final IOFile bin = data.meta.file(path, type);
-        bin.children((fn, attrs) -> {
-          final boolean dir = attrs.isDirectory();
-          final String nm = dir ? fn : type.dbPath(fn);
-          if(set.add(nm)) vb.add(elem(dir, nm, attrs.lastModifiedTime().toMillis(), attrs.size(),
-              type));
-        });
-      }
+    final DataFiles files = data.meta.files();
+    for(final ResourceType type : Resources.BINARIES) {
+      files.children(files.path(path, type), (fn, dir, size, time) -> {
+        final String nm = dir ? fn : type.dbPath(fn);
+        if(set.add(nm)) vb.add(elem(dir, nm, time, size, type));
+      });
     }
     return vb.value(this).iter();
   }
diff --git a/basex-core/src/main/java/org/basex/query/func/db/DbExists.java b/basex-core/src/main/java/org/basex/query/func/db/DbExists.java
index cb118d6291fb823bab95de2cfd93f1f43c249fba..8a72babb9a9f8f29c48c83f36fdda1cfc461c186 100644
--- a/basex-core/src/main/java/org/basex/query/func/db/DbExists.java
+++ b/basex-core/src/main/java/org/basex/query/func/db/DbExists.java
@@ -4,7 +4,6 @@ import static org.basex.query.QueryError.*;
 
 import org.basex.data.*;
 import org.basex.index.resource.*;
-import org.basex.io.*;
 import org.basex.query.*;
 import org.basex.query.expr.*;
 import org.basex.query.value.item.*;
@@ -29,10 +28,7 @@ public final class DbExists extends DbAccessFn {
       final String path = toDbPathOrNull(arg(1), qc);
       if(path == null) return true;
 
-      final Checks<ResourceType> exists = type -> {
-        final IOFile bin = data.meta.file(path, type);
-        return bin != null && bin.exists() && !bin.isDir();
-      };
+      final Checks<ResourceType> exists = type -> data.resources.exists(path, type);
       return data.resources.doc(path) != -1 || Checks.any(Resources.BINARIES, exists);
     } catch(final QueryException ex) {
       if(ex.error() == DB_GET2_X) return false;
diff --git a/basex-core/src/main/java/org/basex/query/func/db/DbGetBinary.java b/basex-core/src/main/java/org/basex/query/func/db/DbGetBinary.java
index 1dca8aa9bc8566bb71e193e486ed117be41194e0..fae0ffb443f50fc412d45cf7dd7c203cfe5c0602 100644
--- a/basex-core/src/main/java/org/basex/query/func/db/DbGetBinary.java
+++ b/basex-core/src/main/java/org/basex/query/func/db/DbGetBinary.java
@@ -23,7 +23,7 @@ public final class DbGetBinary extends DbGetValue {
   }
 
   @Override
-  Value resource(final IOFile path, final QueryContext qc) {
+  Value resource(final IO path, final QueryContext qc) {
     return new B64IOLazy(path, IOERR_X);
   }
 
diff --git a/basex-core/src/main/java/org/basex/query/func/db/DbGetValue.java b/basex-core/src/main/java/org/basex/query/func/db/DbGetValue.java
index a81fb42990b5191c5623a8359213888c72f55232..0f6a5725015601f0388495979515284bb303932f 100644
--- a/basex-core/src/main/java/org/basex/query/func/db/DbGetValue.java
+++ b/basex-core/src/main/java/org/basex/query/func/db/DbGetValue.java
@@ -37,19 +37,18 @@ public class DbGetValue extends DbAccessFn {
   final Value value(final ResourceType type, final QueryContext qc) throws QueryException {
     final Data data = toData(qc);
     final String path = toDbPathOrNull(arg(1), qc);
-    if(data.inMemory()) throw DB_MAINMEM_X.get(info, data.meta.name);
 
     try {
       if(path != null) {
-        final IOFile bin = data.meta.file(path, type);
-        if(!bin.exists() || bin.isDir()) throw WHICHRES_X.get(info, path);
+        final IO bin = data.resources.io(path, type);
+        if(bin == null) throw WHICHRES_X.get(info, path);
         return resource(bin, qc);
       }
 
       final MapBuilder mb = new MapBuilder();
-      final IOFile bin = data.meta.dir(type);
+      final DataFiles files = data.meta.files();
       for(final String pth : data.resources.paths("", type)) {
-        mb.put(pth, resource(type.filePath(bin, pth), qc));
+        mb.put(pth, resource(files.io(files.file(pth, type), pth), qc));
       }
       return mb.map();
     } catch(final IOException ex) {
@@ -65,7 +64,7 @@ public class DbGetValue extends DbAccessFn {
    * @throws IOException I/O exception
    * @throws QueryException query exception
    */
-  Value resource(final IOFile path, final QueryContext qc) throws IOException, QueryException {
+  Value resource(final IO path, final QueryContext qc) throws IOException, QueryException {
     try(DataInput in = new DataInput(path)) {
       return Stores.read(in, qc, info);
     }
diff --git a/basex-core/src/main/java/org/basex/query/func/db/DbListDetails.java b/basex-core/src/main/java/org/basex/query/func/db/DbListDetails.java
index 6c15635615a4fe1bc8e6c36ba680c521196bbe05..34cf512a524946621a3a2fffe8886c3fbda31fbe 100644
--- a/basex-core/src/main/java/org/basex/query/func/db/DbListDetails.java
+++ b/basex-core/src/main/java/org/basex/query/func/db/DbListDetails.java
@@ -7,7 +7,6 @@ import java.io.*;
 import org.basex.core.*;
 import org.basex.data.*;
 import org.basex.index.resource.*;
-import org.basex.io.*;
 import org.basex.query.*;
 import org.basex.query.iter.*;
 import org.basex.query.value.node.*;
@@ -53,6 +52,7 @@ public final class DbListDetails extends DbList {
     final String path = toZeroString(arg(1), qc);
 
     final Resources resources = data.resources;
+    final DataFiles files = data.meta.files();
     final IntList docs = resources.docs(path);
     final StringList binaries = resources.paths(path, ResourceType.BINARY);
     final StringList values = resources.paths(path, ResourceType.VALUE);
@@ -73,9 +73,9 @@ public final class DbListDetails extends DbList {
         } else {
           type = i >= bs ? ResourceType.VALUE : ResourceType.BINARY;
           pt = type == ResourceType.VALUE ? values.get((int) i - bs) : binaries.get((int) i - ds);
-          final IOFile bin = type.filePath(data.meta.dir(type), pt);
-          mdate = bin.timeStamp();
-          sz = bin.length();
+          final String file = files.file(pt, type);
+          mdate = files.time(file);
+          sz = files.length(file);
         }
         return resource(pt, mdate, sz, type);
       }
diff --git a/basex-core/src/main/java/org/basex/query/func/db/DbNew.java b/basex-core/src/main/java/org/basex/query/func/db/DbNew.java
index 16e5a7e0f17da1f68397bac817232c7493f05bf9..e7aaeb0950839dae7c77e33eb59b70c210b4a8a8 100644
--- a/basex-core/src/main/java/org/basex/query/func/db/DbNew.java
+++ b/basex-core/src/main/java/org/basex/query/func/db/DbNew.java
@@ -221,8 +221,9 @@ abstract class DbNew extends DbAccessFn {
       final QueryContext qc) throws QueryException {
     for(final ResourceType type : Resources.BINARIES) {
       if(type == keep) continue;
-      final IOFile file = data.resources.file(path, type);
-      if(file != null) qc.updates().add(new DBDelete(data, file, type, info), qc);
+      if(data.resources.exists(path, type)) {
+        qc.updates().add(new DBDelete(data, path, type, info), qc);
+      }
     }
   }
 
@@ -238,7 +239,6 @@ abstract class DbNew extends DbAccessFn {
    */
   final void putFile(final Data data, final String path, final ResourceType type,
       final Update up, final DbOptions options, final QueryContext qc) throws QueryException {
-    if(data.inMemory()) throw DB_MAINMEM_X.get(info, data.meta.name);
     if(path.isEmpty() || Strings.endsWith(path, '/')) throw DB_PATH_X.get(info, path);
     final IntList docs = data.resources.docsAt(path);
     if(!put(docs, data.resources.files(path), options)) return;
diff --git a/basex-core/src/main/java/org/basex/query/func/db/DbRename.java b/basex-core/src/main/java/org/basex/query/func/db/DbRename.java
index bd79e1c3b146b25b190084e1002147350b211f0e..5a54aed26269220eec110a86e7494cfa391e4ada 100644
--- a/basex-core/src/main/java/org/basex/query/func/db/DbRename.java
+++ b/basex-core/src/main/java/org/basex/query/func/db/DbRename.java
@@ -40,12 +40,12 @@ public final class DbRename extends DbAccessFn {
         updates.add(new ReplaceValue(pre, data, info, token(trg)), qc);
       }
       // rename file resources
+      final DataFiles files = data.meta.files();
       for(final ResourceType type : Resources.BINARIES) {
-        final IOFile src = data.meta.file(source, type);
-        if(src != null && src.exists()) {
-          final IOFile trg = new IOFile(data.meta.dir(type), target);
-          rename(data, src, trg, qc);
-          updates.add(new DBDelete(data, src, type, info), qc);
+        final String src = files.path(source, type);
+        if(files.exists(src)) {
+          rename(data, files, src, files.target(target, type), qc);
+          updates.add(new DBDelete(data, source, type, info), qc);
         }
       }
     }
@@ -55,23 +55,28 @@ public final class DbRename extends DbAccessFn {
   /**
    * Recursively creates rename operations for binary files.
    * @param data data reference
+   * @param files resource files
    * @param src source path
    * @param trg target path
    * @param qc query context
    * @throws QueryException query exception
    */
-  private void rename(final Data data, final IOFile src, final IOFile trg, final QueryContext qc)
-      throws QueryException {
+  private void rename(final Data data, final DataFiles files, final String src,
+      final String trg, final QueryContext qc) throws QueryException {
 
-    if(src.isDir()) {
+    if(files.isDir(src)) {
       // dir → file? error
-      if(trg.exists() && !trg.isDir()) throw DB_PATH_X.get(info, src);
+      if(files.exists(trg) && !files.isDir(trg)) throw DB_PATH_X.get(info, src);
       // rename children
-      for(final IOFile f : src.children()) rename(data, f, new IOFile(trg, f.name()), qc);
-    } else if(src.exists()) {
+      final StringList names = new StringList();
+      files.children(src, (name, dir, size, time) -> names.add(name));
+      for(final String name : names) {
+        rename(data, files, files.child(src, name), files.child(trg, name), qc);
+      }
+    } else if(files.exists(src)) {
       // file → dir? error
-      if(trg.isDir()) throw DB_PATH_X.get(info, src);
-      qc.updates().add(new DBRename(data, src.path(), trg.path(), info), qc);
+      if(files.isDir(trg)) throw DB_PATH_X.get(info, src);
+      qc.updates().add(new DBRename(data, src, trg, info), qc);
     }
   }
 }
diff --git a/basex-core/src/main/java/org/basex/query/func/db/DbType.java b/basex-core/src/main/java/org/basex/query/func/db/DbType.java
index a88b9d973129b21320a4b84f7f4d4e04e6bc1863..66e098cda1ca6b19adfde197e25afbea69614724 100644
--- a/basex-core/src/main/java/org/basex/query/func/db/DbType.java
+++ b/basex-core/src/main/java/org/basex/query/func/db/DbType.java
@@ -4,7 +4,6 @@ import static org.basex.query.QueryError.*;
 
 import org.basex.data.*;
 import org.basex.index.resource.*;
-import org.basex.io.*;
 import org.basex.query.*;
 import org.basex.query.value.item.*;
 
@@ -25,8 +24,7 @@ public final class DbType extends DbAccessFn {
       type = ResourceType.XML;
     } else {
       for(final ResourceType tp : Resources.BINARIES) {
-        final IOFile bin = data.meta.file(path, tp);
-        if(bin != null && bin.exists() && !bin.isDir()) {
+        if(data.resources.exists(path, tp)) {
           type = tp;
           break;
         }
diff --git a/basex-core/src/main/java/org/basex/query/up/primitives/DBNew.java b/basex-core/src/main/java/org/basex/query/up/primitives/DBNew.java
index 2974c0e5b352256120d50cde9ac416f758eff5dd..e2b9080ef0bf2ff00f5c11499d287c112b04cad7 100644
--- a/basex-core/src/main/java/org/basex/query/up/primitives/DBNew.java
+++ b/basex-core/src/main/java/org/basex/query/up/primitives/DBNew.java
@@ -120,9 +120,10 @@ public final class DBNew {
    * @throws IOException I/O exception
    */
   private Data build(final String name, final Data target) throws IOException {
-    final boolean create = target == null;
-    // binary and value resources, and raw files of new databases, require an on-disk instance
-    boolean disk = false;
+    final boolean create = target == null, mem = !create && target.inMemory();
+    // binary and value resources, and raw files of new databases, are written to the files of the
+    // temporary instance, which is created on disk unless the target is a main-memory database
+    boolean files = false;
     final List<Parser> parsers = new ArrayList<>();
     final int is = inputs.size();
     for(int i = 0; i < is; i++) {
@@ -131,7 +132,7 @@ public final class DBNew {
       final boolean xml = input.type == ResourceType.XML;
       if(xml) parsers.add(input.node != null ? new NodeParser(input, mopts) :
         new DirParser(input.io, mopts).target(input.path));
-      disk |= !xml || create && (mopts.get(MainOptions.PARSER) == MainParser.RAW ||
+      files |= !xml || create && (mopts.get(MainOptions.PARSER) == MainParser.RAW ||
           mopts.get(MainOptions.ADDRAW) == Boolean.TRUE);
     }
 
@@ -139,12 +140,16 @@ public final class DBNew {
     final Parser parser = parsers.isEmpty() ? Parser.emptyParser(mopts) :
       parsers.size() == 1 ? parsers.getFirst() : new MultiParser(parsers);
     final StaticOptions sopts = qc.context.soptions;
+    final boolean disk = files && !mem;
     final String dbName = disk ? sopts.createTempDb(name) : name;
     // main memory mode: never write to disk
     final Builder builder = disk ? new DiskBuilder(dbName, parser, sopts, mopts) :
-      mopts.get(MainOptions.MAINMEM) ? new MemBuilder(name, parser) :
+      mopts.get(MainOptions.MAINMEM) || mem ? new MemBuilder(name, parser) :
       new SpillBuilder(name, parser, sopts);
-    if(create || !target.inMemory()) builder.binariesDir(sopts.dbPath(dbName));
+    // raw files are written to the files of the temporary instance or, if it has none, directly
+    // to the target database
+    if(!mem) builder.binaries(DataFiles.get(sopts.dbPath(dbName)));
+    else if(!files) builder.binaries(target.meta.files());
     try {
       return qc.pushJob(builder).build();
     } finally {
@@ -172,18 +177,21 @@ public final class DBNew {
    */
   private void writeFileResource(final Data d, final NewInput input)
       throws IOException, QueryException {
-    final IOFile file = d.meta.file(input.path, input.type);
-    if(file.exists()) throw DB_CONFLICT5_X.get(info, input.path);
-    if(input.type == ResourceType.BINARY) {
-      try(InputStream is = input.value instanceof final Bin bin ? bin.input(info) :
-        input.io.inputStream()) {
-        file.write(is);
-      }
-    } else {
-      try(DataOutput out = new DataOutput(file)) {
+    final DataFiles files = d.meta.files();
+    final String path = files.path(input.path, input.type);
+    if(files.exists(path)) throw DB_CONFLICT5_X.get(info, input.path);
+    files.write(path, os -> {
+      if(input.type == ResourceType.BINARY) {
+        try(InputStream is = input.value instanceof final Bin bin ? bin.input(info) :
+          input.io.inputStream()) {
+          is.transferTo(os);
+        }
+      } else {
+        final DataOutput out = new DataOutput(os);
         Stores.write(out, input.value, info);
+        out.flush();
       }
-    }
+    });
   }
 
   /**
@@ -201,19 +209,19 @@ public final class DBNew {
     // insert documents
     target.insert(target.nodes(), -1, new DataClip(source));
     // move file resources
+    final DataFiles srcFiles = source.meta.files(), trgFiles = target.meta.files();
     for(final ResourceType type : Resources.BINARIES) {
-      final IOFile srcDir = source.meta.dir(type), trgDir = target.meta.dir(type);
-      if(srcDir != null && srcDir.exists()) {
-        trgDir.md();
-        for(final String path : srcDir.descendants()) {
-          final IOFile srcFile = new IOFile(srcDir, path), trgFile = new IOFile(trgDir, path);
-          // existing targets may be directories, which cannot be replaced by a move
-          if(trgFile.exists()) {
-            if(!replace) throw DB_CONFLICT5_X.get(info, path);
-            trgFile.delete();
-          }
-          srcFile.moveTo(trgFile, false);
+      final String srcDir = srcFiles.root(type), trgDir = trgFiles.root(type);
+      if(!srcFiles.isDir(srcDir)) continue;
+      trgFiles.md(trgDir);
+      for(final String path : srcFiles.descendants(srcDir)) {
+        final String trgFile = trgFiles.child(trgDir, path);
+        // existing targets may be directories, which cannot be replaced by a move
+        if(trgFiles.exists(trgFile)) {
+          if(!replace) throw DB_CONFLICT5_X.get(info, path);
+          trgFiles.delete(trgFile);
         }
+        trgFiles.move(srcFiles, srcFiles.child(srcDir, path), trgFile);
       }
     }
   }
diff --git a/basex-core/src/main/java/org/basex/query/up/primitives/db/DBAdd.java b/basex-core/src/main/java/org/basex/query/up/primitives/db/DBAdd.java
index 0e98190e09afb5045cff430b38f4c5c131c9679f..db908975e859613e9aa7dd83d0a7c8c9e5abfc4c 100644
--- a/basex-core/src/main/java/org/basex/query/up/primitives/db/DBAdd.java
+++ b/basex-core/src/main/java/org/basex/query/up/primitives/db/DBAdd.java
@@ -55,12 +55,7 @@ public final class DBAdd extends DBUpdate {
     final DBOptions dbopts = new DBOptions(qopts, qc, info);
     final MainOptions mopts = dbopts.mainOptions();
     newDocs = new DBNew(qc, mopts, info, inputs);
-    for(final NewInput input : inputs) {
-      if(input.type != ResourceType.XML && data.inMemory()) {
-        throw DB_MAINMEM_X.get(info, data.meta.name);
-      }
-      paths(input.type).add(pathKey(input));
-    }
+    for(final NewInput input : inputs) paths(input.type).add(pathKey(input));
   }
 
   /**
diff --git a/basex-core/src/main/java/org/basex/query/up/primitives/db/DBDelete.java b/basex-core/src/main/java/org/basex/query/up/primitives/db/DBDelete.java
index 30ac9d9b60094b4b9cde2a9bf2af355e93111360..d2dd8e3606fc0dee105582aa42c40b1bb63210ee 100644
--- a/basex-core/src/main/java/org/basex/query/up/primitives/db/DBDelete.java
+++ b/basex-core/src/main/java/org/basex/query/up/primitives/db/DBDelete.java
@@ -4,7 +4,6 @@ import java.util.*;
 
 import org.basex.data.*;
 import org.basex.index.resource.*;
-import org.basex.io.*;
 import org.basex.query.func.*;
 import org.basex.query.up.primitives.*;
 import org.basex.util.*;
@@ -16,30 +15,34 @@ import org.basex.util.*;
  * @author Christian Gruen
  */
 public final class DBDelete extends DBUpdate {
-  /** Paths to binaries to be deleted, and their resource types. */
-  private final HashMap<IOFile, ResourceType> paths = new HashMap<>();
+  /** Paths to the files or directories to be deleted, and their resource types. */
+  private final HashMap<String, ResourceType> paths = new HashMap<>();
   /** Number of keys. */
   private int size;
 
   /**
    * Constructor.
    * @param data data
-   * @param path path to binaries
+   * @param path path to the resources
    * @param type resource type
    * @param info input info (can be {@code null})
    */
-  public DBDelete(final Data data, final IOFile path, final ResourceType type,
+  public DBDelete(final Data data, final String path, final ResourceType type,
       final InputInfo info) {
     super(UpdateType.DBDELETE, data, info);
-    size = path.files();
-    paths.put(path, type);
+    final DataFiles files = data.meta.files();
+    final String file = files.path(path, type);
+    size = files.files(file);
+    paths.put(file, type);
   }
 
   @Override
   public void apply() {
+    final DataFiles files = data.meta.files();
     paths.forEach((path, tp) -> {
-      path.delete();
-      path.parent().deleteEmpty(data.meta.dir(tp));
+      files.delete(path);
+      // discard directories that have been emptied
+      files.discard(path, tp);
     });
   }
 
diff --git a/basex-core/src/main/java/org/basex/query/up/primitives/db/DBOptimize.java b/basex-core/src/main/java/org/basex/query/up/primitives/db/DBOptimize.java
index 0ba12dba329b8284e7ffd3e4055b638e20e92002..029ab0f66f14373d27818aee37738f47d2a629f7 100644
--- a/basex-core/src/main/java/org/basex/query/up/primitives/db/DBOptimize.java
+++ b/basex-core/src/main/java/org/basex/query/up/primitives/db/DBOptimize.java
@@ -118,14 +118,19 @@ public final class DBOptimize extends DBUpdate {
     meta.stopwords  = stopwords;
 
     try {
-      if(all) OptimizeAll.optimizeAll(data, qc.context, options, null);
-      else Optimize.optimize(data, enforce, null);
+      if(!all) {
+        Optimize.optimize(data, enforce, null);
+      } else if(data.inMemory()) {
+        // replace the main-memory instance with the rebuilt one
+        qc.resources.replace(data, OptimizeAll.optimizeAll(data, qc.context, options, null));
+      } else {
+        OptimizeAll.optimizeAll(data, qc.context, options, null);
+        // remove old database reference
+        qc.resources.remove(meta.name, qc);
+      }
     } catch(final IOException ex) {
       throw UPDBERROR_X.get(info, ex);
     }
-
-    // remove old database reference
-    if(all) qc.resources.remove(meta.name, qc);
   }
 
   @Override
diff --git a/basex-core/src/main/java/org/basex/query/up/primitives/db/DBPut.java b/basex-core/src/main/java/org/basex/query/up/primitives/db/DBPut.java
index 58c9ecf60696b27959f6f00a1cec3238c1783e26..aa96fa981e36127c12c77475c9667e3f7acad16d 100644
--- a/basex-core/src/main/java/org/basex/query/up/primitives/db/DBPut.java
+++ b/basex-core/src/main/java/org/basex/query/up/primitives/db/DBPut.java
@@ -8,7 +8,6 @@ import java.io.*;
 import org.basex.core.*;
 import org.basex.data.*;
 import org.basex.index.resource.*;
-import org.basex.io.*;
 import org.basex.io.out.DataOutput;
 import org.basex.query.*;
 import org.basex.query.func.*;
@@ -41,11 +40,16 @@ public final class DBPut extends DBUpdate {
 
   @Override
   public void apply() throws QueryException {
+    final DataFiles files = data.meta.files();
     for(final byte[] path : paths) {
-      final IOFile bin = data.meta.file(string(path), ResourceType.VALUE);
-      if(bin.isDir()) throw DB_PATH_DIR_X.get(info, path);
-      try(DataOutput out = new DataOutput(bin)) {
-        Stores.write(out, paths.get(path), info);
+      final String pth = string(path);
+      if(data.resources.isDir(pth, ResourceType.VALUE)) throw DB_PATH_DIR_X.get(info, path);
+      try {
+        files.write(files.file(pth, ResourceType.VALUE), os -> {
+          final DataOutput out = new DataOutput(os);
+          Stores.write(out, paths.get(path), info);
+          out.flush();
+        });
       } catch(final IOException ex) {
         throw UPDBPUT_X.get(info, path).cause(ex);
       }
diff --git a/basex-core/src/main/java/org/basex/query/up/primitives/db/DBPutBinary.java b/basex-core/src/main/java/org/basex/query/up/primitives/db/DBPutBinary.java
index 9acf04ff06a4714264fbbb14fdfb505307a9a351..a6a461866d2a4d349fba872585f3ee11e7222c5f 100644
--- a/basex-core/src/main/java/org/basex/query/up/primitives/db/DBPutBinary.java
+++ b/basex-core/src/main/java/org/basex/query/up/primitives/db/DBPutBinary.java
@@ -40,13 +40,14 @@ public final class DBPutBinary extends DBUpdate {
 
   @Override
   public void apply() throws QueryException {
+    final DataFiles files = data.meta.files();
     for(final byte[] path : paths) {
-      final IOFile bin = data.meta.file(string(path), ResourceType.BINARY);
-      if(bin.isDir()) throw DB_PATH_DIR_X.get(info, path);
+      final String pth = string(path);
+      if(data.resources.isDir(pth, ResourceType.BINARY)) throw DB_PATH_DIR_X.get(info, path);
       final Object source = paths.get(path);
       try(InputStream is = source instanceof final Bin b ? b.input(info) :
           ((IO) source).inputStream()) {
-        bin.write(is);
+        files.write(files.file(pth, ResourceType.BINARY), is::transferTo);
       } catch(final IOException ex) {
         throw UPDBPUT_X.get(info, path).cause(ex);
       }
diff --git a/basex-core/src/main/java/org/basex/query/up/primitives/db/DBRename.java b/basex-core/src/main/java/org/basex/query/up/primitives/db/DBRename.java
index f56b7e7b125c552ed8dea467f564157584cea377..05ae4c0995df5eb5283057feed485cfd74355994 100644
--- a/basex-core/src/main/java/org/basex/query/up/primitives/db/DBRename.java
+++ b/basex-core/src/main/java/org/basex/query/up/primitives/db/DBRename.java
@@ -7,7 +7,6 @@ import java.util.*;
 import java.util.Map.Entry;
 
 import org.basex.data.*;
-import org.basex.io.*;
 import org.basex.query.*;
 import org.basex.query.func.*;
 import org.basex.query.up.primitives.*;
@@ -37,12 +36,17 @@ public final class DBRename extends DBUpdate {
 
   @Override
   public void apply() throws QueryException {
+    final DataFiles files = data.meta.files();
+    // a file cannot be moved onto itself: reject the update before any file is changed
     for(final Entry<String, String> entry : map.entrySet()) {
-      final IOFile src = new IOFile(entry.getKey()), trg = new IOFile(entry.getValue());
-      if(src.exists()) {
-        trg.delete();
+      final String src = entry.getKey(), trg = entry.getValue();
+      if(src.equals(trg) && files.exists(src)) throw UPDBPUT_X.get(info, trg);
+    }
+    for(final Entry<String, String> entry : map.entrySet()) {
+      final String src = entry.getKey(), trg = entry.getValue();
+      if(files.exists(src)) {
         try {
-          src.moveTo(trg, false);
+          files.move(src, trg, true);
         } catch(final IOException ex) {
           throw UPDBPUT_X.get(info, trg).cause(ex);
         }
diff --git a/basex-core/src/main/java/org/basex/util/ft/StopWords.java b/basex-core/src/main/java/org/basex/util/ft/StopWords.java
index ed49d8df14b9db79468fa2b441bd10bb5849954b..150011ca8b9198eb3339f0e3b7ad1cf1c94cac5a 100644
--- a/basex-core/src/main/java/org/basex/util/ft/StopWords.java
+++ b/basex-core/src/main/java/org/basex/util/ft/StopWords.java
@@ -42,7 +42,7 @@ public final class StopWords {
    */
   private StopWords(final Data data, final String file) throws IOException {
     if(!file.isEmpty()) read(IO.get(file), false);
-    try(DataOutput out = new DataOutput(data.meta.dbFile(DATASWL))) {
+    try(DataOutput out = data.meta.output(DATASWL)) {
       set.write(out);
     }
     data.meta.swsource = file;
@@ -80,7 +80,7 @@ public final class StopWords {
    */
   public static void copy(final Data source, final Data target) throws IOException {
     if(stored(source, target.meta.stopwords)) {
-      source.meta.dbFile(DATASWL).copyTo(target.meta.dbFile(DATASWL));
+      target.meta.copy(source.meta, DATASWL);
       target.meta.swsource = source.meta.swsource;
     }
   }
@@ -100,8 +100,7 @@ public final class StopWords {
    * @return result of check
    */
   private static boolean stored(final Data data, final String path) {
-    return data != null && !data.inMemory() && path.equals(data.meta.swsource) &&
-        data.meta.dbFile(DATASWL).exists();
+    return data != null && path.equals(data.meta.swsource) && data.meta.exists(DATASWL);
   }
 
   /**
@@ -114,12 +113,9 @@ public final class StopWords {
     final String path = data.meta.stopwords;
     if(path.isEmpty()) return sw;
 
-    final IOFile file = data.meta.dbFile(DATASWL);
     try {
-      if(data.inMemory()) {
-        sw.read(IO.get(path), false);
-      } else if(file.exists()) {
-        try(DataInput in = new DataInput(file)) {
+      if(data.meta.exists(DATASWL)) {
+        try(DataInput in = data.meta.input(DATASWL)) {
           sw.set.read(in);
         }
       }

__SHIPD_SOLUTION_CONTENT__

EOSCRIPT

cd basex-kh7e4v997jcrtam5zzazf6m04s8ka12z

# docker build -t olympus-challenge .
# docker run -it --network=none olympus-challenge
