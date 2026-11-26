"
I check the attributes, names and equality of `BslProfile`, how an attribute of a `for:do:` block maps to a profile, and that the project of a profile answers its attributes.
"
Class {
	#name : 'BslProfileTest',
	#superclass : 'TestCase',
	#category : 'NewTools-Baseliner-Core-Tests',
	#package : 'NewTools-Baseliner-Core-Tests'
}

{ #category : 'tests' }
BslProfileTest >> testCovers [

	self assert: (BslProfile current covers: #pharo).
	self deny: (BslProfile current covers: #gemstone)
]

{ #category : 'tests' }
BslProfileTest >> testCurrentEqualsThePharoMajorProfileOfThisImage [

	self assert: BslProfile current equals: (BslProfile pharoMajor: SystemVersion current major)
]

{ #category : 'tests' }
BslProfileTest >> testCurrentHasTheAttributesOfThisImage [

	self assert: BslProfile current attributes asArray equals: MetacelloProject new attributes asArray
]

{ #category : 'tests' }
BslProfileTest >> testCurrentName [

	self assert: BslProfile current name equals: 'pharo' , SystemVersion current major printString
]

{ #category : 'tests' }
BslProfileTest >> testEqualProfilesHaveTheSameHash [

	self assert: (BslProfile pharoMajor: 9) hash equals: (BslProfile pharoMajor: 9) hash
]

{ #category : 'tests' }
BslProfileTest >> testForAttributeOfAPharoVersion [

	self assert: (BslProfile forAttribute: #'pharo9.x') equals: (BslProfile pharoMajor: 9).
	self assert: (BslProfile forAttribute: #'pharo9.0.x') equals: (BslProfile pharoMajor: 9)
]

{ #category : 'tests' }
BslProfileTest >> testForAttributeOfAnotherPlatform [

	self assert: (BslProfile forAttribute: #gemstone) equals: (BslProfile platform: #gemstone)
]

{ #category : 'tests' }
BslProfileTest >> testPharoMajorAttributes [

	self assert: (BslProfile pharoMajor: 9) attributes equals: #( #common #squeakCommon #pharo #'pharo9.x' #'pharo9.0.x' )
]

{ #category : 'tests' }
BslProfileTest >> testPharoMajorName [

	self assert: (BslProfile pharoMajor: 9) name equals: 'pharo9'
]

{ #category : 'tests' }
BslProfileTest >> testPlatformAttributes [

	self assert: (BslProfile platform: #gemstone) attributes equals: #( #common #gemstone )
]

{ #category : 'tests' }
BslProfileTest >> testPlatformName [

	self assert: (BslProfile platform: #gemstone) name equals: 'gemstone'
]

{ #category : 'tests' }
BslProfileTest >> testProfilesWithDifferentAttributesDiffer [

	self deny: (BslProfile pharoMajor: 9) equals: (BslProfile pharoMajor: 10)
]

{ #category : 'tests' }
BslProfileTest >> testProjectAnswersTheProfileAttributes [

	self assert: (BslProfile platform: #gemstone) project attributes asArray equals: #( #common #gemstone )
]
