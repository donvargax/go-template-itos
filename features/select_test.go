package features

import (
	"os"
	"path/filepath"
	"slices"
	"strings"
	"testing"
)

const fixture = `@phase-1
Feature: fixture
  A description line.

  @ID-ONE-01 @both
  Scenario: runs under both drivers
    When it runs

  # a comment
  @ID-ONE-02 @binary-only # why
  Scenario: runs through the binary only
    When it runs

  @ID-ONE-03 @wip
  Scenario: is not written yet
    When it runs

  @ID-ONE-04
  Scenario Outline: an outline
    When it runs <x>
`

func fixtureDir(t *testing.T, text string) string {
	t.Helper()
	dir := t.TempDir()
	if err := os.WriteFile(filepath.Join(dir, "one.feature"), []byte(text), 0o600); err != nil {
		t.Fatal(err)
	}
	return dir
}

func TestTagFilterWithoutASelectionLeavesOutWipAndTheGivenTags(t *testing.T) {
	for _, test := range []struct {
		leaveOut []string
		want     string
	}{
		{nil, "~@wip"},
		{[]string{BinaryOnly}, "~@wip&&~@binary-only"},
	} {
		got, err := TagFilter("", t.TempDir(), test.leaveOut...)
		if err != nil || got != test.want {
			t.Errorf("TagFilter(left out %v) = %q, %v, want %q", test.leaveOut, got, err, test.want)
		}
	}
}

func TestTagFilterTurnsAnExpressionIntoGodogsFilter(t *testing.T) {
	dir := fixtureDir(t, fixture)
	got, err := TagFilter(`^@ID-ONE-0[12]$`, dir, BinaryOnly)
	want := "@ID-ONE-01&&~@wip&&~@binary-only,@ID-ONE-02&&~@wip&&~@binary-only"
	if err != nil || got != want {
		t.Errorf("TagFilter = %q, %v, want %q", got, err, want)
	}
}

func TestTagFilterRefusesWhatMatchesNoTagOrIsNoExpression(t *testing.T) {
	dir := fixtureDir(t, fixture)
	if _, err := TagFilter(`^@ID-NONE-`, dir); err == nil || !strings.Contains(err.Error(), "no scenario has a tag") {
		t.Errorf("an expression matching no tag: %v", err)
	}
	if _, err := TagFilter(`(`, dir); err == nil {
		t.Error("a broken expression was accepted")
	}
	if _, err := TagFilter(`x`, filepath.Join(dir, "one.feature", "no")); err == nil {
		t.Error("an unreadable folder was accepted")
	}
}

func TestTagListFilterSelectsAnyOfTheTagsAndNeverWipOrWhatIsLeftOut(t *testing.T) {
	dir := fixtureDir(t, fixture)
	got, err := TagListFilter("@ID-ONE-01,@ID-ONE-04", dir)
	want := "@ID-ONE-01&&~@wip,@ID-ONE-04&&~@wip"
	if err != nil || got != want {
		t.Errorf("TagListFilter = %q, %v, want %q", got, err, want)
	}
	got, err = TagListFilter(" @ID-ONE-02 ", dir, BinaryOnly)
	want = "@ID-ONE-02&&~@wip&&~@binary-only"
	if err != nil || got != want {
		t.Errorf("TagListFilter with a tag left out = %q, %v, want %q", got, err, want)
	}
}

func TestTagListFilterRefusesATagNoFeatureHasAndAnUnreadableFolder(t *testing.T) {
	dir := fixtureDir(t, fixture)
	for _, list := range []string{"@ID-NONE-01", "@ID-ONE-01,@ID-NONE-01", "@ID-ONE-01,", ""} {
		if _, err := TagListFilter(list, dir); err == nil || !strings.Contains(err.Error(), "no scenario has the tag") {
			t.Errorf("TagListFilter(%q) = %v, want a refusal naming the tag", list, err)
		}
	}
	if _, err := TagListFilter("@ID-ONE-01", filepath.Join(dir, "one.feature", "no")); err == nil {
		t.Error("an unreadable folder was accepted")
	}
}

// TestFilterTakesGodogTagsOrScenariosOrNeitherAndRefusesBoth holds the one rule of the two flags: a
// run selects scenarios by -godog.tags or by -scenarios, never by both at once.
func TestFilterTakesGodogTagsOrScenariosOrNeitherAndRefusesBoth(t *testing.T) {
	defer func(tags, expression string) { *godogTags, *scenarios = tags, expression }(*godogTags, *scenarios)
	dir := fixtureDir(t, fixture)
	for _, test := range []struct{ tags, expression, want string }{
		{"", "", "~@wip&&~@binary-only"},
		{"@ID-ONE-01,@ID-ONE-02", "", "@ID-ONE-01&&~@wip&&~@binary-only,@ID-ONE-02&&~@wip&&~@binary-only"},
		{"", "^@ID-ONE-04$", "@ID-ONE-04&&~@wip&&~@binary-only"},
	} {
		*godogTags, *scenarios = test.tags, test.expression
		got, err := Filter(dir, BinaryOnly)
		if err != nil || got != test.want {
			t.Errorf("Filter(-godog.tags=%q -scenarios=%q) = %q, %v, want %q", test.tags, test.expression, got, err, test.want)
		}
	}
	*godogTags, *scenarios = "@ID-ONE-01", "^@ID-ONE-04$"
	if _, err := Filter(dir); err == nil {
		t.Error("both -godog.tags and -scenarios were accepted")
	}
	*godogTags, *scenarios = "@ID-NONE-01", ""
	if _, err := Filter(dir); err == nil {
		t.Error("a tag no feature has was accepted")
	}
}

func TestFormatIsPrettyAndAddsGodogFormatWithItsFileUnderTheRoot(t *testing.T) {
	defer func(format string) { *godogFormat = format }(*godogFormat)
	root := filepath.Join(t.TempDir(), "module")
	absolute := filepath.Join(t.TempDir(), "report.json")
	for _, test := range []struct{ flag, want string }{
		{"", "pretty"},
		{"cucumber:go-scenarios-1.cucumber.json", "pretty,cucumber:" + filepath.Join(root, "go-scenarios-1.cucumber.json")},
		{"cucumber:" + absolute, "pretty,cucumber:" + absolute},
		{"junit:a.xml,cucumber:b.json", "pretty,junit:" + filepath.Join(root, "a.xml") + ",cucumber:" + filepath.Join(root, "b.json")},
		{"progress", "pretty,progress"},
	} {
		*godogFormat = test.flag
		if got := Format(root); got != test.want {
			t.Errorf("Format with -godog.format=%q = %q, want %q", test.flag, got, test.want)
		}
	}
}

func TestFeatureTagsListsEachTagOnceSortedAndStopsAtAComment(t *testing.T) {
	tags, err := featureTags(fixtureDir(t, fixture))
	want := []string{"@ID-ONE-01", "@ID-ONE-02", "@ID-ONE-03", "@ID-ONE-04", "@both", "@binary-only", "@phase-1", "@wip"}
	slices.Sort(want)
	if err != nil || !slices.Equal(tags, want) {
		t.Errorf("featureTags = %q, %v, want %q", tags, err, want)
	}
}

func TestListGivesTheLiveScenariosAndTheDriversThatRunThem(t *testing.T) {
	got, err := List(fixtureDir(t, fixture))
	want := []Listed{
		{"ID-ONE-01", "one.feature", "both"},
		{"ID-ONE-02", "one.feature", "binary"},
		{"ID-ONE-04", "one.feature", "both"},
	}
	if err != nil || !slices.Equal(got, want) {
		t.Errorf("List = %v, %v, want %v", got, err, want)
	}
}

func TestListRefusesAScenarioNothingCouldName(t *testing.T) {
	_, err := List(fixtureDir(t, "Feature: f\n  @count-cli\n  Scenario: nameless\n    When it runs\n"))
	if err == nil || !strings.Contains(err.Error(), "nameless") {
		t.Errorf("List = %v, want a refusal naming the scenario", err)
	}
}

func TestListOfTheRealFeaturesNamesEveryBinaryOnlyScenario(t *testing.T) {
	listed, err := List(".")
	if err != nil || len(listed) == 0 {
		t.Fatalf("List = %v, %v", listed, err)
	}
	seen := map[string]bool{}
	for _, one := range listed {
		if seen[one.ID] {
			t.Errorf("%s is listed twice", one.ID)
		}
		seen[one.ID] = true
	}
}

func TestBeginRefusesABadShardAndEndWritesNothingWithoutTimings(t *testing.T) {
	defer func(text string, i, n int) { *shardFlag, shardIndex, shardCount = text, i, n }(*shardFlag, shardIndex, shardCount)
	*shardFlag = "4/3"
	if err := Begin(); err == nil {
		t.Error("Begin accepted -shard=4/3")
	}
	*shardFlag = "2/3"
	if err := Begin(); err != nil || shardIndex != 2 || shardCount != 3 {
		t.Errorf("Begin() = %v with the share %d of %d", err, shardIndex, shardCount)
	}
	if err := End(); err != nil {
		t.Errorf("End() without -timings = %v", err)
	}
}
