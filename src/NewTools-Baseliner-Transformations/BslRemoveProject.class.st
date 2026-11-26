"
I remove a project dependency and its uses.

## Examples

```
BslRemoveProject instanceBloc
```
"
Class {
	#name : 'BslRemoveProject',
	#superclass : 'BslRemoveElement',
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instances' }
BslRemoveProject class >> instanceBloc [

	<sampleInstance>
	^ self name: 'Bloc'
]

{ #category : 'printing' }
BslRemoveProject >> kind [

	^ #project
]
