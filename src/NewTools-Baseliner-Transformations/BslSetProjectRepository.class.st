"
I set the repository of a project (`spec repository: '...'`), for example to pin a version.

A copy (`spec project: 'X Tools' copyFrom: 'X' with: [ ... ]`) takes its repository from the project it copies: setting the repository of `X Tools` changes the `repository:` of `X`, followed back through copies of copies (`targetProjectIn:`), so that all the copies keep loading the same version. Adding a `repository:` to the copy itself would make it load another version than its source.

## Examples

```
BslSetProjectRepository instancePinnedBloc
```
"
Class {
	#name : 'BslSetProjectRepository',
	#superclass : 'BslProjectPropertyTransformation',
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instances' }
BslSetProjectRepository class >> instancePinnedBloc [

	<sampleInstance>
	^ self project: 'Bloc' repository: 'github://pharo-graphics/Bloc:v2.0.0/src'
]

{ #category : 'instance creation' }
BslSetProjectRepository class >> project: aProjectName repository: aString [

	^ self new
		  setProject: aProjectName value: aString;
		  yourself
]

{ #category : 'applying' }
BslSetProjectRepository >> checkPreconditionsIn: aSourceEditor [

	super checkPreconditionsIn: aSourceEditor.
	value isEmptyOrNil ifTrue: [ self refuse: 'A repository is needed' ]
]

{ #category : 'printing' }
BslSetProjectRepository >> description [

	^ 'Set the repository of ''{1}'' to ''{2}''' format: {
		  project.
		  value }
]

{ #category : 'accessing' }
BslSetProjectRepository >> repository [

	^ value
]

{ #category : 'applying' }
BslSetProjectRepository >> selector [

	^ #repository:
]

{ #category : 'private' }
BslSetProjectRepository >> targetProjectIn: aSourceEditor [
	"A copy (project:copyFrom:with:) takes its repository from the project it copies: the project whose repository: I change is the first one, following the copies back, that is not declared only as a copy"

	| name visited sources |
	name := project.
	visited := Set new.
	[
		visited add: name.
		sources := (aSourceEditor declarationsNamed: name kind: #project) collect: [ :each | each copySource ] as: Set.
		sources size = 1 and: [ sources anyOne isNotNil and: [ (visited includes: sources anyOne) not ] ] ] whileTrue: [
		name := sources anyOne ].
	^ name
]

{ #category : 'applying' }
BslSetProjectRepository >> valueTextIn: aSourceEditor [

	^ value printString
]
