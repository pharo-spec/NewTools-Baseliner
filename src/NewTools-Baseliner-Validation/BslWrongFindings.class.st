"
I'm singleton that remembers the findings the user marked as wrong, per baseline class: a check that is mistaken there, such as an unused requirement whose package is used in a way the Package Analyser does not see (a class referenced by name, an extension loaded first).

`BslValidator>>validate` drops the findings I hold for the baseline of its document, so they are neither listed by the Baseliner nor counted by the release, which validates through it. I live on the class side and in the image only: a Baseliner opened again on the baseline still leaves them out, a new image forgets them.

A finding is identified by its kind, its subject and its text (`BslFinding>>wrongKey`), so that the same finding found again matches.

    BslWrongFindings mark: aFinding of: 'BaselineOfBloc'.
    BslWrongFindings isMarked: aFinding of: 'BaselineOfBloc'.
    BslWrongFindings unmark: aFinding of: 'BaselineOfBloc'.
    BslWrongFindings reset
"
Class {
	#name : 'BslWrongFindings',
	#superclass : 'Object',
	#classInstVars : [
		'marked'
	],
	#category : 'NewTools-Baseliner-Validation',
	#package : 'NewTools-Baseliner-Validation'
}

{ #category : 'testing' }
BslWrongFindings class >> isMarked: aFinding of: aBaselineClassName [

	^ marked isNotNil and: [ (marked at: aBaselineClassName ifAbsent: [ #(  ) ]) includes: aFinding wrongKey ]
]

{ #category : 'private' }
BslWrongFindings class >> keysOf: aBaselineClassName [

	marked ifNil: [ marked := Dictionary new ].
	^ marked at: aBaselineClassName ifAbsentPut: [ Set new ]
]

{ #category : 'marking' }
BslWrongFindings class >> mark: aFinding of: aBaselineClassName [

	(self keysOf: aBaselineClassName) add: aFinding wrongKey
]

{ #category : 'accessing' }
BslWrongFindings class >> markedCountOf: aBaselineClassName [

	marked ifNil: [ ^ 0 ].
	^ (marked at: aBaselineClassName ifAbsent: [ #(  ) ]) size
]

{ #category : 'marking' }
BslWrongFindings class >> reset [

	marked := nil
]

{ #category : 'marking' }
BslWrongFindings class >> unmark: aFinding of: aBaselineClassName [

	(self keysOf: aBaselineClassName) remove: aFinding wrongKey ifAbsent: [ ]
]

{ #category : 'marking' }
BslWrongFindings class >> unmarkAllOf: aBaselineClassName [
	"Forget every finding marked as wrong for this baseline: the validator reports them again"

	marked ifNotNil: [ marked removeKey: aBaselineClassName ifAbsent: [ ] ]
]
