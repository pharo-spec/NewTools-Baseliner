"
I add a group with its members: `spec group: 'Core' with: #( 'Demo-Core' )`.

## Examples

```
BslAddGroup instanceCore
```
"
Class {
	#name : 'BslAddGroup',
	#superclass : 'BslAddElement',
	#instVars : [
		'members'
	],
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instances' }
BslAddGroup class >> instanceCore [

	<sampleInstance>
	^ self name: 'Core' members: #( 'Demo-Core' )
]

{ #category : 'instance creation' }
BslAddGroup class >> name: aString members: aCollection [

	^ (self name: aString)
		  members: aCollection;
		  yourself
]

{ #category : 'applying' }
BslAddGroup >> declarationIn: aSourceEditor [

	^ '{1} group: {2} with: {3}' format: {
		  aSourceEditor specName.
		  name printString.
		  (aSourceEditor literalArrayOf: self members) }
]

{ #category : 'printing' }
BslAddGroup >> kind [

	^ 'group'
]

{ #category : 'accessing' }
BslAddGroup >> members [

	^ members ifNil: [ #(  ) ]
]

{ #category : 'accessing' }
BslAddGroup >> members: aCollection [

	members := aCollection asArray
]
