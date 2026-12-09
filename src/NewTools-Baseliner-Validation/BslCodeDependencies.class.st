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

{ #category : 'private' }
BslCodeDependencies >> addOverridesOf: aPackage to: aDictionary [
	"Add to aDictionary, from a package name to reasons, the packages defining the methods that the extension methods of aPackage override in a superclass of the class they extend: BlSvgPath>>hasCaps in Bloc-Alexandrie-SVG overrides BlElementGeometry>>hasCaps of Bloc, so it needs Bloc"

	aPackage extensionMethods do: [ :method |
		(method methodClass superclass ifNotNil: [ :superclass | superclass lookupSelector: method selector ]) ifNotNil: [ :overridden |
			| target |
			target := overridden package name asString.
			target = aPackage name asString ifFalse: [
				aDictionary at: target put: (aDictionary at: target ifAbsent: [ #(  ) ]) , { ('{1} overrides {2}' format: {
					 method printString.
					 overridden printString }) } ] ] ]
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
	"Build the dependency graph of NewTools-DependencyAnalyser on aCollectionOfPackages. Its packages are made from the packages themselves, not looked up by name, so that packages of a private environment work too. Message sends are not analysed: that analysis reads the packages of the image. The graph does not see that an extension method overriding a method of a superclass of the class it extends needs the package defining that method: addOverridesOf:to: adds it"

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
	dependencies := (packages collect: [ :each | each packageName asString -> (self reasonsByTargetOf: each) ]) asDictionary.
	aCollectionOfPackages do: [ :each | self addOverridesOf: each to: (dependencies at: each name asString) ]
]
