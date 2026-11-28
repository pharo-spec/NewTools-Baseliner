"
I am a repository as a baseline writes it for a hosting service, `type://owner/project[:version][/path]` (`github://pharo-ai/graph-algorithms:v1.2.10/src`), read into its parts. `projectUrl` names the repository for a `BslRepositoryAccess`, `withVersion:` answers the description pinning another tag.

## Examples

```
BslRepositoryDescription instanceGraphAlgorithms
```

## Design Rationale

- Not Metacello's `MCGitHubRepository location:`, which answers `master` for a description that names no version: a release must tell a project following the default branch from one following `master`.
- `fromString:` answers nil for any other form (no type, no project, an empty part), so that a release can say it does not understand the repository.

## Usage

Immutable value, created by `fromString:`.
"
Class {
	#name : 'BslRepositoryDescription',
	#superclass : 'Object',
	#instVars : [
		'type',
		'owner',
		'project',
		'version',
		'path'
	],
	#category : 'NewTools-Baseliner-Release',
	#package : 'NewTools-Baseliner-Release'
}

{ #category : 'instance creation' }
BslRepositoryDescription class >> fromString: aString [
	"The description aString writes as Metacello writes a repository of a hosting service, type://owner/project[:version][/path], nil when it is written otherwise"

	| separator segments projectAndVersion |
	separator := aString indexOfSubCollection: '://'.
	separator < 2 ifTrue: [ ^ nil ].
	segments := (aString allButFirst: separator + 2) splitOn: $/.
	segments size < 2 ifTrue: [ ^ nil ].
	(segments anySatisfy: [ :each | each isEmpty ]) ifTrue: [ ^ nil ].
	projectAndVersion := segments second splitOn: $:.
	projectAndVersion size > 2 ifTrue: [ ^ nil ].
	(projectAndVersion anySatisfy: [ :each | each isEmpty ]) ifTrue: [ ^ nil ].
	^ self new
		  setType: (aString first: separator - 1) owner: segments first project: projectAndVersion first;
		  setVersion: (projectAndVersion size = 2 ifTrue: [ projectAndVersion second ]) path: ('/' join: (segments allButFirst: 2));
		  yourself
]

{ #category : 'instances' }
BslRepositoryDescription class >> instanceGraphAlgorithms [

	<sampleInstance>
	^ self fromString: 'github://pharo-ai/graph-algorithms:v1.2.10/src'
]

{ #category : 'converting' }
BslRepositoryDescription >> asString [
	"As Metacello writes it"

	^ String streamContents: [ :stream |
		  stream nextPutAll: self projectUrl.
		  version ifNotNil: [
			  stream
				  nextPut: $:;
				  nextPutAll: version ].
		  path ifNotEmpty: [
			  stream
				  nextPut: $/;
				  nextPutAll: path ] ]
]

{ #category : 'testing' }
BslRepositoryDescription >> isGitHub [

	^ type = 'github'
]

{ #category : 'accessing' }
BslRepositoryDescription >> owner [

	^ owner
]

{ #category : 'accessing' }
BslRepositoryDescription >> path [
	"The directory of the code in the repository, empty for its root"

	^ path
]

{ #category : 'printing' }
BslRepositoryDescription >> printOn: aStream [

	aStream nextPutAll: self asString
]

{ #category : 'accessing' }
BslRepositoryDescription >> project [

	^ project
]

{ #category : 'accessing' }
BslRepositoryDescription >> projectUrl [
	"The repository without version nor path, as BslRepositoryAccess names it"

	^ '{1}://{2}/{3}' format: {
		  type.
		  owner.
		  project }
]

{ #category : 'initialization' }
BslRepositoryDescription >> setType: aType owner: anOwner project: aProject [

	type := aType.
	owner := anOwner.
	project := aProject
]

{ #category : 'initialization' }
BslRepositoryDescription >> setVersion: aVersion path: aPath [

	version := aVersion.
	path := aPath
]

{ #category : 'accessing' }
BslRepositoryDescription >> type [
	"github, gitlab, bitbucket..."

	^ type
]

{ #category : 'accessing' }
BslRepositoryDescription >> version [
	"The tag, branch or commit the description names, nil when it names none (the default branch)"

	^ version
]

{ #category : 'accessing' }
BslRepositoryDescription >> withVersion: aVersion [
	"The same description naming aVersion"

	^ self class new
		  setType: type owner: owner project: project;
		  setVersion: aVersion path: path;
		  yourself
]
