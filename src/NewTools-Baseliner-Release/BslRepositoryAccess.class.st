"
I am the only object through which the release of a project reaches git and GitHub. I answer what a release needs to know about a repository (its tags, the commits after a tag, the branch checked out, whether it has changes not committed or commits not pushed, whether it is behind its remote, whether the user may push to it), I find which clone holds a baseline (`projectUrlOfBaseline:`, the repository of the root of a release), and I clone and fetch it. For a release I write to it: I answer its baseline loaded in the image as a document that writes each change into its class (`baselineDocumentNamed:of:`), commit that baseline (`commit:baselineNamed:message:`), push its branch (`push:`), tag its head (`tag:as:`) and push a tag (`pushTag:of:`); each signals an error when it fails.

A repository is named by its project URL, `type://owner/name` (for example `github://pharo-spec/NewTools-Baseliner`): the repository description of a baseline without its version and path.

## Examples

```
BslRepositoryAccess exampleRecordedFacts
```

## Design Rationale

- I am abstract so that the release tree, plan and runner never depend on Iceberg: `BslIcebergRepositoryAccess` answers from the clones of the image, `BslRecordedRepositoryAccess` from facts given up front, the way MVS has `MetacelloMVSRepositorySource` and `MetacelloMVSRecordedSource`.
- I answer facts (Iceberg tags, subject lines, booleans). Interpreting them (the state of a project in a release) belongs to my clients; only `currentVersionTagOf:` is defined here, once for all: among the tags on the checked-out head or behind it (`isTag:checkedOutIn:`), the one whose name is the highest strict version (`IceTag>>semanticVersion`).
- Push rights are one of three symbols, `#granted`, `#denied` and `#unknown`, because a host other than GitHub cannot tell, and a release treats an unknown right differently from a denied one.

## Usage

Asking about a repository that this machine has not cloned signals `NotFound`; `isCloned:`, `clone:` and `pushRightsOf:` do not need a clone. Questions about the branch, the unpushed commits and being behind are about the branch checked out, the release candidate; `isBehind:` is as of the last `fetch:`.
"
Class {
	#name : 'BslRepositoryAccess',
	#superclass : 'Object',
	#category : 'NewTools-Baseliner-Release',
	#package : 'NewTools-Baseliner-Release'
}

{ #category : 'examples' }
BslRepositoryAccess class >> exampleRecordedFacts [
	"What a release asks about the repository of Clap, answered by a recorded access: two commits after its current version, and behind its remote"

	<example>
	| access url |
	access := BslRecordedRepositoryAccess instanceClap.
	url := 'github://pharo-contributions/Clap'.
	^ {
		  (#branch -> (access branchOf: url)).
		  (#currentVersionTag -> (access currentVersionTagOf: url)).
		  (#commitsSinceCurrentVersionTag -> (access commitsOf: url since: (access currentVersionTagOf: url) name)).
		  (#hasUncommittedChanges -> (access hasUncommittedChanges: url)).
		  (#hasUnpushedCommits -> (access hasUnpushedCommits: url)).
		  (#isBehind -> (access isBehind: url)).
		  (#pushRights -> (access pushRightsOf: url)) } asOrderedDictionary inspect
]

{ #category : 'writing' }
BslRepositoryAccess >> baselineDocumentNamed: aProjectName of: aProjectUrl [
	"A BslBaselineDocument on BaselineOf<aProjectName> at the head of the clone of aProjectUrl, saving where the next commit takes it; nil when there is none"

	^ self subclassResponsibility
]

{ #category : 'accessing' }
BslRepositoryAccess >> branchOf: aProjectUrl [
	"The name of the branch checked out in the clone of aProjectUrl: the release candidate. nil when no branch is checked out (detached head)"

	^ self subclassResponsibility
]

{ #category : 'operations' }
BslRepositoryAccess >> clone: aProjectUrl [
	"Clone aProjectUrl as Metacello would, unless this machine already has a clone"

	^ self subclassResponsibility
]

{ #category : 'writing' }
BslRepositoryAccess >> commit: aProjectUrl baselineNamed: aProjectName message: aString [
	"Commit the saved baseline BaselineOf<aProjectName> in the clone of aProjectUrl, with aString as message"

	^ self subclassResponsibility
]

{ #category : 'accessing' }
BslRepositoryAccess >> commitsOf: aProjectUrl since: aTagName [
	"The subject lines of the commits of the checked-out head of the clone of aProjectUrl that aTagName does not contain, the newest first"

	^ self subclassResponsibility
]

{ #category : 'accessing' }
BslRepositoryAccess >> currentVersionTagOf: aProjectUrl [
	"The version of what the clone of aProjectUrl has checked out: its tag with the highest version (an IceTag named vX.Y.Z) on its head or behind it, not one of another branch; nil when it has none"

	| versionTags |
	versionTags := (self tagsOf: aProjectUrl) select: [ :each |
		               each isVersionTag and: [ self isTag: each checkedOutIn: aProjectUrl ] ].
	^ versionTags ifEmpty: [ nil ] ifNotEmpty: [ versionTags detectMax: [ :each | each semanticVersion ] ]
]

{ #category : 'operations' }
BslRepositoryAccess >> fetch: aProjectUrl [
	"Bring the remote branches and tags of the clone of aProjectUrl up to date"

	^ self subclassResponsibility
]

{ #category : 'accessing' }
BslRepositoryAccess >> hasUncommittedChanges: aProjectUrl [
	"Whether code of the clone of aProjectUrl was changed in the image and not committed"

	^ self subclassResponsibility
]

{ #category : 'accessing' }
BslRepositoryAccess >> hasUnpushedCommits: aProjectUrl [
	"Whether the checked-out branch of the clone of aProjectUrl has commits that its remote branch does not have, or no remote branch at all"

	^ self subclassResponsibility
]

{ #category : 'accessing' }
BslRepositoryAccess >> icebergRepositoryOf: aProjectUrl [
	"The Iceberg repository holding the clone of aProjectUrl, to open tools on it; nil when there is none or I do not read Iceberg"

	^ nil
]

{ #category : 'accessing' }
BslRepositoryAccess >> isBehind: aProjectUrl [
	"Whether the remote branch of the checked-out branch of aProjectUrl has commits the branch does not have, as of the last fetch"

	^ self subclassResponsibility
]

{ #category : 'accessing' }
BslRepositoryAccess >> isCloned: aProjectUrl [
	"Whether this machine has a clone of aProjectUrl (type://owner/name, without version nor path)"

	^ self subclassResponsibility
]

{ #category : 'accessing' }
BslRepositoryAccess >> isTag: aTag checkedOutIn: aProjectUrl [
	"Whether the commit of aTag is the head of the clone of aProjectUrl or one of its ancestors"

	^ self subclassResponsibility
]

{ #category : 'private' }
BslRepositoryAccess >> isTag: aTag moreRecentThan: anotherTag in: aProjectUrl [
	"Whether aTag comes before anotherTag among the recent tags of aProjectUrl"

	| recency otherRecency |
	recency := self recencyOfTag: aTag in: aProjectUrl.
	otherRecency := self recencyOfTag: anotherTag in: aProjectUrl.
	recency = otherRecency ifFalse: [ ^ recency > otherRecency ].
	aTag isVersionTag = anotherTag isVersionTag ifFalse: [ ^ aTag isVersionTag ].
	aTag isVersionTag ifTrue: [ ^ aTag semanticVersion >= anotherTag semanticVersion ].
	^ aTag name >= anotherTag name
]

{ #category : 'accessing' }
BslRepositoryAccess >> projectUrlOfBaseline: aBaselineClassName [
	"The repository (github://owner/name) of the clone holding the package aBaselineClassName, where the root of a release is tagged; nil when no clone holds it. A clone whose origin is not on a known host answers the URL of its origin"

	^ self subclassResponsibility
]

{ #category : 'writing' }
BslRepositoryAccess >> push: aProjectUrl [
	"Push the checked-out branch of the clone of aProjectUrl to its remote"

	^ self subclassResponsibility
]

{ #category : 'accessing' }
BslRepositoryAccess >> pushRightsOf: aProjectUrl [
	"Whether the user may push to aProjectUrl: #granted, #denied, or #unknown when the host cannot tell"

	^ self subclassResponsibility
]

{ #category : 'writing' }
BslRepositoryAccess >> pushTag: aTagName of: aProjectUrl [
	"Push the tag aTagName of the clone of aProjectUrl to its remote"

	^ self subclassResponsibility
]

{ #category : 'private' }
BslRepositoryAccess >> recencyOfTag: aTag in: aProjectUrl [
	"A magnitude ordering the tags of aProjectUrl by the age of their commit, the most recent being the highest"

	^ self subclassResponsibility
]

{ #category : 'accessing' }
BslRepositoryAccess >> recentTagNamesOf: aProjectUrl count: anInteger [
	"The names of at most anInteger tags of the clone of aProjectUrl, the most recent first, to choose a newer one to pin. Among the tags of a same commit, its vX.Y.Z ones come first, the highest first"

	| sorted |
	sorted := (self tagsOf: aProjectUrl) asArray sort: [ :a :b | self isTag: a moreRecentThan: b in: aProjectUrl ].
	^ (sorted first: (anInteger min: sorted size)) collect: [ :each | each name ]
]

{ #category : 'private' }
BslRepositoryAccess >> repositoryNotFound: aProjectUrl [

	^ NotFound signalFor: aProjectUrl
]

{ #category : 'writing' }
BslRepositoryAccess >> tag: aProjectUrl as: aTagName [
	"Tag the checked-out commit of the clone of aProjectUrl; an error when the tag exists"

	^ self subclassResponsibility
]

{ #category : 'accessing' }
BslRepositoryAccess >> tagsOf: aProjectUrl [
	"The tags (IceTag) of the clone of aProjectUrl"

	^ self subclassResponsibility
]
