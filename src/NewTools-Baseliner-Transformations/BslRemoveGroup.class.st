"
I remove a group and its uses.

## Examples

```
BslRemoveGroup instanceTests
```
"
Class {
	#name : 'BslRemoveGroup',
	#superclass : 'BslRemoveElement',
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instances' }
BslRemoveGroup class >> instanceTests [

	<sampleInstance>
	^ self name: 'Tests'
]

{ #category : 'printing' }
BslRemoveGroup >> kind [

	^ #group
]
