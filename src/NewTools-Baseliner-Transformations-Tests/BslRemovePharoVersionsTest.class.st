Class {
	#name : 'BslRemovePharoVersionsTest',
	#superclass : 'BslTransformationTestCase',
	#category : 'NewTools-Baseliner-Transformations-Tests',
	#package : 'NewTools-Baseliner-Transformations-Tests'
}

{ #category : 'tests' }
BslRemovePharoVersionsTest >> testABlockForOlderVersionsOnlyIsRemoved [

	document := self documentDeclaring:
		            #( 'spec package: ''Core''.' 'spec for: #( #''pharo6.x'' #''pharo7.x'' ) do: [ spec package: ''Core-Old'' ]' ).
	self assert: (BslRemovePharoVersions keeping: #'pharo12.x') gives: #( 'spec package: ''Core''' )
]

{ #category : 'tests - errors' }
BslRemovePharoVersionsTest >> testKeepingTheOldestVersionIsRefused [

	document := self documentDeclaring: #( 'spec for: #''pharo12.x'' do: [ spec package: ''Core-P12'' ]' ).
	self assertRefused: (BslRemovePharoVersions keeping: #'pharo12.x')
]

{ #category : 'tests' }
BslRemovePharoVersionsTest >> testOlderVersionsAreRemovedFromAListOfAttributes [

	document := self documentDeclaring:
		            #( 'spec package: ''Core''.' 'spec for: #( #''pharo6.x'' #''pharo7.x'' #''pharo12.x'' ) do: [ spec package: ''Core-New'' ]' ).
	self
		assert: (BslRemovePharoVersions keeping: #'pharo12.x')
		gives: #( 'spec package: ''Core''.' 'spec for: #( #''pharo12.x'' ) do: [ spec package: ''Core-New'' ]' )
]

{ #category : 'tests' }
BslRemovePharoVersionsTest >> testTheBlocksOfOlderVersionsAreRemoved [

	document := self documentDeclaring: #( 'spec package: ''Core''.' 'spec for: #''pharo6.x'' do: [ spec package: ''Core-P6'' ].'
		               'spec for: #''pharo12.x'' do: [ spec package: ''Core-P12'' ].'
		               'spec for: #gemstone do: [ spec package: ''Core-GS'' ]' ).
	self
		assert: (BslRemovePharoVersions keeping: #'pharo12.x')
		gives: #( 'spec package: ''Core''.' 'spec for: #''pharo12.x'' do: [ spec package: ''Core-P12'' ].'
			   'spec for: #gemstone do: [ spec package: ''Core-GS'' ]' )
]

{ #category : 'tests' }
BslRemovePharoVersionsTest >> testTheVersionsOfferedAreThePharoVersionsTheBaselineMentions [

	document := self documentDeclaring:
		            #( 'spec for: #''pharo12.x'' do: [ spec package: ''Core-P12'' ].'
		               'spec for: #gemstone do: [ spec package: ''Core-GS'' ].' 'spec for: #( #''pharo6.x'' #''pharo7.x'' ) do: [ spec package: ''Core-Old'' ]' ).
	self assert: (BslRemovePharoVersions versionsIn: document) equals: #( #'pharo6.x' #'pharo7.x' #'pharo12.x' )
]
