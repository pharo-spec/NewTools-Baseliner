"
I test `BslUndeclaredPackageCheck` alone, on fixture packages: for each problem, a small baseline and code that trigger it and close ones that do not.

"
Class {
	#name : 'BslUnusedPackageOnDiskCheckTest',
	#superclass : 'BslCodeTestCase',
	#category : 'NewTools-Baseliner-Validation-Tests',
	#package : 'NewTools-Baseliner-Validation-Tests'
}

{ #category : 'helpers' }
BslUnusedPackageOnDiskCheckTest >> checks [

	^ { BslUnusedPackageOnDiskCheck new }
]

{ #category : 'tests' }
BslUnusedPackageOnDiskCheckTest >> testADocumentWithoutRepositoryIsNotChecked [

	self assert: (self findingsOfKind: #unusedPackageOnDisk inBaseline: 'spec package: ''Core''') isEmpty
]

{ #category : 'tests' }
BslUnusedPackageOnDiskCheckTest >> testAPackageDeclaredForAnotherPlatformIsFine [

	self assert: (self findingsOfKind: #unusedPackageOnDisk in: (self
		  documentWithBaseline: 'spec package: ''Core''. spec for: #gemstone do: [ spec package: ''Core-GemStone'' ]'
		  repositoryPackages: #( 'Core' 'Core-GemStone' ))) isEmpty
]

{ #category : 'tests' }
BslUnusedPackageOnDiskCheckTest >> testAPackageOfTheRepositoryNoProfileDeclaresIsAWarning [

	| document findings |
	document := self documentWithBaseline: 'spec package: ''Core''' repositoryPackages: #( 'Core' 'Core-Experiments' ).
	findings := self findingsOfKind: #unusedPackageOnDisk in: document.
	self assert: findings size equals: 1.
	self assert: findings first isWarning.
	self assert: findings first subject equals: 'Core-Experiments'.
	self
		assert: findings first text
		equals: 'The package ''Core-Experiments'' is in the repository, but the baseline declares it under no profile'.
	self assert: findings first profiles asArray equals: document profiles asArray
]

{ #category : 'tests' }
BslUnusedPackageOnDiskCheckTest >> testARepositoryWithSeveralBaselinesIsNotChecked [
	"Each baseline of such a repository declares only some of its packages"

	self assert: (self
		 findingsOfKind: #unusedPackageOnDisk
		 in: (self documentWithBaseline: 'spec package: ''Core''' repositoryPackages: #( 'Core' 'BaselineOfOther' 'Other' ))) isEmpty
]

{ #category : 'tests - fixes' }
BslUnusedPackageOnDiskCheckTest >> testAnUnusedPackageOnDiskOffersToDeclareIt [

	| finding |
	finding := (self
		            findingsOfKind: #unusedPackageOnDisk
		            in: (self documentWithBaseline: 'spec package: ''Core''' repositoryPackages: #( 'Core' 'Core-Experiments' ))) first.
	self assert: (self fixesOf: finding) equals: #( 'Add the package ''Core-Experiments''' )
]

{ #category : 'tests - class comment' }
BslUnusedPackageOnDiskCheckTest >> testTheExampleOfTheClassComment [

	self
		assert: (self demoTextsOf: BslUnusedPackageOnDiskCheck)
		equals: #( 'The package ''NewTools-Baseliner-Validation'' is in the repository, but the baseline declares it under no profile'
			   'The package ''NewTools-Baseliner-Validation-Tests'' is in the repository, but the baseline declares it under no profile' )
]
