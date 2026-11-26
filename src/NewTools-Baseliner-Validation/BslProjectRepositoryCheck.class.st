"
I report the dependent projects whose loaded code can change from one load to the next: a project without repository (warning `#projectWithoutRepository`), and a project loaded from a git host (GitHub, GitLab, Bitbucket) on a branch or without a version (warning `#unpinnedProject`).

A version is pinned when it is a tag (`v1.2.0`), a range of tags (`v1.x.x`) or a commit.

See `BslCheck` for how checks are run.

## Implementation Notes

- A name that looks like a version is taken for a tag: a branch named `v2` is not told apart from a tag without asking the host.

"
Class {
	#name : 'BslProjectRepositoryCheck',
	#superclass : 'BslCheck',
	#category : 'NewTools-Baseliner-Validation-Checks',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Checks'
}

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

	| version |
	(self isGitHosted: aDescription) ifFalse: [ ^ self ].
	version := self versionIn: aDescription.
	version
		ifNil: [
			aValidationContext add: (BslFinding
				 warningKind: #unpinnedProject
				 subject: aString
				 text: ('The project ''{1}'' is loaded from {2}, which names no version: pin one, for example a tag such as v1.2.0' format: {
					  aString.
					  aDescription })) ]
		ifNotNil: [
			(self isPinned: version) ifFalse: [
				aValidationContext add: (BslFinding
					 warningKind: #unpinnedProject
					 subject: aString
					 text: ('The project ''{1}'' follows the branch ''{2}'' of {3}: pin a version, for example a tag such as v1.2.0' format: {
						  aString.
						  version.
						  aDescription })) ] ]
]

{ #category : 'private' }
BslProjectRepositoryCheck >> isGitHosted: aDescription [

	^ #( 'github://' 'gitlab://' 'bitbucket://' ) anySatisfy: [ :each | aDescription beginsWith: each ]
]

{ #category : 'private' }
BslProjectRepositoryCheck >> isPinned: aVersion [
	"A tag such as v1.2.0, a range of tags such as v1.x.x, or a commit"

	^ (aVersion matchesRegex: 'v?\d+(\.(\d+|x|\*))*([-+][\w.]+)?') or: [ aVersion matchesRegex: '[0-9a-f]{7,40}' ]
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
