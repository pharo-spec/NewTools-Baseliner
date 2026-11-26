"
I test `BslUnsupportedConstructCheck` alone: for each problem, a small baseline that triggers it and a close one that does not.

"
Class {
	#name : 'BslUnsupportedConstructCheckTest',
	#superclass : 'BslCheckTestCase',
	#category : 'NewTools-Baseliner-Validation-Tests',
	#package : 'NewTools-Baseliner-Validation-Tests'
}

{ #category : 'helpers' }
BslUnsupportedConstructCheckTest >> checks [

	^ { BslUnsupportedConstructCheck new }
]

{ #category : 'tests' }
BslUnsupportedConstructCheckTest >> testABraceArrayOfLiteralsIsFine [

	self assert: (self
		 findingsOfKind: #unsupportedConstruct
		 inBaseline: 'spec package: ''A''. spec group: ''G'' with: { ''A''. #B }. spec package: ''B''') isEmpty
]

{ #category : 'tests' }
BslUnsupportedConstructCheckTest >> testAComputedAttributeIsAWarning [

	| document |
	document := self documentWithMethods: { 'baseline: spec
	<baseline>
	spec for: self attributes do: [ spec package: ''A'' ]'. 'attributes
	^ #( #common )' }.
	self
		assert: (self textsOf: (self findingsOfKind: #unsupportedConstruct in: document))
		equals: #( 'The argument of for:do: is computed, so it can be read but not changed: self attributes' )
]

{ #category : 'tests' }
BslUnsupportedConstructCheckTest >> testAComputedNameIsAWarning [

	| document |
	document := self documentWithMethods: {
		            (self baselineMethodWith: 'spec package: self coreName').
		            'coreName
	^ ''A''' }.
	self
		assert: (self textsOf: (self findingsOfKind: #unsupportedConstruct in: document))
		equals: #( 'The argument of package: is computed, so it can be read but not changed: self coreName' )
]

{ #category : 'tests' }
BslUnsupportedConstructCheckTest >> testAComputedRequirementIsAWarning [

	self
		assert: (self textsOf: (self
			  findingsOfKind: #unsupportedConstruct
			  inBaseline: 'spec package: ''A''. spec package: ''B'' with: [ spec requires: { ''A'' , ''-Core'' } ]'))
		equals: #( 'The argument of requires: is computed, so it can be read but not changed: { ''A'' , ''-Core'' }' )
]

{ #category : 'tests' }
BslUnsupportedConstructCheckTest >> testAPlainBaselineIsFine [

	self assert: (self findingsOfKind: #unsupportedConstruct in: (BslBaselineDocument onTonelString: self fixtureTonel)) isEmpty
]

{ #category : 'tests' }
BslUnsupportedConstructCheckTest >> testAnImageQueryIsAWarning [

	self
		assert: (self textsOf: (self
			  findingsOfKind: #unsupportedConstruct
			  inBaseline: 'spec package: ''A''. (Smalltalk includesKey: #Foo) ifTrue: [ spec package: ''B'' ]'))
		equals: #( 'The baseline asks the image (Smalltalk): what it declares depends on the image that loads it'
			   'ifTrue: makes the declarations depend on a condition: they can be read but not changed' )
]

{ #category : 'tests' }
BslUnsupportedConstructCheckTest >> testDoItMethodsAreNotChecked [
	"Doits run at load time: their code is free"

	| document |
	document := self documentWithMethods: {
		            (self baselineMethodWith: 'spec package: ''A'' with: [ spec postLoadDoIt: #afterLoad ]').
		            'afterLoad
	(Smalltalk at: #Foo ifAbsent: [ nil ]) ifNotNil: [ :c | c reset ]' }.
	self assert: (self findingsOfKind: #unsupportedConstruct in: document) isEmpty
]

{ #category : 'tests' }
BslUnsupportedConstructCheckTest >> testImportIsAWarning [

	self
		assert: (self textsOf: (self findingsOfKind: #unsupportedConstruct inBaseline: 'spec import: ''P''. spec package: ''A'''))
		equals: #( 'import: is not supported' )
]

{ #category : 'tests' }
BslUnsupportedConstructCheckTest >> testIncludesIsAWarning [

	| document findings |
	document := self documentWithBaseline: 'spec package: ''A'' with: [ spec includes: #( ''B'' ) ]. spec package: ''B'''.
	findings := self findingsOfKind: #unsupportedConstruct in: document.
	self assert: findings size equals: 1.
	self assert: findings first isWarning.
	self assert: findings first subject equals: 'includes:'.
	self assert: findings first text equals: 'includes: is not supported: declare a requires: in the other direction'.
	self assert: (findings first location textIn: document) equals: 'includes: #( ''B'' )'
]

{ #category : 'tests - class comment' }
BslUnsupportedConstructCheckTest >> testTheExampleOfTheClassComment [

	self
		assert: (self demoTextsOf: BslUnsupportedConstructCheck)
		equals: #( 'includes: is not supported: declare a requires: in the other direction'
			   'The argument of package: is computed, so it can be read but not changed: (''Core-Pharo{1}'' format: #( 15 ))'
			   'The baseline asks the image (Smalltalk): what it declares depends on the image that loads it'
			   'ifTrue: makes the declarations depend on a condition: they can be read but not changed' )
]
