"
I set the repository of a project (`spec repository: '...'`), for example to pin a version.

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

{ #category : 'applying' }
BslSetProjectRepository >> valueTextIn: aSourceEditor [

	^ value printString
]
