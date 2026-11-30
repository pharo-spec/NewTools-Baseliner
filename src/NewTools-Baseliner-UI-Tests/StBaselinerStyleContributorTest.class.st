"
I check the styles that `StBaselinerStyleContributor` gives to the Pharo application: their names and their colors.
"
Class {
	#name : 'StBaselinerStyleContributorTest',
	#superclass : 'TestCase',
	#category : 'NewTools-Baseliner-UI-Tests',
	#package : 'NewTools-Baseliner-UI-Tests'
}

{ #category : 'tests' }
StBaselinerStyleContributorTest >> testTheChangedStyleIsOrange [

	| styleClass |
	styleClass := StBaselinerStyleContributor new styleSheetContribution flattenClasses detect: [ :each |
		              each fullName = 'baselinerChanged' ].
	self assert: (styleClass properties detect: [ :each | each class == SpDrawStyle ]) color equals: Color orange
]

{ #category : 'tests' }
StBaselinerStyleContributorTest >> testTheDependencyStyleHasTheLightBackgroundOfThePalette [

	| styleClass |
	styleClass := StBaselinerStyleContributor new styleSheetContribution flattenClasses detect: [ :each |
		              each fullName = 'baselinerDependency' ].
	self
		assert: (styleClass properties detect: [ :each | each class == SpDrawStyle ]) backgroundColor
		equals: Smalltalk ui theme colorPalette lightBackgroundColor
]

{ #category : 'tests' }
StBaselinerStyleContributorTest >> testThePharoApplicationGetsTheStyles [

	self assert: (StPharoStyleContributor availableContributors anySatisfy: [ :each | each class == StBaselinerStyleContributor ])
]
