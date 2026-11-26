"
I add a dependency on another project, by its baseline: `spec baseline: 'Clap' with: [ spec repository: '...' ]`, with the packages or groups to load when given. I refuse a project without repository.

## Examples

```
BslAddProject instanceClap
```
"
Class {
	#name : 'BslAddProject',
	#superclass : 'BslAddElement',
	#instVars : [
		'repository',
		'loads'
	],
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instances' }
BslAddProject class >> instanceClap [

	<sampleInstance>
	^ self name: 'Clap' repository: 'github://pharo-contributions/clap-st:v1.0.0/src'
]

{ #category : 'instance creation' }
BslAddProject class >> name: aString repository: aRepositoryString [

	^ (self name: aString)
		  repository: aRepositoryString;
		  yourself
]

{ #category : 'instance creation' }
BslAddProject class >> name: aString repository: aRepositoryString loads: aCollection [

	^ (self name: aString repository: aRepositoryString)
		  loads: aCollection;
		  yourself
]

{ #category : 'applying' }
BslAddProject >> checkPreconditionsIn: aSourceEditor [

	super checkPreconditionsIn: aSourceEditor.
	repository isEmptyOrNil ifTrue: [ self refuse: ('The project ''{1}'' needs a repository' format: { name }) ]
]

{ #category : 'applying' }
BslAddProject >> declarationIn: aSourceEditor [

	| spec |
	spec := aSourceEditor specName.
	^ String streamContents: [ :stream |
		  stream nextPutAll: ('{1} baseline: {2} with: [ {1} repository: {3}' format: {
			   spec.
			   name printString.
			   repository printString }).
		  self loads ifNotEmpty: [ :names |
			  stream nextPutAll: ('. {1} loads: {2}' format: {
				   spec.
				   (aSourceEditor literalArrayOf: names) }) ].
		  stream nextPutAll: ' ]' ]
]

{ #category : 'printing' }
BslAddProject >> kind [

	^ 'project'
]

{ #category : 'accessing' }
BslAddProject >> loads [
	"The packages or groups of the project to load; empty to load its default group"

	^ loads ifNil: [ #(  ) ]
]

{ #category : 'accessing' }
BslAddProject >> loads: aCollection [

	loads := aCollection asArray
]

{ #category : 'accessing' }
BslAddProject >> repository [

	^ repository
]

{ #category : 'accessing' }
BslAddProject >> repository: aString [

	repository := aString
]
