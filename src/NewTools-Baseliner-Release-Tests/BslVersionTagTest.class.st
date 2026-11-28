"
I test `BslVersionTag`: the strict tags it reads and the ones it refuses, its numeric order and the highest version of a list of tags.
"
Class {
	#name : 'BslVersionTagTest',
	#superclass : 'TestCase',
	#category : 'NewTools-Baseliner-Release-Tests',
	#package : 'NewTools-Baseliner-Release-Tests'
}

{ #category : 'tests' }
BslVersionTagTest >> testEquality [

	self assert: (BslVersionTag fromString: 'v1.2.3') equals: (BslVersionTag major: 1 minor: 2 patch: 3).
	self assert: (BslVersionTag fromString: 'v1.2.3') hash equals: (BslVersionTag major: 1 minor: 2 patch: 3) hash.
	self deny: (BslVersionTag fromString: 'v1.2.3') equals: (BslVersionTag fromString: 'v1.2.4')
]

{ #category : 'tests' }
BslVersionTagTest >> testFromString [

	| tag |
	tag := BslVersionTag fromString: 'v1.12.3'.
	self assert: tag major equals: 1.
	self assert: tag minor equals: 12.
	self assert: tag patch equals: 3.
	self assert: tag name equals: 'v1.12.3'
]

{ #category : 'tests' }
BslVersionTagTest >> testFromStringAcceptsZero [

	self assert: (BslVersionTag fromString: 'v0.10.0') equals: (BslVersionTag major: 0 minor: 10 patch: 0)
]

{ #category : 'tests' }
BslVersionTagTest >> testFromStringRefusesOtherForms [

	#( '1.2.3' 'v1.2' 'v1.2.3.4' 'v1.2.3-rc1' 'v1.02.3' 'V1.2.3' 'v1..3' 'release-3' 'v' '' ) do: [ :each |
		self assert: (BslVersionTag fromString: each) isNil description: each ]
]

{ #category : 'tests' }
BslVersionTagTest >> testHighestIn [

	self
		assert: (BslVersionTag highestIn: #( 'v1.9.0' 'release-3' 'v1.10.0' 'v1.2.0' ))
		equals: (BslVersionTag fromString: 'v1.10.0')
]

{ #category : 'tests' }
BslVersionTagTest >> testHighestInWithoutVersionTags [

	self assert: (BslVersionTag highestIn: #( 'release-3' 'v2' )) isNil.
	self assert: (BslVersionTag highestIn: #(  )) isNil
]

{ #category : 'tests' }
BslVersionTagTest >> testIsVersionTag [

	self assert: (BslVersionTag isVersionTag: 'v2.0.0').
	self deny: (BslVersionTag isVersionTag: 'v2.0')
]

{ #category : 'tests' }
BslVersionTagTest >> testOrderIsNumeric [

	self assert: (BslVersionTag fromString: 'v1.9.0') < (BslVersionTag fromString: 'v1.10.0').
	self assert: (BslVersionTag fromString: 'v1.10.9') < (BslVersionTag fromString: 'v2.0.0').
	self assert: (BslVersionTag fromString: 'v1.0.1') > (BslVersionTag fromString: 'v1.0.0').
	self deny: (BslVersionTag fromString: 'v1.0.0') < (BslVersionTag fromString: 'v1.0.0')
]

{ #category : 'tests' }
BslVersionTagTest >> testPrintString [

	self assert: (BslVersionTag major: 1 minor: 5 patch: 0) printString equals: 'v1.5.0'
]
