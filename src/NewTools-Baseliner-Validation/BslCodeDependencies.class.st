"
I am the dependencies between the code of some packages: for each package, the packages its code uses, and why (`FooB inherits from FooA`, `FooB>>#make references FooC`, `FooA>>#extra (extension)`).

The level 2 checks compare me with the requirements a baseline declares. `BslValidator>>code` creates me once per validation, on the packages the baseline declares under any profile, and `BslValidationContext>>code` hands me to the checks, which send `packagesUsedBy:`, `reasonsOf:on:`, `doesPackage:use:` and `includesPackage:`.

## Examples

```
BslCodeDependencies exampleWhyValidationUsesCore
```

## Design Rationale

- I reuse the dependency graph of NewTools-DependencyAnalyser (`StPackageRelationGraph`), which `StDependencyChecker` uses too: inheritance, references, extensions, traits and pools.
- I make its packages from the packages themselves rather than from their names (`StPackage class>>onPackageNamed:` looks them up in the image): so I work on the packages of any package organizer, a private environment included.
- Message sends are not analysed: that analysis reads the packages of the image, and a send is a weak sign of a dependency.
- The graph gives a package that extends a class the inheritance dependency of that class (see `P15-NewToolsBacklog.md`, 2026-11-26). I keep only the inheritance of the classes a package defines.

## Usage

Built once, then only read: I do not follow later changes of the code.

"
Class {
	#name : 'BslCodeDependencies',
	#superclass : 'Object',
	#instVars : [
		'organizer',
		'dependencies'
	],
	#category : 'NewTools-Baseliner-Validation-Code',
	#package : 'NewTools-Baseliner-Validation',
	#tag : 'Code'
}

{ #category : 'examples' }
BslCodeDependencies class >> exampleWhyValidationUsesCore [
	"Why the code of the validation of the Baseliner depends on its core"

	<example>
	^ (self instanceBaseliner reasonsOf: 'NewTools-Baseliner-Validation' on: 'NewTools-Baseliner-Core') inspect
]

{ #category : 'instances' }
BslCodeDependencies class >> instanceBaseliner [

	<sampleInstance>
	^ self
		  onPackagesNamed:
		  #( 'NewTools-Baseliner-Core' 'NewTools-Baseliner-Core-Tests' 'NewTools-Baseliner-Validation' 'NewTools-Baseliner-Validation-Tests' )
		  in: self packageOrganizer
]

{ #category : 'instance creation' }
BslCodeDependencies class >> onPackagesNamed: aCollectionOfNames in: aPackageOrganizer [
	"The dependencies of the code of the packages of aPackageOrganizer named in aCollectionOfNames; the names it has no package for are left out"

	^ self new
		  setPackages: (aCollectionOfNames
			   select: [ :each | aPackageOrganizer hasPackage: each ]
			   thenCollect: [ :each | aPackageOrganizer packageNamed: each ])
		  organizer: aPackageOrganizer;
		  yourself
]

{ #category : 'testing' }
BslCodeDependencies >> doesPackage: aPackageName use: anotherPackageName [

	^ (self reasonsOf: aPackageName on: anotherPackageName) isNotEmpty
]

{ #category : 'testing' }
BslCodeDependencies >> includesPackage: aPackageName [
	"Whether the code of aPackageName is there"

	^ dependencies includesKey: aPackageName
]

{ #category : 'private' }
BslCodeDependencies >> isReal: aDependency of: aStPackage [
	"StPackageRelationGraph also gives a package that extends a class the inheritance dependency of that class (see P15-NewToolsBacklog.md, 2026-11-26): only the classes the package defines count"

	aDependency isInheritanceDependency ifFalse: [ ^ true ].
	^ aStPackage systemPackage definedClasses includes: aDependency theClass
]

{ #category : 'accessing' }
BslCodeDependencies >> organizer [
	"The package organizer the code comes from"

	^ organizer
]

{ #category : 'accessing' }
BslCodeDependencies >> packagesUsedBy: aPackageName [
	"The names of the packages the code of aPackageName depends on"

	^ (dependencies at: aPackageName ifAbsent: [ Dictionary new ]) keys
]

{ #category : 'private' }
BslCodeDependencies >> reasonsByTargetOf: aStPackage [
	"For each package aStPackage depends on, the reasons why, as texts"

	| byTarget |
	byTarget := Dictionary new.
	aStPackage dependencies do: [ :each |
		| reasons |
		reasons := (each dependencies select: [ :dependency | self isReal: dependency of: aStPackage ])
			           collect: [ :dependency | dependency reason asString ]
			           as: Array.
		(reasons isNotEmpty and: [ each target packageName ~= aStPackage packageName ]) ifTrue: [
			byTarget at: each target packageName asString put: reasons ] ].
	^ byTarget
]

{ #category : 'accessing' }
BslCodeDependencies >> reasonsOf: aPackageName on: anotherPackageName [
	"Why aPackageName depends on anotherPackageName, as texts (FooB inherits from FooA), empty when it does not"

	^ (dependencies at: aPackageName ifAbsent: [ Dictionary new ]) at: anotherPackageName ifAbsent: [ #(  ) ]
]

{ #category : 'initialization' }
BslCodeDependencies >> setPackages: aCollectionOfPackages organizer: aPackageOrganizer [
	"Build the dependency graph of NewTools-DependencyAnalyser on aCollectionOfPackages. Its packages are made from the packages themselves, not looked up by name, so that packages of a private environment work too. Message sends are not analysed: that analysis reads the packages of the image"

	| packages |
	organizer := aPackageOrganizer.
	packages := aCollectionOfPackages collect: [ :each |
		            StPackage basicNew
			            initializeWithPackage: each;
			            packageName: each name;
			            yourself ].
	(StPackageRelationGraph onPackages: packages)
		shouldComputeMessageSendDependencies: false;
		build.
	dependencies := (packages collect: [ :each | each packageName asString -> (self reasonsByTargetOf: each) ]) asDictionary
]
