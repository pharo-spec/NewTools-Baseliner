"
I apply several transformations as one: one preview, one change of the methods, one undo. The Baseliner uses me to apply an action to every declaration of a project loading the same baseline class (a `baseline:with:` and a `project:with:` of the same `BaselineOf`), such as Cleaning, changing the version or removing the source folder.

## Examples

```
BslCompositeTransformation instanceCleaningTwoDeclarations
```

## Design Rationale

- My transformations record their edits in the same `BslSourceEditor`, so they must edit different nodes: the Baseliner gives me one per declaration. An edit inside the text another edit replaces is dropped by the editor.
- I refuse when one of them refuses: a partial change would leave the declarations out of step.
- A single transformation is not wrapped (`withAll:description:` answers it).
"
Class {
	#name : 'BslCompositeTransformation',
	#superclass : 'BslTransformation',
	#instVars : [
		'transformations',
		'description'
	],
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instances' }
BslCompositeTransformation class >> instanceCleaningTwoDeclarations [

	<sampleInstance>
	^ self
		  withAll: {
			  (BslDeclareWithProject project: 'Clap' removingPath: true).
			  (BslRemoveRepositoryPath project: 'ClapCore' repository: 'github://o/clap:v1.0.0/src') }
		  description: 'Clean the declarations of BaselineOfClap'
]

{ #category : 'instance creation' }
BslCompositeTransformation class >> withAll: aCollection description: aString [
	"One transformation applying those of aCollection; the only one when there is one, nil when there is none"

	aCollection ifEmpty: [ ^ nil ].
	aCollection size = 1 ifTrue: [ ^ aCollection anyOne ].
	^ self new
		  setTransformations: aCollection asArray description: aString;
		  yourself
]

{ #category : 'applying' }
BslCompositeTransformation >> checkPreconditionsIn: aSourceEditor [

	transformations do: [ :each | each checkPreconditionsIn: aSourceEditor ]
]

{ #category : 'printing' }
BslCompositeTransformation >> description [

	^ description
]

{ #category : 'applying' }
BslCompositeTransformation >> editWith: aSourceEditor [

	transformations do: [ :each | each editWith: aSourceEditor ]
]

{ #category : 'initialization' }
BslCompositeTransformation >> setTransformations: anArray description: aString [

	transformations := anArray.
	description := aString
]

{ #category : 'accessing' }
BslCompositeTransformation >> transformations [

	^ transformations
]
