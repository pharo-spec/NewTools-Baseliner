"
I am the superclass of the tests of the checks of the validator: I validate a baseline given as source and answer the findings of one kind.
"
Class {
	#name : 'BslCheckTestCase',
	#superclass : 'BslBaselineTestCase',
	#category : 'NewTools-Baseliner-Validation-Tests',
	#package : 'NewTools-Baseliner-Validation-Tests'
}

{ #category : 'testing' }
BslCheckTestCase class >> isAbstract [

	^ self = BslCheckTestCase
]

{ #category : 'helpers' }
BslCheckTestCase >> checks [
	"The checks the validator runs: all of them by default, the checks under test in my subclasses"

	^ BslCheck allChecks
]

{ #category : 'helpers' }
BslCheckTestCase >> demoKindsAndSubjectsOf: aCheckClass [
	"The kinds and subjects of the findings of the example of the class comment of aCheckClass"

	^ aCheckClass demoReport findings collect: [ :each | each kind -> each subject ] as: Array
]

{ #category : 'helpers' }
BslCheckTestCase >> demoTextsOf: aCheckClass [
	"The texts of the findings of the example of the class comment of aCheckClass"

	^ self textsOf: aCheckClass demoReport findings
]

{ #category : 'helpers' }
BslCheckTestCase >> findingsOfKind: aSymbol in: aDocument [

	^ (self reportOf: aDocument) findingsOfKind: aSymbol
]

{ #category : 'helpers' }
BslCheckTestCase >> findingsOfKind: aSymbol inBaseline: aString [
	"The findings of kind aSymbol in a baseline declaring aString for #common"

	^ self findingsOfKind: aSymbol in: (self documentWithBaseline: aString)
]

{ #category : 'helpers' }
BslCheckTestCase >> fixesOf: aFinding [

	^ aFinding fixes collect: [ :each | each description ] as: Array
]

{ #category : 'helpers' }
BslCheckTestCase >> reportOf: aDocument [

	^ (BslValidator on: aDocument)
		  checks: self checks;
		  validate
]

{ #category : 'helpers' }
BslCheckTestCase >> textsOf: aCollectionOfFindings [

	^ aCollectionOfFindings collect: [ :each | each text ] as: Array
]
