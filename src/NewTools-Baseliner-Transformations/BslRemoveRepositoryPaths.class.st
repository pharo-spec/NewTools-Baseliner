"
I remove the source directory from the GitHub and GitLab repositories of a baseline: `github://owner/project:v1.0.0/src` becomes `github://owner/project:v1.0.0`, in every method and every `for:` block. I refuse when no such repository names one.

## Examples

```
BslRemoveRepositoryPaths instanceAll
```

## Design Rationale

- The path is redundant for a repository on GitHub or GitLab: Metacello loads it through Iceberg, whose clone takes its source directory from the `.project` file of the repository (`IceMetacelloRepositoryAdapter>>repoPath` answers the clone's `subdirectory`). Without the path, the baseline no longer repeats it and does not go stale when the project moves its sources.
- Other repositories (`filetree://`, `tonel://`, `gitlocal://`, Bitbucket) keep their path: Metacello reads them directly, and there the path is where the packages are.
- I change only literal strings given to `repository:`; a repository computed by an expression is left as it is.

## Usage

1. Created by the menu of the Projects category of `StBaselinerPresenter` (`actionsForCategory:`), which previews and applies me (see `BslTransformation`).

## Invariants and Assumptions

- A repository whose clone has no `.project` file (an old FileTree repository) still needs its path: the user decides from the preview.
"
Class {
	#name : 'BslRemoveRepositoryPaths',
	#superclass : 'BslTransformation',
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instances' }
BslRemoveRepositoryPaths class >> instanceAll [

	<sampleInstance>
	^ self new
]

{ #category : 'applying' }
BslRemoveRepositoryPaths >> checkPreconditionsIn: aSourceEditor [

	(self repositoryArgumentsIn: aSourceEditor) ifEmpty: [
		self refuse: 'No GitHub or GitLab repository of the baseline names a source directory' ]
]

{ #category : 'printing' }
BslRemoveRepositoryPaths >> description [

	^ 'Remove the source directory from the GitHub and GitLab repositories'
]

{ #category : 'applying' }
BslRemoveRepositoryPaths >> editWith: aSourceEditor [

	(self repositoryArgumentsIn: aSourceEditor) do: [ :each |
		aSourceEditor replace: each value in: each key with: (self withoutPath: each value value) printString ]
]

{ #category : 'applying' }
BslRemoveRepositoryPaths >> isRepositoryWithPath: aNode [
	"Whether aNode sends repository: with a literal string naming a GitHub or GitLab repository with a source directory"

	^ aNode isMessage and: [
		  aNode selector = #repository: and: [
			  aNode arguments first isLiteralNode and: [
				  aNode arguments first value isString and: [ (self withoutPath: aNode arguments first value) isNotNil ] ] ] ]
]

{ #category : 'applying' }
BslRemoveRepositoryPaths >> repositoryArgumentsIn: aSourceEditor [
	"Associations from a selector to each literal string its method gives to repository: that names a GitHub or GitLab repository with a source directory"

	^ aSourceEditor declarationMethods flatCollect: [ :selector |
		  (aSourceEditor methodNodeOf: selector) allChildren
			  select: [ :each | self isRepositoryWithPath: each ]
			  thenCollect: [ :each | selector -> each arguments first ] ]
]

{ #category : 'applying' }
BslRemoveRepositoryPaths >> withoutPath: aString [
	"aString, a repository written type://owner/project[:version]/path, without its path; nil when it is not on GitHub or GitLab or has no path"

	| prefixSize segments |
	(#( 'github://' 'gitlab://' ) anySatisfy: [ :each | aString beginsWith: each ]) ifFalse: [ ^ nil ].
	prefixSize := 'github://' size.
	segments := (aString allButFirst: prefixSize) splitOn: $/.
	segments size > 2 ifFalse: [ ^ nil ].
	^ String streamContents: [ :stream |
		  stream
			  nextPutAll: (aString first: prefixSize);
			  nextPutAll: segments first;
			  nextPut: $/;
			  nextPutAll: segments second ]
]
