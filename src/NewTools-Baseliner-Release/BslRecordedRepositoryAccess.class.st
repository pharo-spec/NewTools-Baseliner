"
I am a repository access that answers from facts given up front: for each project URL a linear history of commit subject lines, tags on its commits, the branch checked out (or a tag, for a detached head: `repository:detachedAt:`), baselines (Tonel files) at its head and at its tags, push rights and the states not committed, not pushed, behind and not cloned. I record the fetches and the clones I am asked for, and what a release writes (`actions`, in the words of the plan): a changed baseline is recorded at the head, a commit adds a subject line not pushed, a tag tags the head. `repository:failOn:` makes one of these writes fail, as a refused push would. See `BslRepositoryAccess`.

## Examples

```
BslRecordedRepositoryAccess instanceClap
```

## Design Rationale

- The history is linear: the commits after a tag are those after its index. Branches and merges are not needed to tell what a release does.
- By default a declared repository is cloned, on `master`, clean, pushed, up to date, and may be pushed to: a test declares only what differs.

## Usage

Built with `repository:commits:`, then `repository:tag:at:`, `repository:baseline:`, `repository:baseline:at:`, `repository:branch:`, `repository:pushRights:` and the `be…:` messages. Mutable, made for one test or one example. Asking about a repository not declared signals `NotFound`, as asking about one not cloned.
"
Class {
	#name : 'BslRecordedRepositoryAccess',
	#superclass : 'BslRepositoryAccess',
	#instVars : [
		'histories',
		'tags',
		'branches',
		'states',
		'pushRights',
		'fetches',
		'clones',
		'baselines',
		'actions',
		'failures',
		'detachedHeads'
	],
	#category : 'NewTools-Baseliner-Release',
	#package : 'NewTools-Baseliner-Release'
}

{ #category : 'instances' }
BslRecordedRepositoryAccess class >> instanceClap [

	<sampleInstance>
	| url |
	url := 'github://pharo-contributions/Clap'.
	^ self new
		  repository: url commits: #( 'First' 'Add the parser' 'Fix the parser' 'Add an option' );
		  repository: url tag: 'v1.0.0' at: 1;
		  repository: url tag: 'v1.1.0' at: 2;
		  beBehind: url;
		  yourself
]

{ #category : 'recording' }
BslRecordedRepositoryAccess >> actions [
	"What I was asked to write, in order, in the words of the release plan"

	^ actions
]

{ #category : 'writing' }
BslRecordedRepositoryAccess >> baselineDocumentNamed: aProjectName of: aProjectUrl [
	"The baseline recorded at the head of aProjectUrl, saved back there (BslRecordedOrigin); nil when none is recorded"

	^ (self baselineNamed: aProjectName of: aProjectUrl) ifNotNil: [ :definitions |
		  BslBaselineDocument onDefinitions: definitions origin: (BslRecordedOrigin access: self projectUrl: aProjectUrl) ]
]

{ #category : 'accessing' }
BslRecordedRepositoryAccess >> baselineNamed: aProjectName of: aProjectUrl [

	self clonedStatesAt: aProjectUrl.
	^ self baselineNamed: aProjectName of: aProjectUrl atRef: #head
]

{ #category : 'private' }
BslRecordedRepositoryAccess >> baselineNamed: aProjectName of: aProjectUrl atRef: aRef [
	"The definitions of the baseline recorded at aRef, when it is BaselineOf<aProjectName>"

	| definitions className |
	definitions := BslBaselineDocument definitionsFromTonel:
		               ((baselines at: aProjectUrl ifAbsent: [ ^ nil ]) at: aRef ifAbsent: [ ^ nil ]).
	className := 'BaselineOf{1}' format: { aProjectName }.
	(definitions anySatisfy: [ :each | each isClassDefinition and: [ each className = className ] ]) ifFalse: [ ^ nil ].
	^ definitions
]

{ #category : 'recording' }
BslRecordedRepositoryAccess >> beBehind: aProjectUrl [

	(self statesAt: aProjectUrl) add: #behind
]

{ #category : 'recording' }
BslRecordedRepositoryAccess >> beDirty: aProjectUrl [

	(self statesAt: aProjectUrl) add: #dirty
]

{ #category : 'recording' }
BslRecordedRepositoryAccess >> beNotCloned: aProjectUrl [

	(self statesAt: aProjectUrl) add: #notCloned
]

{ #category : 'recording' }
BslRecordedRepositoryAccess >> beUnpushed: aProjectUrl [

	(self statesAt: aProjectUrl) add: #unpushed
]

{ #category : 'accessing' }
BslRecordedRepositoryAccess >> branchOf: aProjectUrl [

	self clonedStatesAt: aProjectUrl.
	^ branches at: aProjectUrl ifAbsent: [ 'master' ]
]

{ #category : 'operations' }
BslRecordedRepositoryAccess >> clone: aProjectUrl [

	(self isCloned: aProjectUrl) ifTrue: [ ^ self ].
	(self statesAt: aProjectUrl) remove: #notCloned.
	clones add: aProjectUrl
]

{ #category : 'private' }
BslRecordedRepositoryAccess >> clonedStatesAt: aProjectUrl [
	"My states of aProjectUrl, which must be cloned as git commands need a clone"

	(self isCloned: aProjectUrl) ifFalse: [ self repositoryNotFound: aProjectUrl ].
	^ self statesAt: aProjectUrl
]

{ #category : 'recording' }
BslRecordedRepositoryAccess >> clones [
	"The project URLs I cloned, in order"

	^ clones
]

{ #category : 'writing' }
BslRecordedRepositoryAccess >> commit: aProjectUrl baselineNamed: aProjectName message: aString [

	self failIfAsked: #commit of: aProjectUrl.
	histories at: aProjectUrl put: ((histories at: aProjectUrl) copyWith: aString).
	self beUnpushed: aProjectUrl.
	self record: 'commit {2} "{1}"' with: aString of: aProjectUrl
]

{ #category : 'accessing' }
BslRecordedRepositoryAccess >> commitsOf: aProjectUrl since: aTagName [
	"The subject lines of the commits after aTagName up to the head, newest first"

	| tagged |
	self clonedStatesAt: aProjectUrl.
	tagged := (self tagsAt: aProjectUrl) at: aTagName ifAbsent: [ NotFound signalFor: aTagName in: aProjectUrl ].
	^ ((histories at: aProjectUrl) copyFrom: tagged + 1 to: (self headIndexOf: aProjectUrl)) reversed
]

{ #category : 'private - writing' }
BslRecordedRepositoryAccess >> failIfAsked: anAction of: aProjectUrl [

	((failures at: aProjectUrl ifAbsent: [ #(  ) ]) includes: anAction) ifTrue: [
		self error: ('{1} of {2} failed (recorded)' format: {
			 anAction.
			 aProjectUrl }) ]
]

{ #category : 'operations' }
BslRecordedRepositoryAccess >> fetch: aProjectUrl [

	self clonedStatesAt: aProjectUrl.
	fetches add: aProjectUrl
]

{ #category : 'recording' }
BslRecordedRepositoryAccess >> fetches [
	"The project URLs I was asked to fetch, in order"

	^ fetches
]

{ #category : 'accessing' }
BslRecordedRepositoryAccess >> hasUncommittedChanges: aProjectUrl [

	^ (self clonedStatesAt: aProjectUrl) includes: #dirty
]

{ #category : 'accessing' }
BslRecordedRepositoryAccess >> hasUnpushedCommits: aProjectUrl [

	^ (self clonedStatesAt: aProjectUrl) includes: #unpushed
]

{ #category : 'private' }
BslRecordedRepositoryAccess >> headIndexOf: aProjectUrl [
	"The index of the commit checked out in the history of aProjectUrl, 1 being the oldest: its last commit, unless the head is detached"

	^ detachedHeads at: aProjectUrl ifAbsent: [ (histories at: aProjectUrl) size ]
]

{ #category : 'initialization' }
BslRecordedRepositoryAccess >> initialize [

	super initialize.
	histories := Dictionary new.
	tags := Dictionary new.
	branches := Dictionary new.
	detachedHeads := Dictionary new.
	states := Dictionary new.
	pushRights := Dictionary new.
	baselines := Dictionary new.
	fetches := OrderedCollection new.
	clones := OrderedCollection new.
	actions := OrderedCollection new.
	failures := Dictionary new
]

{ #category : 'accessing' }
BslRecordedRepositoryAccess >> isBehind: aProjectUrl [

	^ (self clonedStatesAt: aProjectUrl) includes: #behind
]

{ #category : 'accessing' }
BslRecordedRepositoryAccess >> isCloned: aProjectUrl [

	^ ((self statesAt: aProjectUrl) includes: #notCloned) not
]

{ #category : 'accessing' }
BslRecordedRepositoryAccess >> isTag: aTag checkedOutIn: aProjectUrl [

	^ ((self tagsAt: aProjectUrl) at: aTag name) <= (self headIndexOf: aProjectUrl)
]

{ #category : 'accessing' }
BslRecordedRepositoryAccess >> projectUrlOfBaseline: aBaselineClassName [
	"The repository whose recorded head has the baseline aBaselineClassName"

	| projectName |
	projectName := aBaselineClassName allButFirst: 'BaselineOf' size.
	^ baselines keys detect: [ :each | (self baselineNamed: projectName of: each atRef: #head) isNotNil ] ifNone: [ nil ]
]

{ #category : 'writing' }
BslRecordedRepositoryAccess >> push: aProjectUrl [

	self failIfAsked: #push of: aProjectUrl.
	(self clonedStatesAt: aProjectUrl) remove: #unpushed ifAbsent: [ nil ].
	self record: 'push {2}' with: nil of: aProjectUrl
]

{ #category : 'accessing' }
BslRecordedRepositoryAccess >> pushRightsOf: aProjectUrl [

	self statesAt: aProjectUrl.
	^ pushRights at: aProjectUrl ifAbsent: [ #granted ]
]

{ #category : 'writing' }
BslRecordedRepositoryAccess >> pushTag: aTagName of: aProjectUrl [

	self failIfAsked: #pushTag of: aProjectUrl.
	self record: 'push the tag {1} of {2}' with: aTagName of: aProjectUrl
]

{ #category : 'private' }
BslRecordedRepositoryAccess >> recencyOfTag: aTag in: aProjectUrl [
	"The index of its commit in the history of aProjectUrl, 1 being the oldest"

	^ (self tagsAt: aProjectUrl) at: aTag name
]

{ #category : 'private - writing' }
BslRecordedRepositoryAccess >> record: aPattern with: aValue of: aProjectUrl [

	actions add: (aPattern format: {
		 aValue.
		 (aProjectUrl copyAfterLast: $/) })
]

{ #category : 'recording' }
BslRecordedRepositoryAccess >> repository: aProjectUrl baseline: aTonelString [
	"The baseline class, as a Tonel file, at the checked-out head of aProjectUrl"

	self repository: aProjectUrl baseline: aTonelString atRef: #head
]

{ #category : 'recording' }
BslRecordedRepositoryAccess >> repository: aProjectUrl baseline: aTonelString at: aTagName [
	"The baseline class, as a Tonel file, at the tag aTagName of aProjectUrl"

	self repository: aProjectUrl baseline: aTonelString atRef: aTagName
]

{ #category : 'private' }
BslRecordedRepositoryAccess >> repository: aProjectUrl baseline: aTonelString atRef: aRef [

	self statesAt: aProjectUrl.
	(baselines at: aProjectUrl ifAbsentPut: [ Dictionary new ]) at: aRef put: aTonelString
]

{ #category : 'recording' }
BslRecordedRepositoryAccess >> repository: aProjectUrl branch: aBranchName [
	"Check out aBranchName in aProjectUrl, or nothing (a detached head) when it is nil. master by default"

	branches at: aProjectUrl put: aBranchName
]

{ #category : 'recording' }
BslRecordedRepositoryAccess >> repository: aProjectUrl commits: subjectLines [
	"Declare aProjectUrl, cloned, with a linear history: subjectLines from the oldest commit to the checked-out head"

	histories at: aProjectUrl put: subjectLines asArray.
	tags at: aProjectUrl put: Dictionary new.
	states at: aProjectUrl put: Set new
]

{ #category : 'recording' }
BslRecordedRepositoryAccess >> repository: aProjectUrl detachedAt: aTagName [
	"Check out the commit of the tag aTagName of aProjectUrl, without a branch: a detached head"

	branches at: aProjectUrl put: nil.
	detachedHeads at: aProjectUrl put: ((self tagsAt: aProjectUrl) at: aTagName)
]

{ #category : 'recording' }
BslRecordedRepositoryAccess >> repository: aProjectUrl failOn: anAction [
	"Make anAction (#save, #commit, #push, #tag or #pushTag) on aProjectUrl signal an error, as a refused push or a full disk would"

	(failures at: aProjectUrl ifAbsentPut: [ Set new ]) add: anAction
]

{ #category : 'recording' }
BslRecordedRepositoryAccess >> repository: aProjectUrl pushRights: aSymbol [
	"#granted (by default), #denied or #unknown"

	pushRights at: aProjectUrl put: aSymbol
]

{ #category : 'recording' }
BslRecordedRepositoryAccess >> repository: aProjectUrl tag: aTagName at: anIndex [
	"Tag the commit at anIndex of the history of aProjectUrl (1 is the oldest)"

	(self tagsAt: aProjectUrl) at: aTagName put: anIndex
]

{ #category : 'writing' }
BslRecordedRepositoryAccess >> saveBaseline: aTonelString named: aClassName of: aProjectUrl [

	self failIfAsked: #save of: aProjectUrl.
	self repository: aProjectUrl baseline: aTonelString.
	self record: 'save {1} of {2}' with: aClassName of: aProjectUrl
]

{ #category : 'private' }
BslRecordedRepositoryAccess >> statesAt: aProjectUrl [

	^ states at: aProjectUrl ifAbsent: [ self repositoryNotFound: aProjectUrl ]
]

{ #category : 'writing' }
BslRecordedRepositoryAccess >> tag: aProjectUrl as: aTagName [

	self failIfAsked: #tag of: aProjectUrl.
	((self tagsAt: aProjectUrl) includesKey: aTagName) ifTrue: [
		self error: ('{1} already exists in {2}' format: {
			 aTagName.
			 aProjectUrl }) ].
	self repository: aProjectUrl tag: aTagName at: (histories at: aProjectUrl) size.
	self record: 'tag {2} {1}' with: aTagName of: aProjectUrl
]

{ #category : 'private' }
BslRecordedRepositoryAccess >> tagsAt: aProjectUrl [

	^ tags at: aProjectUrl ifAbsent: [ self repositoryNotFound: aProjectUrl ]
]

{ #category : 'accessing' }
BslRecordedRepositoryAccess >> tagsOf: aProjectUrl [
	"Tags known by their name only: they have no repository to answer their commit"

	self clonedStatesAt: aProjectUrl.
	^ (self tagsAt: aProjectUrl) keys collect: [ :each | IceTag named: each inRepository: nil ]
]
