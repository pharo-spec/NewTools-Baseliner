"
I test `BslMissingPackageCheck` alone, on fixture packages: for each problem, a small baseline and code that trigger it and close ones that do not.

"
Class {
	#name : 'BslMissingPackageCheckTest',
	#superclass : 'BslCodeTestCase',
	#category : 'NewTools-Baseliner-Validation-Tests',
	#package : 'NewTools-Baseliner-Validation-Tests'
}

{ #category : 'helpers' }
BslMissingPackageCheckTest >> checks [

	^ { BslMissingPackageCheck new }
]

{ #category : 'tests' }
BslMissingPackageCheckTest >> testABaselineWithoutLoadedPackageIsOneInfo [

	| findings |
	findings := (self reportOf: (self documentWithBaseline: 'spec package: ''Core''. spec package: ''Core-Tests''')) findings.
	self assert: findings size equals: 1.
	self assert: findings first isInfo.
	self assert: findings first kind equals: #unloadedPackage.
	self assert: findings first subject equals: 'BaselineOfProbe'.
	self assert: findings first text equals: 'No package of the baseline is loaded: its code is not checked'
]

{ #category : 'tests' }
BslMissingPackageCheckTest >> testABaselineWithoutLoadedPackageStillReportsThePackagesMissingFromTheRepository [

	self
		assert:
			((self reportOf: (self documentWithBaseline: 'spec package: ''Core''. spec package: ''Core-Tets''' repositoryPackages: #( 'Core' )))
				 findings collect: [ :each | each kind -> each subject ] as: Array)
		equals: {
			(#unloadedPackage -> 'BaselineOfProbe').
			(#missingPackage -> 'Core-Tets') }
]

{ #category : 'tests' }
BslMissingPackageCheckTest >> testAPackageMissingFromTheRepositoryIsAnError [

	| findings |
	self defineClass: #CoreA in: 'Core'.
	findings := self
		            findingsOfKind: #missingPackage
		            in:
		            (self
			             documentWithBaseline: 'spec package: ''Core''. spec package: ''Core-Tets'''
			             repositoryPackages: #( 'Core' 'Core-Tests' )).
	self assert: findings size equals: 1.
	self assert: findings first isError.
	self assert: findings first subject equals: 'Core-Tets'.
	self assert: findings first text equals: 'The package ''Core-Tets'' is declared but is not in the repository'
]

{ #category : 'tests - fixes' }
BslMissingPackageCheckTest >> testAPackageMissingFromTheRepositoryOffersToRemoveIt [

	| finding |
	finding := ((self reportOf:
		             (self documentWithBaseline: 'spec package: ''Core''. spec package: ''Core-Tets''' repositoryPackages: #( 'Core' )))
		            findingsOfKind: #missingPackage) first.
	self assert: (self fixesOf: finding) equals: #( 'Remove the package ''Core-Tets'' and its uses' )
]

{ #category : 'tests' }
BslMissingPackageCheckTest >> testAPackageNotLoadedFromAnUnknownRepositoryIsAnInfo [

	self defineClass: #CoreA in: 'Core'.
	self
		assert: ((self reportOf: (self documentWithBaseline: 'spec package: ''Core''. spec package: ''Core-Tests''')) findings
			 collect: [ :each | each kind ]
			 as: Array)
		equals: #( #unloadedPackage )
]

{ #category : 'tests' }
BslMissingPackageCheckTest >> testAPackageOfAnotherPlatformIsNotChecked [
	"The code is the one of this image: the packages of other platforms are not loaded in it"

	self defineClass: #CoreA in: 'Core'.
	self assert:
		(self reportOf:
			 (self documentWithBaseline: 'spec package: ''Core''. spec for: #gemstone do: [ spec package: ''Core-GemStone'' ]')) isEmpty
]

{ #category : 'tests' }
BslMissingPackageCheckTest >> testAPackageOfTheRepositoryNotLoadedIsAnInfo [
	"Often the tests, when only the default group was loaded"

	| findings |
	self defineClass: #CoreA in: 'Core'.
	findings := self
		            findingsOfKind: #unloadedPackage
		            in:
		            (self
			             documentWithBaseline: 'spec package: ''Core''. spec package: ''Core-Tests'''
			             repositoryPackages: #( 'Core' 'Core-Tests' )).
	self assert: findings size equals: 1.
	self assert: findings first isInfo.
	self assert: findings first subject equals: 'Core-Tests'.
	self assert: findings first text equals: 'The package ''Core-Tests'' is not loaded: its code is not checked'
]

{ #category : 'tests' }
BslMissingPackageCheckTest >> testDeclaredPackagesWithCodeAreFine [

	self defineClass: #CoreA in: 'Core'.
	self definePackage: 'Core-Tests'.
	self assert: (self reportOf: (self documentWithBaseline: 'spec package: ''Core''. spec package: ''Core-Tests''')) isEmpty
]

{ #category : 'tests - class comment' }
BslMissingPackageCheckTest >> testTheExampleOfTheClassComment [

	self
		assert: (self demoTextsOf: BslMissingPackageCheck)
		equals: #( 'The package ''NewTools-Baseliner-Transformation'' is declared but is not in the repository' )
]
