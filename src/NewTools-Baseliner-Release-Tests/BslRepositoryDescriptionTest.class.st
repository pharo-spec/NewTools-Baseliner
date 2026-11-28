"
I test `BslRepositoryDescription`: the forms it reads, those it refuses, and how it writes itself back.
"
Class {
	#name : 'BslRepositoryDescriptionTest',
	#superclass : 'TestCase',
	#category : 'NewTools-Baseliner-Release-Tests',
	#package : 'NewTools-Baseliner-Release-Tests'
}

{ #category : 'tests' }
BslRepositoryDescriptionTest >> testAsString [

	#( 'github://pharo-ai/graph-algorithms:v1.2.10/src' 'github://pharo-spec/Chest:v0.4.1' 'github://pharo-spec/Chest/src'
	   'github://pharo-spec/Chest' ) do: [ :each | self assert: (BslRepositoryDescription fromString: each) asString equals: each ]
]

{ #category : 'tests' }
BslRepositoryDescriptionTest >> testFromString [

	| description |
	description := BslRepositoryDescription fromString: 'github://pharo-ai/graph-algorithms:v1.2.10/src'.
	self assert: description type equals: 'github'.
	self assert: description owner equals: 'pharo-ai'.
	self assert: description project equals: 'graph-algorithms'.
	self assert: description version equals: 'v1.2.10'.
	self assert: description path equals: 'src'
]

{ #category : 'tests' }
BslRepositoryDescriptionTest >> testFromStringRefusesOtherForms [

	#( 'github://pharo-spec' 'github://pharo-spec/' 'github:/pharo-spec/Chest' 'pharo-spec/Chest' 'github://pharo-spec/Chest:'
	   'github://pharo-spec/Chest:v1.0.0/' '' ) do: [ :each |
		self assert: (BslRepositoryDescription fromString: each) isNil description: each ]
]

{ #category : 'tests' }
BslRepositoryDescriptionTest >> testFromStringWithDeepPath [

	self assert: (BslRepositoryDescription fromString: 'gitlab://owner/name:v1.0.0/src/core') path equals: 'src/core'
]

{ #category : 'tests' }
BslRepositoryDescriptionTest >> testFromStringWithoutPath [

	| description |
	description := BslRepositoryDescription fromString: 'github://pharo-spec/Chest:v0.4.1'.
	self assert: description version equals: 'v0.4.1'.
	self assert: description path isEmpty
]

{ #category : 'tests' }
BslRepositoryDescriptionTest >> testFromStringWithoutVersion [

	| description |
	description := BslRepositoryDescription fromString: 'github://pharo-spec/Chest/src'.
	self assert: description project equals: 'Chest'.
	self assert: description version isNil.
	self assert: description path equals: 'src'
]

{ #category : 'tests' }
BslRepositoryDescriptionTest >> testIsGitHub [

	self assert: (BslRepositoryDescription fromString: 'github://pharo-spec/Chest:v0.4.1') isGitHub.
	self deny: (BslRepositoryDescription fromString: 'gitlab://pharo-spec/Chest:v0.4.1') isGitHub
]

{ #category : 'tests' }
BslRepositoryDescriptionTest >> testProjectUrl [

	self
		assert: (BslRepositoryDescription fromString: 'github://pharo-ai/graph-algorithms:v1.2.10/src') projectUrl
		equals: 'github://pharo-ai/graph-algorithms'
]

{ #category : 'tests' }
BslRepositoryDescriptionTest >> testWithVersion [

	self
		assert: ((BslRepositoryDescription fromString: 'github://pharo-ai/graph-algorithms:v1.2.10/src') withVersion: 'v1.3.0') asString
		equals: 'github://pharo-ai/graph-algorithms:v1.3.0/src'
]
