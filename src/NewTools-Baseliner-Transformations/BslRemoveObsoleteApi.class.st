"
I remove the messages of a baseline that Metacello keeps only for compatibility and that do nothing (`BslDeclaration class>>obsoleteSelectors`: `author:`, `blessing:`, ...), all of them or the ones given (`selector:`). I refuse when the baseline sends none.

## Examples

```
BslRemoveObsoleteApi instanceAll
```
"
Class {
	#name : 'BslRemoveObsoleteApi',
	#superclass : 'BslTransformation',
	#instVars : [
		'selectors'
	],
	#category : 'NewTools-Baseliner-Transformations-Transformations',
	#package : 'NewTools-Baseliner-Transformations',
	#tag : 'Transformations'
}

{ #category : 'instances' }
BslRemoveObsoleteApi class >> instanceAll [

	<sampleInstance>
	^ self new
]

{ #category : 'instance creation' }
BslRemoveObsoleteApi class >> selector: aSymbol [

	^ self new
		  selectors: { aSymbol };
		  yourself
]

{ #category : 'applying' }
BslRemoveObsoleteApi >> checkPreconditionsIn: aSourceEditor [

	(self obsoleteMessagesIn: aSourceEditor) ifEmpty: [ self refuse: 'The baseline sends none of these obsolete Metacello messages' ]
]

{ #category : 'printing' }
BslRemoveObsoleteApi >> description [

	^ selectors
		  ifNil: [ 'Remove the obsolete Metacello messages' ]
		  ifNotNil: [ 'Remove the obsolete message ' , (', ' join: selectors) ]
]

{ #category : 'applying' }
BslRemoveObsoleteApi >> editWith: aSourceEditor [

	(self obsoleteMessagesIn: aSourceEditor) do: [ :each | aSourceEditor removeMessage: each value in: each key ]
]

{ #category : 'applying' }
BslRemoveObsoleteApi >> obsoleteMessagesIn: aSourceEditor [
	"Associations from a selector to each obsolete message its method sends to a variable, the spec"

	^ aSourceEditor declarationMethods flatCollect: [ :selector |
		  ((aSourceEditor methodNodeOf: selector) allChildren select: [ :each |
			   each isMessage and: [ (self selectors includes: each selector) and: [ each receiver isVariable ] ] ]) collect: [ :each |
			  selector -> each ] ]
]

{ #category : 'accessing' }
BslRemoveObsoleteApi >> selectors [
	"The obsolete messages I remove: all of them unless I was given some"

	^ selectors ifNil: [ BslDeclaration obsoleteSelectors ]
]

{ #category : 'accessing' }
BslRemoveObsoleteApi >> selectors: aCollection [

	selectors := aCollection asArray
]
