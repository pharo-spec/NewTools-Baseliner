"
I test `BslUndeclaredPackageCheck` alone, on fixture packages: for each problem, a small baseline and code that trigger it and close ones that do not.

"
Class {
	#name : 'BslUndeclaredPackageCheckTest',
	#superclass : 'BslCodeTestCase',
	#category : 'NewTools-Baseliner-Validation-Tests',
	#package : 'NewTools-Baseliner-Validation-Tests'
}

{ #category : 'helpers' }
BslUndeclaredPackageCheckTest >> checks [

	^ { BslUndeclaredPackageCheck new }
]

{ #category : 'tests' }
BslUndeclaredPackageCheckTest >> testADocumentWithoutRepositoryIsNotChecked [

	self assert: (self findingsOfKind: #undeclaredPackage inBaseline: 'spec package: ''Core''') isEmpty
]

{ #category : 'tests' }
BslUndeclaredPackageCheckTest >> testAPackageDeclaredForAnotherPlatformIsFine [

	self assert: (self findingsOfKind: #undeclaredPackage in: (self
		  documentWithBaseline: 'spec package: ''Core''. spec for: #gemstone do: [ spec package: ''Core-GemStone'' ]'
		  repositoryPackages: #( 'Core' 'Core-GemStone' ))) isEmpty
]

{ #category : 'tests' }
BslUndeclaredPackageCheckTest >> testAPackageOfTheRepositoryNoProfileDeclaresIsAWarning [

	| document findings |
	document := self documentWithBaseline: 'spec package: ''Core''' repositoryPackages: #( 'Core' 'Core-Experiments' ).
	findings := self findingsOfKind: #undeclaredPackage in: document.
	self assert: findings size equals: 1.
	self assert: findings first isWarning.
	self assert: findings first subject equals: 'Core-Experiments'.
	self
		assert: findings first text
		equals: 'The package ''Core-Experiments'' is in the repository, but the baseline declares it under no profile'.
	self assert: findings first profiles asArray equals: document profiles asArray
]

{ #category : 'tests' }
BslUndeclaredPackageCheckTest >> testARepositoryWithSeveralBaselinesIsNotChecked [
	"Each baseline of such a repository declares only some of its packages"

	self assert: (self
		 findingsOfKind: #undeclaredPackage
		 in: (self documentWithBaseline: 'spec package: ''Core''' repositoryPackages: #( 'Core' 'BaselineOfOther' 'Other' ))) isEmpty
]

{ #category : 'tests - fixes' }
BslUndeclaredPackageCheckTest >> testAnUndeclaredPackageOffersToDeclareIt [

	| finding |
	finding := (self
		            findingsOfKind: #undeclaredPackage
		            in: (self documentWithBaseline: 'spec package: ''Core''' repositoryPackages: #( 'Core' 'Core-Experiments' ))) first.
	self assert: (self fixesOf: finding) equals: #( 'Add the package ''Core-Experiments''' )
]

{ #category : 'tests - class comment' }
BslUndeclaredPackageCheckTest >> testTheExampleOfTheClassComment [

	self
		assert: (self demoTextsOf: BslUndeclaredPackageCheck)
		equals: #( 'The package ''NewTools-Baseliner-Validation'' is in the repository, but the baseline declares it under no profile'
			   'The package ''NewTools-Baseliner-Validation-Tests'' is in the repository, but the baseline declares it under no profile' )
]
