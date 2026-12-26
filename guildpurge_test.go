package database

import (
	"os"
	"path/filepath"
	"regexp"
	"slices"
	"strings"
	"testing"
)

var createTablePattern = regexp.MustCompile(`(?is)CREATE TABLE IF NOT EXISTS\s+"?(\w+)"?\s*\((.*?)\);`)

func TestGuildPurgeCoversGuildScopedTables(t *testing.T) {
	handled := slices.Concat(guildPurgeTables, guildPurgeLegacy)
	for _, indirect := range guildPurgeIndirect {
		handled = append(handled, indirect.table)
	}
	for table := range guildPurgeExempt {
		handled = append(handled, table)
	}

	var files []string
	for _, pattern := range []string{"*.go", "sql/*/schema.sql"} {
		matches, err := filepath.Glob(pattern)
		if err != nil {
			t.Fatal(err)
		}
		if len(matches) == 0 {
			t.Fatalf("no files match %s", pattern)
		}
		files = append(files, matches...)
	}

	var checked int
	for _, file := range files {
		if strings.HasSuffix(file, "_test.go") {
			continue
		}

		source, err := os.ReadFile(file)
		if err != nil {
			t.Fatal(err)
		}

		for _, match := range createTablePattern.FindAllStringSubmatch(string(source), -1) {
			table, columns := match[1], match[2]
			if !strings.Contains(columns, "guild_id") {
				continue
			}

			checked++
			if !slices.Contains(handled, table) {
				t.Errorf("%s (%s) has a guild_id column but is neither purged nor exempt", table, file)
			}
		}
	}

	if checked == 0 {
		t.Fatal("no guild-scoped tables found, the schema pattern no longer matches")
	}
	t.Logf("checked %d guild-scoped tables", checked)
}
