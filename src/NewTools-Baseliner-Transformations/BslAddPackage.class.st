"
I add a package, with its requirements when given: `spec package: 'Model' with: [ spec requires: #( 'Core' ) ]`.

## Examples

```
BslAddPackage instanceModel
```
"
Class {
	#name : 'BslAddPackage',
	#superclass : 'BslAddElement',
	#instVars : [
		'requirements'
	],
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instances' }
BslAddPackage class >> instanceModel [

	<sampleInstance>
	^ self name: 'Demo-Model'
]

{ #category : 'instance creation' }
BslAddPackage class >> name: aString requires: aCollection [

	^ (self name: aString)
		  requirements: aCollection;
		  yourself
]

{ #category : 'applying' }
BslAddPackage >> declarationIn: aSourceEditor [

	| spec |
	spec := aSourceEditor specName.
	^ self requirements
		  ifEmpty: [
			  '{1} package: {2}' format: {
				  spec.
				  name printString } ]
		  ifNotEmpty: [ :names |
			  '{1} package: {2} with: [ {1} requires: {3} ]' format: {
				  spec.
				  name printString.
				  (aSourceEditor literalArrayOf: names) } ]
]

{ #category : 'printing' }
BslAddPackage >> kind [

	^ 'package'
]

{ #category : 'accessing' }
BslAddPackage >> requirements [

	^ requirements ifNil: [ #(  ) ]
]

{ #category : 'accessing' }
BslAddPackage >> requirements: aCollection [

	requirements := aCollection asArray
]
