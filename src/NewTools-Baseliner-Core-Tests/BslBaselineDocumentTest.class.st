"
I check how a `BslBaselineDocument` reads a baseline from Tonel text, from a Tonel file (in a memory file system) and from an installed class, and the version specs it builds under its profiles.

My fixture (`fixtureTonel`) is a baseline with a helper method, a dependent project and `for:do:` blocks for `#pharo`, `#'pharo9.x'` and `#( #gemstone #squeak )`, so that each profile reads a different set of packages. Nothing I read is installed in the image.
"
Class {
	#name : 'BslBaselineDocumentTest',
	#superclass : 'BslBaselineTestCase',
	#category : 'NewTools-Baseliner-Core-Tests',
	#package : 'NewTools-Baseliner-Core-Tests'
}

{ #category : 'helpers' }
BslBaselineDocumentTest >> document [

	^ BslBaselineDocument onTonelString: self fixtureTonel
]

{ #category : 'helpers' }
BslBaselineDocumentTest >> namesOf: aCollectionOfSpecs [

	^ aCollectionOfSpecs collect: [ :each | each name ] as: Array
]

{ #category : 'tests' }
BslBaselineDocumentTest >> testABaselineAskingWhereItIsLoadedFromCanBeRead [

	| document |
	document := self documentOnFileWithBaseline:
		            'spec baseline: ''Sibling'' with: [ spec repository: (self packageRepositoryURLForSpec: spec) ]'.
	self
		assert: (document currentVersion packageNamed: 'Sibling') referencedSpec repositoryDescriptions asArray
		equals: #( 'tonel:///repo/src' )
]

{ #category : 'tests' }
BslBaselineDocumentTest >> testABaselineAskingWhereItIsLoadedFromWithoutRepositoryCanBeRead [

	| document |
	document := self documentWithBaseline:
		            'spec baseline: ''Sibling'' with: [ spec repository: ((self packageRepositoryURLForSpec: spec) ifEmpty: [ ''github://o/p:v1.0.0/src'' ]) ]'.
	self
		assert: (document currentVersion packageNamed: 'Sibling') referencedSpec repositoryDescriptions asArray
		equals: #( 'github://o/p:v1.0.0/src' )
]

{ #category : 'tests' }
BslBaselineDocumentTest >> testABaselineFileKnowsItsRepository [

	| document |
	document := self documentOnFileWithBaseline: 'spec package: ''A'''.
	self assert: document origin repositoryDescription equals: 'tonel:///repo/src'
]

{ #category : 'tests' }
BslBaselineDocumentTest >> testADocumentFromSourceKnowsNoRepository [

	self assert: (self documentWithBaseline: 'spec package: ''A''') origin repositoryDescription isNil
]

{ #category : 'tests - reading' }
BslBaselineDocumentTest >> testBaselineClassIsNotInstalled [

	| baselineClass |
	baselineClass := self document baselineClass.
	self assert: baselineClass name equals: #BaselineOfBslFixture.
	self assert: (baselineClass inheritsFrom: BaselineOf).
	self deny: (self class environment includesKey: #BaselineOfBslFixture)
]

{ #category : 'tests - reading' }
BslBaselineDocumentTest >> testBaselineClassName [

	self assert: self document baselineClassName equals: #BaselineOfBslFixture
]

{ #category : 'tests - reading' }
BslBaselineDocumentTest >> testBaselineSelector [

	self assert: self document baselineSelector equals: #baseline:
]

{ #category : 'tests - errors' }
BslBaselineDocumentTest >> testClassThatIsNotABaselineRaisesError [

	self should: [ BslBaselineDocument onClass: Object ] raise: BslInvalidBaseline
]

{ #category : 'tests - profiles' }
BslBaselineDocumentTest >> testCurrentVersionPackages [

	self
		assert: (self namesOf: self document currentVersion packages)
		equals: #( 'Fixture-Core' 'Fixture-UI' 'Fixture-Tests' 'Fixture-Pharo' )
]

{ #category : 'tests - profiles' }
BslBaselineDocumentTest >> testCurrentVersionReadsHelperMethods [

	self assert: (self document currentVersion packageNamed: 'Clap') isProjectReferenceSpec
]

{ #category : 'tests - profiles' }
BslBaselineDocumentTest >> testMentionedAttributes [

	self assert: self document mentionedAttributes asSet equals: #( #common #pharo #'pharo9.x' #gemstone #squeak ) asSet
]

{ #category : 'tests - reading' }
BslBaselineDocumentTest >> testOnClass [

	| document |
	document := BslBaselineDocument onClass: BaselineOfMetacello.
	self assert: document baselineClassName equals: #BaselineOfMetacello.
	self assert: document origin baselineClass identicalTo: BaselineOfMetacello.
	self deny: document baselineClass identicalTo: BaselineOfMetacello.
	self assert: (self namesOf: document currentVersion groups) asSet equals: #( 'Core' 'Tests' 'default' ) asSet
]

{ #category : 'tests - reading' }
BslBaselineDocumentTest >> testOriginOfTonelFile [

	| file document |
	file := FileSystem memory root / 'BaselineOfBslFixture.class.st'.
	file writeStreamDo: [ :stream | stream nextPutAll: self fixtureTonel ].
	document := BslBaselineDocument onTonelFile: file.
	self assert: document baselineClassName equals: #BaselineOfBslFixture.
	self assert: document origin file equals: file
]

{ #category : 'tests - reading' }
BslBaselineDocumentTest >> testOriginOfTonelString [

	self assert: self document origin class equals: BslOrigin
]

{ #category : 'tests - profiles' }
BslBaselineDocumentTest >> testProfilesHaveOneProfilePerMentionedPlatform [

	self assert: self document profiles asArray equals: {
		BslProfile current.
		(BslProfile pharoMajor: 9).
		(BslProfile platform: #gemstone).
		(BslProfile platform: #squeak) }
]

{ #category : 'tests - profiles' }
BslBaselineDocumentTest >> testProfilesStartWithTheCurrentPlatform [

	self assert: self document profiles first equals: BslProfile current
]

{ #category : 'tests - reading' }
BslBaselineDocumentTest >> testSelectors [

	self assert: self document selectors asSet equals: #( #baseline: #declareProjectsIn: ) asSet
]

{ #category : 'tests - reading' }
BslBaselineDocumentTest >> testSourceOfMethod [

	self assert: ((self document sourceOf: #declareProjectsIn:) includesSubstring: 'clap-st:v1.0.0')
]

{ #category : 'tests - errors' }
BslBaselineDocumentTest >> testTonelWithoutBaselinePragmaRaisesError [

	self should: [ BslBaselineDocument onTonelString: self tonelWithoutBaselinePragma ] raise: BslInvalidBaseline
]

{ #category : 'tests - errors' }
BslBaselineDocumentTest >> testTonelWithoutClassRaisesError [

	self should: [ BslBaselineDocument onTonelString: self tonelWithoutClass ] raise: BslInvalidBaseline
]

{ #category : 'tests - profiles' }
BslBaselineDocumentTest >> testVersionForAnOlderPharo [

	self
		assert: (self namesOf: (self document versionFor: (BslProfile pharoMajor: 9)) packages)
		equals: #( 'Fixture-Core' 'Fixture-UI' 'Fixture-Tests' 'Fixture-Pharo' 'Fixture-Pharo9' )
]

{ #category : 'tests - profiles' }
BslBaselineDocumentTest >> testVersionForAnotherPlatform [

	self
		assert: (self namesOf: (self document versionFor: (BslProfile platform: #gemstone)) packages)
		equals: #( 'Fixture-Core' 'Fixture-UI' 'Fixture-Tests' 'Fixture-Other' )
]

{ #category : 'fixtures' }
BslBaselineDocumentTest >> tonelWithoutBaselinePragma [

	^ 'Class {
	#name : ''BaselineOfBslNoPragma'',
	#superclass : ''BaselineOf'',
	#category : ''BaselineOfBslNoPragma'',
	#package : ''BaselineOfBslNoPragma''
}

{ #category : ''baselines'' }
BaselineOfBslNoPragma >> baseline: spec [

	spec package: ''Fixture-Core''
]
'
]

{ #category : 'fixtures' }
BslBaselineDocumentTest >> tonelWithoutClass [

	^ 'Extension { #name : ''Object'' }

{ #category : ''*BaselineOfBslFixture'' }
Object >> bslFixtureExtension [

	^ 42
]
'
]
