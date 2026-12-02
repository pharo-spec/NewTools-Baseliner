"
I am one project in a `BslReleaseTree`: its name, its repository as its parents declare it (with the tag they pin), its current version (the highest `vX.Y.Z` tag on the head of its clone or behind it) and the commits after it, its state in a release with the reason, the projects I depend on (`children`) and those that depend on me (`parents`).

My state is one of the following; the class comment of `BslReleaseTree` lists the checks giving each one, and the reasons.

- `#upToDate`: no commit after my current version; nothing to release.
- `#needsRelease`: commits after my current version (or no version yet), and everything is ready for a new version. The only state the user may select (`isSelectable`). With `isRightsUnknown`, it is not known whether the user may push.
- `#notReady`: my repository cannot be tagged now (no branch, changes not committed, commits not pushed, no clone, clone or fetch failed); the reason says what to do.
- `#behind`: my remote has commits my clone has not: pull first.
- `#readOnly`: I need a release but the user may not push to my repository.
- `#hasErrors`: my baseline has errors at level 1; the reason is the first one.
- `#notSupported`: I am not a well-behaved project yet, and the reason says why; my parents keep their pin on me.

Every error and warning about my release is a `BslFinding` (`findings`, `errors`, `warnings`, `addFinding:`). The reason of a blocking state is an error finding whose kind is that state (`#notSupported`, `#notReady`, `#behind`, `#hasErrors`), and `reason` answers the text of my first error. Only errors prevent my release (`isSelectable`); warnings, such as unknown push rights (`#rightsUnknown`) or a declaration with `baseline:with:` (`#baselineDeclaration`), are shown after my state, as `(warning: ...)`.

## Examples

```
BslReleaseNode instanceNeedingRelease
```

## Usage

Created and given my state by `BslReleaseTree>>build`, once: my state is not changed afterwards, and a tree read again (after a refresh or a change of selection) has new nodes. A tree shares one node per project between all its parents. `stateText` is my state as the release window will show it, e.g. `needs release: 2 commits after v1.0.0 (push rights unknown)`.
"
Class {
	#name : 'BslReleaseNode',
	#superclass : 'Object',
	#instVars : [
		'name',
		'repository',
		'state',
		'commits',
		'children',
		'parents',
		'currentTag',
		'findings',
		'declarationName',
		'aliases'
	],
	#category : 'NewTools-Baseliner-Release',
	#package : 'NewTools-Baseliner-Release'
}

{ #category : 'instances' }
BslReleaseNode class >> instanceNeedingRelease [
	"Clap, pinned to v1.0.0 by its parent, with two commits after it"

	<sampleInstance>
	^ (self named: 'Clap')
		  repository: (BslRepositoryDescription fromString: 'github://pharo-contributions/Clap:v1.0.0/src');
		  currentTag: (IceTag named: 'v1.0.0' inRepository: nil);
		  commits: #( 'Add an option' 'Fix the parser' );
		  beNeedingRelease;
		  yourself
]

{ #category : 'instance creation' }
BslReleaseNode class >> named: aProjectName [

	^ self new
		  setName: aProjectName;
		  yourself
]

{ #category : 'aliases' }
BslReleaseNode >> addAlias: aDeclarationName in: aParentName repository: aRepositoryDescription [
	"The baseline of aParentName declares me as aDeclarationName, with aRepositoryDescription: pinning me again there changes that declaration"

	(aliases anySatisfy: [ :each | each key = aParentName and: [ each value key = aDeclarationName ] ]) ifTrue: [ ^ self ].
	aliases add: aParentName -> (aDeclarationName -> aRepositoryDescription)
]

{ #category : 'accessing' }
BslReleaseNode >> addChild: aNode [

	(children includes: aNode) ifTrue: [ ^ self ].
	children add: aNode.
	aNode parents add: self
]

{ #category : 'findings' }
BslReleaseNode >> addFinding: aFinding [
	"An error or a warning about my release. An error prevents it (isSelectable); a warning is only shown after my state"

	(findings anySatisfy: [ :each | each kind = aFinding kind and: [ each text = aFinding text ] ]) ifFalse: [
		findings add: aFinding ]
]

{ #category : 'aliases' }
BslReleaseNode >> aliases [
	"Every declaration of me, as parent name -> (declaration name -> BslRepositoryDescription)"

	^ aliases
]

{ #category : 'aliases' }
BslReleaseNode >> aliasesIn: aParentName [
	"The declarations of me in the baseline of aParentName, as declaration name -> BslRepositoryDescription; copies are not listed, they follow their source"

	^ (aliases select: [ :each | each key = aParentName ]) collect: [ :each | each value ]
]

{ #category : 'accessing' }
BslReleaseNode >> baselineClassName [
	"The BaselineOf class of my project: my identity in a release. My name is that class without its prefix"

	^ 'BaselineOf' , name
]

{ #category : 'states' }
BslReleaseNode >> beBehind [

	self
		setState: #behind
		reason: 'its remote has commits its clone has not: a release must start from the latest commit. Pull them.'
]

{ #category : 'states' }
BslReleaseNode >> beNeedingRelease [

	self setState: #needsRelease reason: nil
]

{ #category : 'states' }
BslReleaseNode >> beNotReady: aReason [

	self setState: #notReady reason: aReason
]

{ #category : 'states' }
BslReleaseNode >> beNotSupported: aReason [

	self setState: #notSupported reason: aReason
]

{ #category : 'states' }
BslReleaseNode >> beReadOnly [
	"Shown with my commits, as a project needing a release that the user may not push to"

	self setState: #readOnly reason: nil
]

{ #category : 'states' }
BslReleaseNode >> beRightsUnknown [
	"The host could not tell whether the user may push: a release is possible, with a warning"

	self addFinding: (BslFinding warningKind: #rightsUnknown subject: name text: 'push rights unknown')
]

{ #category : 'states' }
BslReleaseNode >> beUpToDate [

	self setState: #upToDate reason: nil
]

{ #category : 'states' }
BslReleaseNode >> beWithErrors: aReason [

	self setState: #hasErrors reason: aReason
]

{ #category : 'accessing' }
BslReleaseNode >> children [

	^ children
]

{ #category : 'accessing' }
BslReleaseNode >> commits [
	"The subject lines of my commits after my current version, newest first; nil when unknown"

	^ commits
]

{ #category : 'accessing' }
BslReleaseNode >> commits: subjectLines [

	commits := subjectLines
]

{ #category : 'printing' }
BslReleaseNode >> commitsText [
	"What changed since my current version, nil when it is unknown"

	currentTag ifNil: [ ^ commits ifNotNil: [ 'no version yet' ] ].
	commits ifNil: [ ^ nil ].
	commits ifEmpty: [ ^ currentTag name ].
	^ '{1} {2} after {3}' format: {
		  commits size.
		  (commits size = 1
			   ifTrue: [ 'commit' ]
			   ifFalse: [ 'commits' ]).
		  currentTag name }
]

{ #category : 'accessing' }
BslReleaseNode >> currentTag [
	"My tag with the highest version (an IceTag), nil when I have none or it is unknown"

	^ currentTag
]

{ #category : 'accessing' }
BslReleaseNode >> currentTag: anIceTag [

	currentTag := anIceTag
]

{ #category : 'accessing' }
BslReleaseNode >> declarationName [
	"The name a parent declares me with, which may be an alias of my project (spec project: 'ClapCore' with: [ spec className: 'BaselineOfClap' ... ]): the name its declarations are found by. My name when I was not read from a declaration"

	^ declarationName ifNil: [ name ]
]

{ #category : 'accessing' }
BslReleaseNode >> declarationName: aString [

	declarationName := aString
]

{ #category : 'printing' }
BslReleaseNode >> detailText [
	"What my state name does not say: why I am in this state (my first error), or what changed since my current version, then my warnings. E.g. '3 commits after v1.0.0 (warning: push rights unknown)'; empty when there is nothing to add"

	^ String streamContents: [ :stream |
		  (self reason ifNil: [ self commitsText ]) ifNotNil: [ :text | stream nextPutAll: text ].
		  self warnings do: [ :each |
			  stream position > 0 ifTrue: [ stream space ].
			  stream
				  nextPutAll: '(warning: ';
				  nextPutAll: each text;
				  nextPut: $) ] ]
]

{ #category : 'findings' }
BslReleaseNode >> errors [

	^ findings select: [ :each | each isError ]
]

{ #category : 'findings' }
BslReleaseNode >> findings [
	"The BslFindings about my release: errors (why I cannot be released) and warnings (what should be fixed without preventing it)"

	^ findings
]

{ #category : 'findings' }
BslReleaseNode >> hasErrors [

	^ findings anySatisfy: [ :each | each isError ]
]

{ #category : 'testing' }
BslReleaseNode >> isNotSupported [

	^ state = #notSupported
]

{ #category : 'testing' }
BslReleaseNode >> isRightsUnknown [

	^ findings anySatisfy: [ :each | each kind = #rightsUnknown ]
]

{ #category : 'testing' }
BslReleaseNode >> isRoot [

	^ parents isEmpty
]

{ #category : 'testing' }
BslReleaseNode >> isSelectable [
	"Whether the user may choose to release me: I need a release and no error prevents it; warnings do not"

	^ state = #needsRelease and: [ self hasErrors not ]
]

{ #category : 'accessing' }
BslReleaseNode >> name [

	^ name
]

{ #category : 'accessing' }
BslReleaseNode >> parents [

	^ parents
]

{ #category : 'accessing' }
BslReleaseNode >> pinnedTagName [
	"The tag my parents load, nil for the root"

	^ repository ifNotNil: [ repository version ]
]

{ #category : 'printing' }
BslReleaseNode >> printOn: aStream [

	aStream
		nextPutAll: name;
		nextPutAll: ' (';
		nextPutAll: self stateText;
		nextPut: $)
]

{ #category : 'accessing' }
BslReleaseNode >> projectUrl [
	"github://owner/name, as BslRepositoryAccess names my repository; nil when my repository is not understood"

	^ repository ifNotNil: [ repository projectUrl ]
]

{ #category : 'accessing' }
BslReleaseNode >> reason [
	"Why I am in my state, when it is not obvious from it: the text of my first error"

	^ self errors ifEmpty: [ nil ] ifNotEmpty: [ :errors | errors first text ]
]

{ #category : 'accessing' }
BslReleaseNode >> repository [
	"My repository (a BslRepositoryDescription): for a dependency as its parents declare it, naming the tag they pin; for the root without version"

	^ repository
]

{ #category : 'accessing' }
BslReleaseNode >> repository: aRepositoryDescription [

	repository := aRepositoryDescription
]

{ #category : 'initialization' }
BslReleaseNode >> setName: aProjectName [

	name := aProjectName.
	findings := OrderedCollection new.
	aliases := OrderedCollection new.
	children := OrderedCollection new.
	parents := OrderedCollection new
]

{ #category : 'states' }
BslReleaseNode >> setState: aSymbol reason: aReason [
	"My state; aReason, when given, is an error finding of kind aSymbol: it prevents my release"

	state := aSymbol.
	aReason ifNotNil: [ self addFinding: (BslFinding errorKind: aSymbol subject: name text: aReason) ]
]

{ #category : 'accessing' }
BslReleaseNode >> state [
	"#upToDate, #needsRelease, #notReady, #behind, #readOnly, #hasErrors or #notSupported"

	^ state
]

{ #category : 'printing' }
BslReleaseNode >> stateName [

	^ {
		  (#upToDate -> 'up to date').
		  (#needsRelease -> 'needs release').
		  (#notReady -> 'not ready').
		  (#behind -> 'behind').
		  (#readOnly -> 'read only').
		  (#hasErrors -> 'has errors').
		  (#notSupported -> 'not supported yet') } asDictionary at: state ifAbsent: [ 'unknown' ]
]

{ #category : 'printing' }
BslReleaseNode >> stateText [
	"My state as the release window shows it, e.g. 'needs release: 3 commits after v1.0.0'"

	| details |
	details := self detailText.
	^ String streamContents: [ :stream |
		  stream nextPutAll: self stateName.
		  details ifNotEmpty: [
			  stream nextPutAll: ((details beginsWith: '(')
				   ifTrue: [ ' ' ]
				   ifFalse: [ ': ' ]).
			  stream nextPutAll: details ] ]
]

{ #category : 'findings' }
BslReleaseNode >> warnings [
	"What should be fixed but does not prevent a release, such as a declaration with baseline:with: or unknown push rights"

	^ findings select: [ :each | each isWarning ]
]
