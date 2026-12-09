"
I test `BslCodeDependencies` on fixture packages: the kinds of dependencies it finds and their reasons.

"
Class {
	#name : 'BslCodeDependenciesTest',
	#superclass : 'BslCodeTestCase',
	#category : 'NewTools-Baseliner-Validation-Tests',
	#package : 'NewTools-Baseliner-Validation-Tests'
}

{ #category : 'tests' }
BslCodeDependenciesTest >> testAPackageUsedByNoOneHasNoDependencyOnIt [

	self defineClass: #CoreA in: 'Core'.
	self defineClass: #UiB in: 'UI'.
	self deny: (self codeDependencies doesPackage: 'UI' use: 'Core')
]

{ #category : 'tests' }
BslCodeDependenciesTest >> testAReferenceIsADependency [

	self defineClass: #CoreA in: 'Core'.
	self defineClass: #UiB in: 'UI'.
	self compile: 'make ^ CoreA new' in: #UiB.
	self assert: (self codeDependencies reasonsOf: 'UI' on: 'Core') equals: #( 'UiB>>#make references CoreA' )
]

{ #category : 'tests' }
BslCodeDependenciesTest >> testAnExtensionDoesNotDependOnTheSuperclassOfTheExtendedClass [
	"StPackageRelationGraph adds 'CoreA inherits from Object' to Ext, see P15-NewToolsBacklog.md"

	self defineClass: #CoreA in: 'Core'.
	self definePackage: 'Ext'.
	self compile: 'extra ^ 42' in: #CoreA extendedBy: 'Ext'.
	self assert: (self codeDependencies packagesUsedBy: 'Ext') asArray equals: #( 'Core' )
]

{ #category : 'tests' }
BslCodeDependenciesTest >> testAnExtensionIsADependency [

	self defineClass: #CoreA in: 'Core'.
	self definePackage: 'Ext'.
	self compile: 'extra ^ 42' in: #CoreA extendedBy: 'Ext'.
	self assert: (self codeDependencies reasonsOf: 'Ext' on: 'Core') equals: #( 'CoreA>>#extra (extension)' )
]

{ #category : 'tests' }
BslCodeDependenciesTest >> testAnExtensionOverridingAMethodOfASuperclassDependsOnItsPackage [
	"BlSvgPath>>hasCaps in Bloc-Alexandrie-SVG overrides BlElementGeometry>>hasCaps of Bloc"

	self defineClass: #RootA in: 'Root'.
	self compile: 'hasCaps ^ false' in: #RootA.
	self defineClass: #CoreA superclass: #RootA in: 'Core'.
	self definePackage: 'Ext'.
	self compile: 'hasCaps ^ true' in: #CoreA extendedBy: 'Ext'.
	self assert: (self codeDependencies packagesUsedBy: 'Ext') asSet equals: #( 'Core' 'Root' ) asSet.
	self assert: (self codeDependencies reasonsOf: 'Ext' on: 'Root') size equals: 1
]

{ #category : 'tests' }
BslCodeDependenciesTest >> testAnExtensionOverridingNothingDoesNotDependOnTheSuperclass [

	self defineClass: #RootA in: 'Root'.
	self defineClass: #CoreA superclass: #RootA in: 'Core'.
	self definePackage: 'Ext'.
	self compile: 'hasCaps ^ true' in: #CoreA extendedBy: 'Ext'.
	self assert: (self codeDependencies packagesUsedBy: 'Ext') asArray equals: #( 'Core' )
]

{ #category : 'tests' }
BslCodeDependenciesTest >> testIncludesThePackagesItWasBuiltOn [

	self defineClass: #CoreA in: 'Core'.
	self assert: (self codeDependencies includesPackage: 'Core').
	self deny: (self codeDependencies includesPackage: 'Nope')
]

{ #category : 'tests' }
BslCodeDependenciesTest >> testInheritanceIsADependency [

	self defineClass: #CoreA in: 'Core'.
	self defineClass: #UiB superclass: #CoreA in: 'UI'.
	self assert: (self codeDependencies reasonsOf: 'UI' on: 'Core') equals: #( 'UiB inherits from CoreA' )
]

{ #category : 'tests' }
BslCodeDependenciesTest >> testUsedPackages [

	self defineClass: #CoreA in: 'Core'.
	self defineClass: #ModelA in: 'Model'.
	self defineClass: #UiB superclass: #CoreA in: 'UI'.
	self compile: 'model ^ ModelA new' in: #UiB.
	self assert: (self codeDependencies packagesUsedBy: 'UI') asSet equals: #( 'Core' 'Model' ) asSet
]
