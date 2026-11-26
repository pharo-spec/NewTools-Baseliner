"
I set what a project loads (`spec loads: #( ... )`); with no name I remove `loads:`, so that the project loads its default group.

## Examples

```
BslSetProjectLoads instanceBlocCore
```
"
Class {
	#name : 'BslSetProjectLoads',
	#superclass : 'BslProjectPropertyTransformation',
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instances' }
BslSetProjectLoads class >> instanceBlocCore [

	<sampleInstance>
	^ self project: 'Bloc' loads: #( 'Bloc-Core' )
]

{ #category : 'instance creation' }
BslSetProjectLoads class >> project: aProjectName loads: aCollection [

	^ self new
		  setProject: aProjectName value: aCollection asArray;
		  yourself
]

{ #category : 'printing' }
BslSetProjectLoads >> description [

	^ value ifEmpty: [ 'Load the default group of ''{1}''' format: { project } ] ifNotEmpty: [
		  'Make ''{1}'' load {2}' format: {
			  project.
			  (', ' join: (value collect: [ :each | each printString ])) } ]
]

{ #category : 'applying' }
BslSetProjectLoads >> hasValue [
	"No loads: means its default group"

	^ value isNotEmpty
]

{ #category : 'accessing' }
BslSetProjectLoads >> loads [

	^ value
]

{ #category : 'applying' }
BslSetProjectLoads >> selector [

	^ #loads:
]

{ #category : 'applying' }
BslSetProjectLoads >> valueTextIn: aSourceEditor [

	^ aSourceEditor literalArrayOf: value
]
