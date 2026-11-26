"
I report the dependent projects whose loaded code can change from one load to the next:
- a project without repository (warning `#projectWithoutRepository`): Metacello can only use a project already registered in the image, and the load fails in a fresh image;
- a project loaded from a git host (GitHub, GitLab, Bitbucket) on a branch, on a range of versions, or without any version (warning `#unpinnedProject`): each load takes the commit the branch points at that day, or the newest tag the range matches (`v1.x` or `v1.x.x` load `v1.3.0` once it is released), so a load that worked yesterday can break today.

A version is pinned only when it is a tag (`v1.2.0`, `v1.2.0-beta.1`) or a commit: a range of tags (`v1.x`, `v1.x.x`, `v1.*`) is not.

For example:

```
spec baseline: 'Bloc' with: [ spec repository: 'github://pharo-graphics/Bloc:master/src' ].
spec baseline: 'Toplo' with: [ spec repository: 'github://pharo-graphics/Toplo:v1.x.x/src' ].
spec baseline: 'Clap' with: [ spec repository: 'github://pharo-contributions/clap-st/src' ].
spec baseline: 'Roassal' with: [ spec loads: #( 'Core' ) ].
spec baseline: 'Microdown' with: [ spec repository: 'github://pillar-markup/Microdown:v2.4.1/src' ]
```

I report:
- `The project 'Bloc' follows the branch 'master' of github://pharo-graphics/Bloc:master/src: pin a version, for example a tag such as v1.2.0`
- `The project 'Toplo' follows the versions v1.x.x of github://pharo-graphics/Toplo:v1.x.x/src: each load can take a newer one; pin a version, for example a tag such as v1.2.0`
- `The project 'Clap' is loaded from github://pharo-contributions/clap-st/src, which names no version: pin one, for example a tag such as v1.2.0`
- `The project 'Roassal' has no repository: Metacello loads it only if it is already registered in the image`

`Microdown` is pinned to a tag: nothing is reported for it.

The fix is to give each project a repository with a tag or a commit.

## Examples

```
BslProjectRepositoryCheck exampleProblem
```

## Design Rationale

- These are warnings, not errors: following a branch is sometimes wanted during development (the branch of the Pharo version an image tracks, for instance).

## Implementation Notes

- A name that looks like a version is taken for a tag: a branch named `v2` is not told apart from a tag without asking the host.
- Repositories that are not on a git host (`filetree://`, `http://`...) are not checked for a version.

"
Class {
	#name : 'BslProjectRepositoryCheck',
	#superclass : 'BslCheck',
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

{ #category : 'private - demo' }
BslProjectRepositoryCheck class >> demoDeclarations [

	^ 'spec baseline: ''Bloc'' with: [ spec repository: ''github://pharo-graphics/Bloc:master/src'' ].
		spec baseline: ''Toplo'' with: [ spec repository: ''github://pharo-graphics/Toplo:v1.x.x/src'' ].
		spec baseline: ''Clap'' with: [ spec repository: ''github://pharo-contributions/clap-st/src'' ].
		spec baseline: ''Roassal'' with: [ spec loads: #( ''Core'' ) ].
		spec baseline: ''Microdown'' with: [ spec repository: ''github://pillar-markup/Microdown:v2.4.1/src'' ]'
]

{ #category : 'checking' }
BslProjectRepositoryCheck >> check: aValidationContext [
	"A dependent project without repository, or loaded from a git host without a fixed version: what is loaded then changes with the day of the load"

	aValidationContext loadableSpecs select: [ :spec | spec isProjectReferenceSpec ] thenDo: [ :spec |
		| descriptions |
		descriptions := spec referencedSpec repositoryDescriptions.
		descriptions
			ifEmpty: [
				aValidationContext add: (BslFinding
					 warningKind: #projectWithoutRepository
					 subject: spec name
					 text:
					 ('The project ''{1}'' has no repository: Metacello loads it only if it is already registered in the image' format:
						  { spec name })) ]
			ifNotEmpty: [ descriptions do: [ :each | self checkRepository: each of: spec name in: aValidationContext ] ] ]
]

{ #category : 'checking' }
BslProjectRepositoryCheck >> checkRepository: aDescription of: aString in: aValidationContext [

	(self isGitHosted: aDescription) ifFalse: [ ^ self ].
	(self unpinnedTextFor: (self versionIn: aDescription) of: aString in: aDescription) ifNotNil: [ :text |
		aValidationContext add: (BslFinding warningKind: #unpinnedProject subject: aString text: text) ]
]

{ #category : 'private' }
BslProjectRepositoryCheck >> isGitHosted: aDescription [

	^ #( 'github://' 'gitlab://' 'bitbucket://' ) anySatisfy: [ :each | aDescription beginsWith: each ]
]

{ #category : 'private' }
BslProjectRepositoryCheck >> isPinned: aVersion [
	"A tag such as v1.2.0 or v1.2.0-beta.1, or a commit: what is loaded is always the same"

	^ (aVersion matchesRegex: 'v?\d+(\.\d+)*([-+][\w.]+)?') or: [ aVersion matchesRegex: '[0-9a-f]{7,40}' ]
]

{ #category : 'private' }
BslProjectRepositoryCheck >> isRange: aVersion [
	"A range of tags such as v1.x, v1.x.x or v1.*: Metacello loads the newest tag it matches at the time of the load"

	^ aVersion matchesRegex: 'v?\d+(\.(\d+|x|\*))*'
]

{ #category : 'private' }
BslProjectRepositoryCheck >> unpinnedTextFor: aVersionOrNil of: aString in: aDescription [
	"Why the project aString loaded from aDescription is not pinned, or nil when it is"

	aVersionOrNil ifNil: [
		^ 'The project ''{1}'' is loaded from {2}, which names no version: pin one, for example a tag such as v1.2.0' format: {
			  aString.
			  aDescription } ].
	(self isPinned: aVersionOrNil) ifTrue: [ ^ nil ].
	(self isRange: aVersionOrNil) ifTrue: [
		^ 'The project ''{1}'' follows the versions {2} of {3}: each load can take a newer one; pin a version, for example a tag such as v1.2.0'
			  format: {
				  aString.
				  aVersionOrNil.
				  aDescription } ].
	^ 'The project ''{1}'' follows the branch ''{2}'' of {3}: pin a version, for example a tag such as v1.2.0' format: {
		  aString.
		  aVersionOrNil.
		  aDescription }
]

{ #category : 'private' }
BslProjectRepositoryCheck >> versionIn: aDescription [
	"The version of host://owner/project:version/path, or nil when there is none"

	| rest |
	rest := aDescription copyAfter: $:.
	rest := rest allButFirst: 2.
	(rest includes: $:) ifFalse: [ ^ nil ].
	^ (rest copyAfterLast: $:) copyUpTo: $/
]
