"
I remove a package and its uses.

## Examples

```
BslRemovePackage instanceDemoCore
```
"
Class {
	#name : 'BslRemovePackage',
	#superclass : 'BslRemoveElement',
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instances' }
BslRemovePackage class >> instanceDemoCore [

	<sampleInstance>
	^ self name: 'Demo-Core'
]

{ #category : 'printing' }
BslRemovePackage >> kind [

	^ #package
]
