"
I remove the source folder from the GitHub or GitLab repository of a project: `github://owner/project:v1.0.0/src` becomes `github://owner/project:v1.0.0`. I am the fix of the findings of `BslRepositoryPathCheck`.

## Examples

```
BslRemoveRepositoryPath instanceBloc
```

## Design Rationale

- I am a `BslSetProjectRepository` whose new repository is the old one without its folder: as it, I change the `repository:` of the project, or, for a copy, of the project it copies. I keep the original repository to say which folder I remove.
- My class side parses the repositories (`pathOf:`, `withoutPath:`), for the check, for me, and for `BslRemoveRepositoryPaths`, which removes the folders of all the repositories of a baseline at once.

## Usage

1. Created by `BslRepositoryPathCheck>>findingFor:of:` with `project:repository:`, as the fix of its finding.
2. Previewed and applied as every `BslTransformation`, from the findings of the Baseliner or the menu of a flagged project in the release window.
"
Class {
	#name : 'BslRemoveRepositoryPath',
	#superclass : 'BslSetProjectRepository',
	#instVars : [
		'original'
	],
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instances' }
BslRemoveRepositoryPath class >> instanceBloc [

	<sampleInstance>
	^ self project: 'Bloc' repository: 'github://pharo-graphics/Bloc:v2.0.0/src'
]

{ #category : 'repositories' }
BslRemoveRepositoryPath class >> pathOf: aString [
	"The source folder named by aString, a repository written type://owner/project[:version]/path, such as 'src' or 'src/main'; nil when it is not on GitHub or GitLab or names no folder"

	| segments |
	segments := (self segmentsOf: aString) ifNil: [ ^ nil ].
	segments size > 2 ifFalse: [ ^ nil ].
	^ $/ join: (segments allButFirst: 2)
]

{ #category : 'instance creation' }
BslRemoveRepositoryPath class >> project: aProjectName repository: aString [
	"Give the project aProjectName the repository aString, a GitHub or GitLab one, without its source folder"

	^ self new
		  setProject: aProjectName value: (self withoutPath: aString);
		  setOriginal: aString;
		  yourself
]

{ #category : 'repositories' }
BslRemoveRepositoryPath class >> segmentsOf: aString [
	"The segments of aString after github:// or gitlab://, split on /: the owner (with the host for GitLab), the project with its version, then the folder; nil for another repository"

	(#( 'github://' 'gitlab://' ) anySatisfy: [ :each | aString beginsWith: each ]) ifFalse: [ ^ nil ].
	^ (aString allButFirst: 'github://' size) splitOn: $/
]

{ #category : 'repositories' }
BslRemoveRepositoryPath class >> withoutPath: aString [
	"aString, a repository written type://owner/project[:version]/path, without its path; nil when it is not on GitHub or GitLab or has no path"

	| segments |
	(self pathOf: aString) ifNil: [ ^ nil ].
	segments := self segmentsOf: aString.
	^ String streamContents: [ :stream |
		  stream
			  nextPutAll: (aString first: 'github://' size);
			  nextPutAll: segments first;
			  nextPut: $/;
			  nextPutAll: segments second ]
]

{ #category : 'applying' }
BslRemoveRepositoryPath >> checkPreconditionsIn: aSourceEditor [

	(self class pathOf: original) ifNil: [
		^ self refuse: ('The repository {1} names no source folder to remove, or is not on GitHub or GitLab' format: { original }) ].
	super checkPreconditionsIn: aSourceEditor
]

{ #category : 'printing' }
BslRemoveRepositoryPath >> description [

	^ 'Remove the source folder ''{1}'' from the repository of ''{2}''' format: {
		  (self class pathOf: original).
		  project }
]

{ #category : 'accessing' }
BslRemoveRepositoryPath >> original [
	"The repository with its source folder"

	^ original
]

{ #category : 'initialization' }
BslRemoveRepositoryPath >> setOriginal: aString [

	original := aString
]
